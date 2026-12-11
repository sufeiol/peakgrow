import SwiftUI

struct WorkoutView: View {
    @EnvironmentObject private var health: HealthKitManager

    @State private var running = false
    @State private var seconds = 32 * 60 + 15
    @State private var heartRate = 148
    @State private var timer: Timer?

    private let zones: [(String, Color)] = [
        ("Z1 恢复", .gray), ("Z2 燃脂", .blue), ("Z3 有氧", .green),
        ("Z4 阈值", .yellow), ("Z5 极限", .orange), ("Z6 最大", .red)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 11) {
                VStack(spacing: 1) {
                    Text("\(heartRate)")
                        .font(.system(size: 56, weight: .bold, design: .rounded))
                        .foregroundStyle(zoneColor)
                        .contentTransition(.numericText())
                    Text("心率 BPM").font(.system(size: 10)).foregroundStyle(.secondary)
                    Text("ZONE \(currentZone) · \(zoneName)")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(zoneColor)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(zoneColor.opacity(0.16))
                        .clipShape(Capsule())
                        .padding(.top, 5)
                }

                HStack(spacing: 3) {
                    ForEach(0..<zones.count, id: \.self) { index in
                        Rectangle()
                            .fill(zones[index].1)
                            .opacity(index == currentZone ? 1 : 0.28)
                            .frame(height: index == currentZone ? 13 : 9)
                            .clipShape(RoundedRectangle(cornerRadius: 3))
                    }
                }
                .animation(.easeInOut, value: currentZone)

                HStack {
                    Text("Z1").font(.system(size: 8)).foregroundStyle(.secondary)
                    Spacer()
                    Text("Z3").font(.system(size: 8)).foregroundStyle(.secondary)
                    Spacer()
                    Text("Z6").font(.system(size: 8)).foregroundStyle(.secondary)
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    MetricCard(icon: "◷", label: "时长", value: formattedTime, color: .primary)
                    MetricCard(icon: "⚡", label: "活动能量", value: "386 kcal", color: .orange)
                    MetricCard(icon: "↗", label: "距离", value: "5.2 km", color: .cyan)
                    MetricCard(icon: "◎", label: "训练负荷", value: "高", color: .purple)
                }

                Button {
                    running.toggle()
                    if running { startTimer() } else { timer?.invalidate(); timer = nil }
                } label: {
                    Text(running ? "结束训练" : "开始训练")
                        .font(.system(size: 13, weight: .bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(running ? Color.red : Color.green)
                        .foregroundStyle(running ? .white : .black)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
            }
            .padding(.vertical, 4)
        }
        .navigationTitle("训练")
        .onDisappear { timer?.invalidate(); timer = nil }
    }

    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            seconds += 1
            let drift = Int.random(in: -4...4)
            heartRate = max(96, min(182, heartRate + drift))
        }
    }

    private var formattedTime: String {
        String(format: "%02d:%02d", seconds / 60, seconds % 60)
    }

    private var currentZone: Int {
        switch heartRate {
        case ..<105: return 0
        case 105..<125: return 1
        case 125..<145: return 2
        case 145..<162: return 3
        case 162..<175: return 4
        default: return 5
        }
    }

    private var zoneName: String { zones[currentZone].0 }

    private var zoneColor: Color { zones[currentZone].1 }
}
