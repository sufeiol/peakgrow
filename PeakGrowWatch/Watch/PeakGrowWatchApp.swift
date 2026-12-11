import SwiftUI

@main
struct PeakGrowWatchApp: App {
    @StateObject private var health = HealthKitManager()
    @StateObject private var habitStore = HabitStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(health)
                .environmentObject(habitStore)
        }
    }
}
