import Foundation
import WatchConnectivity

/// iOS ↔ watchOS 双向同步。习惯打卡是唯一需要同步的状态；
/// 健康数据两端各自从 HealthKit 读取（HealthKit 自身经 iCloud 同步）。
@MainActor
final class ConnectivityManager: NSObject, ObservableObject {
    static let shared = ConnectivityManager()

    static let habitsDidChangeNotification = Notification.Name("PeakGrowHabitsDidChange")

    private override init() {
        super.init()
    }

    func activate() {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    /// 发送习惯数据到对端。
    func sendHabits(_ habits: [Habit]) {
        guard WCSession.isSupported() else { return }
        let session = WCSession.default
        guard session.activationState == .activated else { return }
        guard let data = try? JSONEncoder().encode(habits) else { return }

        #if os(iOS)
        guard session.isPaired && session.isWatchAppInstalled else { return }
        try? session.updateApplicationContext(["habits": data])
        #else
        guard session.isReachable else { return }
        session.sendMessage(["habits": data], replyHandler: nil, errorHandler: nil)
        #endif
    }

    private func handle(_ payload: [String: Any]) {
        guard let data = payload["habits"] as? Data,
              let habits = try? JSONDecoder().decode([Habit].self, from: data) else { return }
        NotificationCenter.default.post(
            name: Self.habitsDidChangeNotification,
            object: nil,
            userInfo: ["habits": habits]
        )
    }
}

extension ConnectivityManager: WCSessionDelegate {
    nonisolated func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {}

    #if os(iOS)
    nonisolated func sessionDidBecomeInactive(_ session: WCSession) {}

    nonisolated func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif

    nonisolated func session(_ session: WCSession, didReceiveApplicationContext context: [String: Any]) {
        Task { @MainActor in ConnectivityManager.shared.handle(context) }
    }

    nonisolated func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        Task { @MainActor in ConnectivityManager.shared.handle(message) }
    }

    nonisolated func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {
        Task { @MainActor in ConnectivityManager.shared.handle(userInfo) }
    }
}
