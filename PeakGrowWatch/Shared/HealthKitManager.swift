import Foundation
import HealthKit
import SwiftUI

/// 读取 Apple Health 中的 HRV、静息心率、睡眠、全天心率、步数与饮水量。
/// 所有数据只在本机计算，不上传。
@MainActor
final class HealthKitManager: ObservableObject {
    @Published var snapshot = HealthSnapshot()
    @Published var authorized = false
    @Published var isLoading = false

    private let store = HKHealthStore()
    private let lock = NSLock()

    init() {
        requestAuthorization()
    }

    func requestAuthorization() {
        var read: Set<HKObjectType> = []
        let quantityIDs: [HKQuantityTypeIdentifier] = [
            .heartRateVariabilitySDNN, .restingHeartRate, .heartRate,
            .stepCount, .dietaryWater
        ]
        for id in quantityIDs {
            if let type = HKQuantityType.quantityType(forIdentifier: id) {
                read.insert(type)
            }
        }
        if let sleep = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) {
            read.insert(sleep)
        }
        read.insert(HKObjectType.workoutType())

        store.requestAuthorization(toShare: [], read: read) { [weak self] success, _ in
            DispatchQueue.main.async {
                self?.authorized = success
                if success { self?.load() }
            }
        }
    }

    func load() {
        isLoading = true
        var draft = HealthSnapshot()
        let group = DispatchGroup()

        // HRV（最近一次）
        group.enter()
        fetchLatest(.heartRateVariabilitySDNN, unit: HKUnit.second(withScale: .milli)) { value in
            if let value, value > 0 {
                self.lock.lock(); draft.hrv = value; self.lock.unlock()
            }
            group.leave()
        }

        // 静息心率
        group.enter()
        fetchLatest(.restingHeartRate, unit: HKUnit.count().unitDivided(by: .minute())) { value in
            if let value, value > 0 {
                self.lock.lock(); draft.restingHR = value; self.lock.unlock()
            }
            group.leave()
        }

        // 昨夜睡眠
        group.enter()
        fetchSleepHours { hours in
            if hours > 0 {
                self.lock.lock(); draft.sleepHours = hours; self.lock.unlock()
            }
            group.leave()
        }

        // 今日心血管负荷
        group.enter()
        fetchStrain { strain in
            self.lock.lock(); draft.strain = strain; self.lock.unlock()
            group.leave()
        }

        // 步数
        group.enter()
        fetchSum(.stepCount, unit: .count()) { value in
            if let value {
                self.lock.lock(); draft.steps = Int(value); self.lock.unlock()
            }
            group.leave()
        }

        // 饮水（升 -> 毫升）
        group.enter()
        fetchSum(.dietaryWater, unit: .liter()) { value in
            if let value {
                self.lock.lock(); draft.waterML = value * 1000; self.lock.unlock()
            }
            group.leave()
        }

        group.notify(queue: .main) { [weak self] in
            guard let self else { return }
            draft.recovery = HealthSnapshot.computeRecovery(
                hrv: draft.hrv,
                restingHR: draft.restingHR,
                sleepHours: draft.sleepHours
            )
            draft.battery = Int(max(5, min(100,
                100 - draft.strain * 3.6 + Double(draft.recovery - 70) * 0.45
            )).rounded())
            draft.stress = draft.strain > 12 ? "偏高" : draft.strain > 8 ? "中" : "低"
            self.snapshot = draft
            self.isLoading = false
        }
    }

    // MARK: - 基础查询

    private func fetchLatest(
        _ id: HKQuantityTypeIdentifier,
        unit: HKUnit,
        completion: @escaping (Double?) -> Void
    ) {
        guard let type = HKQuantityType.quantityType(forIdentifier: id) else {
            completion(nil); return
        }
        let query = HKSampleQuery(
            sampleType: type,
            predicate: nil,
            limit: 1,
            sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)]
        ) { _, samples, _ in
            let value = (samples?.first as? HKQuantitySample)?.quantity.doubleValue(for: unit)
            completion(value)
        }
        store.execute(query)
    }

    private func fetchSum(
        _ id: HKQuantityTypeIdentifier,
        unit: HKUnit,
        completion: @escaping (Double?) -> Void
    ) {
        guard let type = HKQuantityType.quantityType(forIdentifier: id) else {
            completion(nil); return
        }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: [])
        let query = HKStatisticsQuery(
            quantityType: type,
            quantitySamplePredicate: predicate,
            options: .sumQuantity
        ) { _, statistics, _ in
            completion(statistics?.sumQuantity()?.doubleValue(for: unit))
        }
        store.execute(query)
    }

    private func fetchSleepHours(completion: @escaping (Double) -> Void) {
        guard let type = HKCategoryType.categoryType(forIdentifier: .sleepAnalysis) else {
            completion(0); return
        }
        let calendar = Calendar.current
        let start = calendar.startOfDay(for: Date().addingTimeInterval(-86_400))
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: [])
        let query = HKSampleQuery(
            sampleType: type,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: nil
        ) { _, samples, _ in
            // 0 = asleep, 1 = inBed, 2/3/4 = core/deep/REM, 5 = awake
            let asleep = Set([HKCategoryValueSleepAnalysis.asleep.rawValue, 2, 3, 4])
            var total: TimeInterval = 0
            for case let sample as HKCategorySample in (samples ?? []) {
                if asleep.contains(sample.value) {
                    total += sample.endDate.timeIntervalSince(sample.startDate)
                }
            }
            completion(total / 3600)
        }
        store.execute(query)
    }

    private func fetchStrain(completion: @escaping (Double) -> Void) {
        guard let type = HKQuantityType.quantityType(forIdentifier: .heartRate) else {
            completion(0); return
        }
        let start = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: start, end: Date(), options: [])
        let query = HKSampleQuery(
            sampleType: type,
            predicate: predicate,
            limit: HKObjectQueryNoLimit,
            sortDescriptors: [NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: true)]
        ) { _, samples, _ in
            let heartRateUnit = HKUnit.count().unitDivided(by: HKUnit.minute())
            let samples = (samples as? [HKQuantitySample]) ?? []
            let resting = 55.0
            let maximum = 185.0
            var strain = 0.0
            var previousDate: Date?
            var previousBPM = resting

            for sample in samples {
                let bpm = sample.quantity.doubleValue(for: heartRateUnit)
                if let previousDate {
                    let minutes = sample.startDate.timeIntervalSince(previousDate) / 60
                    let average = (bpm + previousBPM) / 2
                    let intensity = max(0, min(1, (average - resting) / (maximum - resting)))
                    strain += intensity * minutes * 0.9
                }
                previousDate = sample.endDate
                previousBPM = bpm
            }
            completion(min(21, strain))
        }
        store.execute(query)
    }
}
