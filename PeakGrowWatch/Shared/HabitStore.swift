import Foundation

/// 习惯数据保存在本机 UserDefaults，并通过 WatchConnectivity 与对端双向同步。
@MainActor
final class HabitStore: ObservableObject {
    @Published var habits: [Habit] = []

    private let storageKey = "peakgrow.habits.v1"
    private var observer: NSObjectProtocol?

    init() {
        load()
        ConnectivityManager.shared.activate()
        observer = NotificationCenter.default.addObserver(
            forName: ConnectivityManager.habitsDidChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] note in
            guard let incoming = note.userInfo?["habits"] as? [Habit] else { return }
            Task { @MainActor in
                // 收到对端数据只更新本地，不再回传，避免循环
                self?.habits = incoming
                self?.persist(incoming)
            }
        }
    }

    deinit {
        if let observer { NotificationCenter.default.removeObserver(observer) }
    }

    // MARK: - 读写

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let decoded = try? JSONDecoder().decode([Habit].self, from: data),
              !decoded.isEmpty else {
            habits = Self.seededHabits()
            return
        }
        habits = decoded
    }

    private func persist(_ value: [Habit]) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        UserDefaults.standard.set(data, forKey: storageKey)
    }

    /// 保存并同步到对端。
    private func saveAndSync() {
        persist(habits)
        ConnectivityManager.shared.sendHabits(habits)
    }

    func resetToDemo() {
        habits = Self.seededHabits()
        saveAndSync()
    }

    func toggle(_ id: String) {
        guard let index = habits.firstIndex(where: { $0.id == id }) else { return }
        let today = Habit.dateKey()
        if habits[index].isDone() {
            habits[index].days.removeAll { $0 == today }
        } else {
            habits[index].days.append(today)
        }
        saveAndSync()
    }

    func add(name: String, emoji: String = "🌱", detail: String = "每天一次") {
        habits.append(Habit(id: UUID().uuidString, name: name, emoji: emoji, detail: detail, days: []))
        saveAndSync()
    }

    // MARK: - 派生状态

    var completedToday: Int {
        habits.filter { $0.isDone() }.count
    }

    var isPerfectDay: Bool {
        !habits.isEmpty && completedToday == habits.count
    }

    /// 植物阶段按当前最长连续天数划分：种子 / 幼苗 / 小树 / 青年树 / 成熟树。
    var plantStage: Int {
        let best = habits.map { streak(for: $0) }.max() ?? 0
        switch best {
        case 0..<3: return 0
        case 3..<7: return 1
        case 7..<14: return 2
        case 14..<30: return 3
        default: return 4
        }
    }

    func streak(for habit: Habit) -> Int {
        let calendar = Calendar.current
        var date = Date()
        var count = 0
        if !habit.isDone(on: date) {
            guard let previous = calendar.date(byAdding: .day, value: -1, to: date) else { return 0 }
            date = previous
        }
        while habit.isDone(on: date) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: date) else { break }
            date = previous
        }
        return count
    }

    // MARK: - 演示种子

    private static func seededHabits() -> [Habit] {
        let calendar = Calendar.current
        let today = Date()
        func recent(_ count: Int) -> [String] {
            (0..<count).compactMap { offset in
                guard let date = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
                return Habit.dateKey(date)
            }
        }
        return [
            Habit(id: "water", name: "喝水 2L", emoji: "💧", detail: "8 / 8 杯", days: recent(13)),
            Habit(id: "move", name: "运动 30 分钟", emoji: "🏃", detail: "每天动一动", days: recent(13)),
            Habit(id: "meditate", name: "冥想 10 分钟", emoji: "🧘", detail: "呼吸与觉察", days: recent(10)),
            Habit(id: "read", name: "阅读 20 页", emoji: "📖", detail: "还差 8 页", days: recent(8)),
            Habit(id: "sleep", name: "23 点前入睡", emoji: "🌙", detail: "今晚待完成", days: recent(6))
        ]
    }
}
