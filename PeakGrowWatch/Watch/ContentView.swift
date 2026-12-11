import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            RecoveryView()
                .tabItem { Label("状态", systemImage: "heart.circle.fill") }
            GardenView()
                .tabItem { Label("花园", systemImage: "leaf.fill") }
            WorkoutView()
                .tabItem { Label("训练", systemImage: "bolt.fill") }
            TrendsView()
                .tabItem { Label("趋势", systemImage: "chart.bar.fill") }
        }
        .tint(.green)
    }
}
