import SwiftUI

struct RecoveryView: View {
    @EnvironmentObject private var health: HealthKitManager

    private var snapshot: HealthSnapshot { health.snapshot }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                HStack {
                    Text("今日状态").font(.headline)
                    Spacer()
                    Text(health.authorized ? "HEALTHKIT" : "演示数据")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(health.authorized ? .green : .orange)
                }

                ProgressRing(value: Double(snapshot.recovery),
                             color: recoveryColor,
                             lineWidth: 13) {
                    VStack(spacing: 2) {
                        Text("\(snapshot.recovery)")
                            .font(.system(size: 46, weight: .bold, design: .rounded))
                        Text("恢复值").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
                }
                .frame(width: 154, height: 154)

                Text(snapshot.verdict)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(recoveryColor)

                HStack(spacing: 9) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("今日消耗").font(.system(size: 10)).foregroundStyle(.secondary)
                        Text(String(format: "%.1f", snapshot.strain))
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(.orange)
                        Text("建议 8–12").font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(9)
                    .background(Color.orange.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 13))

                    VStack(alignment: .leading, spacing: 2) {
                        Text("身体电量").font(.system(size: 10)).foregroundStyle(.secondary)
                        Text("\(snapshot.battery)%")
                            .font(.system(size: 20, weight: .semibold, design: .rounded))
                            .foregroundStyle(.cyan)
                        Text("压力 \(snapshot.stress)").font(.system(size: 9)).foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(9)
                    .background(Color.cyan.opacity(0.08))
                    .clipShape(RoundedRectangle(cornerRadius: 13))
                }

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 8) {
                    MetricCard(icon: "◈", label: "HRV",
                               value: "\(Int(snapshot.hrv)) ms", color: .green)
                    MetricCard(icon: "♥", label: "静息心率",
                               value: "\(Int(snapshot.restingHR)) bpm", color: .red)
                    MetricCard(icon: "☾", label: "睡眠",
                               value: String(format: "%.1f h", snapshot.sleepHours), color: .purple)
                    MetricCard(icon: "≈", label: "步数",
                               value: "\(snapshot.steps)", color: .blue)
                }

                HStack(alignment: .top, spacing: 7) {
                    Circle().fill(Color.green).frame(width: 6, height: 6)
                        .padding(.top, 4)
                    Text(advice)
                        .font(.system(size: 10))
                        .foregroundStyle(.green.opacity(0.9))
                    Spacer(minLength: 0)
                }
                .padding(10)
                .background(Color.green.opacity(0.09))
                .clipShape(RoundedRectangle(cornerRadius: 13))

                Button("刷新健康数据") { health.load() }
                    .font(.system(size: 11, weight: .semibold))
                    .buttonStyle(.bordered)
            }
            .padding(.vertical, 4)
        }
        .navigationTitle("状态")
    }

    private var recoveryColor: Color {
        switch snapshot.verdictColor {
        case "green": return .green
        case "blue": return .cyan
        case "orange": return .orange
        default: return .red
        }
    }

    private var advice: String {
        if snapshot.recovery >= 75 && snapshot.strain < 8 {
            return "恢复充足、负荷偏低。今天适合安排中等强度有氧。"
        } else if snapshot.strain > 12 {
            return "今日负荷偏高，建议降低强度或安排主动恢复。"
        } else {
            return "状态平稳。保持当前节奏，注意睡眠与补水。"
        }
    }
}
