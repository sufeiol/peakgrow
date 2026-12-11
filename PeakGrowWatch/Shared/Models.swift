import Foundation

/// 今日健康快照。所有数值都可以来自 HealthKit，未授权时使用演示数据。
struct HealthSnapshot {
    var hrv: Double = 68                 // ms
    var restingHR: Double = 52           // bpm
    var sleepHours: Double = 7.4
    var strain: Double = 6.4             // 0 - 21
    var battery: Int = 74
    var stress: String = "低"
    var steps: Int = 8420
    var waterML: Double = 1500
    var recovery: Int = 82

    /// 恢复值算法：HRV 相对基线越高越好，静息心率越低越好，睡眠 8 小时为满分。
    static func computeRecovery(
        hrv: Double,
        restingHR: Double,
        sleepHours: Double,
        baselineHRV: Double = 60,
        baselineRHR: Double = 58
    ) -> Int {
        let hrvScore = min(100, max(0, 50 + (hrv - baselineHRV) * 1.6))
        let rhrScore = min(100, max(0, 50 - (restingHR - baselineRHR) * 2.5))
        let sleepScore = min(100, max(0, sleepHours / 8 * 100))
        let value = hrvScore * 0.4 + rhrScore * 0.3 + sleepScore * 0.3
        return Int(value.rounded())
    }

    var verdict: String {
        switch recovery {
        case 80...: return "状态充足 · 适合冲刺"
        case 65..<80: return "状态良好 · 适合训练"
        case 45..<65: return "略有疲劳 · 建议轻量活动"
        default: return "恢复不足 · 建议休息"
        }
    }

    var verdictColor: String {
        switch recovery {
        case 80...: return "green"
        case 65..<80: return "blue"
        case 45..<65: return "orange"
        default: return "red"
        }
    }
}

/// 一条习惯。完成记录以 yyyy-MM-dd 字符串保存，便于离线同步。
struct Habit: Identifiable, Codable, Equatable {
    let id: String
    var name: String
    var emoji: String
    var detail: String
    var days: [String]

    func isDone(on date: Date = Date()) -> Bool {
        days.contains(Habit.dateKey(date))
    }

    static func dateKey(_ date: Date = Date()) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}
