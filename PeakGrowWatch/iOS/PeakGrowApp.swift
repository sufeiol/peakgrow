import SwiftUI

@main
struct PeakGrowApp: App {
    @StateObject private var health = HealthKitManager()
    @StateObject private var habitStore = HabitStore()

    var body: some Scene {
        WindowGroup {
            IOSContentView()
                .environmentObject(health)
                .environmentObject(habitStore)
        }
    }
}
