import SwiftUI

struct IOSContentView: View {
    var body: some View {
        TabView {
            IOSRecoveryView()
                .tabItem { Label("状态", systemImage: "heart.circle.fill") }
            IOSGardenView()
                .tabItem { Label("花园", systemImage: "leaf.fill") }
            IOSWorkoutView()
                .tabItem { Label("训练", systemImage: "bolt.fill") }
            IOSTrendsView()
                .tabItem { Label("趋势", systemImage: "chart.bar.fill") }
        }
        .tint(.green)
    }
}

// MARK: - 状态
private struct IOSRecoveryView: View {
    @EnvironmentObject private var health: HealthKitManager
    private var s: HealthSnapshot { health.snapshot }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    HStack(alignment: .center, spacing: 24) {
                        ProgressRing(value: Double(s.recovery), color: recoveryColor, lineWidth: 16) {
                            VStack(spacing: 2) {
                                Text("\(s.recovery)")
                                    .font(.system(size: 52, weight: .bold, design: .rounded))
                                Text("恢复值").font(.caption).foregroundStyle(.secondary)
                            }
                        }
                        .frame(width: 170, height: 170)

                        VStack(alignment: .leading, spacing: 10) {
                            Text(s.verdict)
                                .font(.headline)
                                .foregroundStyle(recoveryColor)
                            Text(advice)
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                            Text(health.authorized ? "HealthKit 已连接" : "演示数据")
                                .font(.caption2)
                                .foregroundStyle(health.authorized ? .green : .orange)
                        }
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        IOSMetricCard(icon: "bolt", label: "今日消耗", value: String(format: "%.1f", s.strain), note: "建议 8–12", color: .orange)
                        IOSMetricCard(icon: "battery.100", label: "身体电量", value: "\(s.battery)%", note: "压力 \(s.stress)", color: .cyan)
                        IOSMetricCard(icon: "waveform.path.ecg", label: "HRV", value: "\(Int(s.hrv)) ms", note: "心率变异性", color: .green)
                        IOSMetricCard(icon: "heart.fill", label: "静息心率", value: "\(Int(s.restingHR)) bpm", note: "今日", color: .red)
                        IOSMetricCard(icon: "moon.stars.fill", label: "睡眠", value: String(format: "%.1f h", s.sleepHours), note: "昨夜", color: .purple)
                        IOSMetricCard(icon: "figure.walk", label: "步数", value: "\(s.steps)", note: "今日", color: .blue)
                    }

                    Button("刷新健康数据") { health.load() }
                        .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("今日状态")
        }
    }

    private var recoveryColor: Color {
        switch s.verdictColor {
        case "green": return .green
        case "blue": return .cyan
        case "orange": return .orange
        default: return .red
        }
    }

    private var advice: String {
        if s.recovery >= 75 && s.strain < 8 {
            return "恢复充足、负荷偏低。今天适合安排中等强度有氧。"
        } else if s.strain > 12 {
            return "今日负荷偏高，建议降低强度或安排主动恢复。"
        }
        return "状态平稳。保持当前节奏，注意睡眠与补水。"
    }
}

// MARK: - 花园
private struct IOSGardenView: View {
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 18) {
                    ZStack {
                        PlantView(stage: store.plantStage)
                            .scaleEffect(1.3)
                        if store.isPerfectDay {
                            Text("☀️").font(.system(size: 44))
                                .offset(x: 70, y: -70)
                        }
                    }
                    .frame(height: 200)

                    HStack {
                        VStack(alignment: .leading) {
                            Text("Perfect Day").font(.headline)
                            Text("\(store.completedToday) / \(store.habits.count) 项已完成")
                                .font(.subheadline).foregroundStyle(.secondary)
                        }
                        Spacer()
                        HStack(spacing: 6) {
                            ForEach(0..<store.habits.count, id: \.self) { i in
                                Circle()
                                    .fill(i < store.completedToday ? Color.yellow : Color.gray.opacity(0.3))
                                    .frame(width: 12, height: 12)
                            }
                        }
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))

                    ForEach(store.habits) { habit in
                        IOSHabitRow(habit: habit) { store.toggle(habit.id) }
                    }
                }
                .padding()
                .animation(.spring(response: 0.4, dampingFraction: 0.75), value: store.plantStage)
            }
            .navigationTitle("习惯花园")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("重置", action: store.resetToDemo)
                }
            }
        }
    }
}

private struct IOSHabitRow: View {
    let habit: Habit
    let action: () -> Void
    @EnvironmentObject private var store: HabitStore

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: habit.isDone() ? "checkmark.circle.fill" : "circle")
                    .font(.title2)
                    .foregroundStyle(habit.isDone() ? .green : .secondary)
                VStack(alignment: .leading) {
                    Text("\(habit.emoji) \(habit.name)")
                        .font(.body.weight(.semibold))
                        .strikethrough(habit.isDone(), color: .gray)
                    Text(habit.detail).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Text("🔥 \(store.streak(for: habit))天")
                    .font(.caption.weight(.bold)).foregroundStyle(.orange)
            }
            .padding()
            .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 14))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 训练
private struct IOSWorkoutView: View {
    @State private var running = false
    @State private var seconds = 32 * 60 + 15
    @State private var heartRate = 148
    @State private var timer: Timer?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 20) {
                    VStack(spacing: 4) {
                        Text("\(heartRate)")
                            .font(.system(size: 84, weight: .bold, design: .rounded))
                            .foregroundStyle(zoneColor)
                        Text("BPM · \(zoneName)")
                            .font(.headline).foregroundStyle(zoneColor)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))

                    HStack(spacing: 4) {
                        ForEach(0..<zones.count, id: \.self) { i in
                            Rectangle()
                                .fill(zones[i].1)
                                .opacity(i == currentZone ? 1 : 0.25)
                                .frame(height: i == currentZone ? 18 : 12)
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                        }
                    }

                    LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                        IOSMetricCard(icon: "clock", label: "时长", value: formattedTime, note: "", color: .primary)
                        IOSMetricCard(icon: "flame.fill", label: "活动能量", value: "386 kcal", note: "", color: .orange)
                        IOSMetricCard(icon: "ruler", label: "距离", value: "5.2 km", note: "", color: .cyan)
                        IOSMetricCard(icon: "chart.line.uptrend.xyaxis", label: "训练负荷", value: "高", note: "", color: .purple)
                    }

                    Button {
                        running.toggle()
                        if running { startTimer() } else { timer?.invalidate(); timer = nil }
                    } label: {
                        Text(running ? "结束训练" : "开始训练")
                            .font(.headline).frame(maxWidth: .infinity).padding()
                            .background(running ? Color.red : Color.green)
                            .foregroundStyle(running ? .white : .black)
                            .clipShape(RoundedRectangle(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
                .padding()
            }
            .navigationTitle("训练")
            .onDisappear { timer?.invalidate(); timer = nil }
        }
    }

    private let zones: [(String, Color)] = [
        ("Z1 恢复", .gray), ("Z2 燃脂", .blue), ("Z3 有氧", .green),
        ("Z4 阈值", .yellow), ("Z5 极限", .orange), ("Z6 最大", .red)
    ]
    private func startTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { _ in
            seconds += 1
            heartRate = max(96, min(182, heartRate + Int.random(in: -4...4)))
        }
    }
    private var formattedTime: String { String(format: "%02d:%02d", seconds / 60, seconds % 60) }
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

// MARK: - 趋势
private struct IOSTrendsView: View {
    private let readiness = [71, 84, 68, 79, 88, 72, 82]
    private let labels = ["六", "日", "一", "二", "三", "四", "五"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading) {
                        Text("近 7 天恢复值").font(.headline)
                        HStack(alignment: .bottom, spacing: 8) {
                            ForEach(0..<readiness.count, id: \.self) { i in
                                VStack {
                                    RoundedRectangle(cornerRadius: 5)
                                        .fill(barColor(readiness[i]))
                                        .frame(height: CGFloat(readiness[i]) * 1.2)
                                    Text(labels[i]).font(.caption2).foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity)
                            }
                        }
                        .frame(height: 150)
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))

                    VStack(alignment: .leading, spacing: 8) {
                        Text("训练负荷 ATL / CTL").font(.headline)
                        IOSLoadChart().frame(height: 120)
                        HStack(spacing: 16) {
                            Label("ATL 62", systemImage: "circle.fill").foregroundStyle(.orange)
                            Label("CTL 48", systemImage: "circle.fill").foregroundStyle(.cyan)
                        }
                        .font(.caption)
                    }
                    .padding()
                    .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))

                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "sparkles").foregroundStyle(.purple)
                        Text("急性负荷高于慢性负荷 14 点，短期疲劳累积中。建议未来 2 天降低强度。")
                            .font(.subheadline)
                    }
                    .padding()
                    .background(Color.purple.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
                }
                .padding()
            }
            .navigationTitle("趋势")
        }
    }

    private func barColor(_ v: Int) -> Color { v >= 80 ? .green : v >= 70 ? .cyan : .orange }
}

private struct IOSLoadChart: View {
    private let acute: [CGFloat] = [0.62, 0.55, 0.68, 0.42, 0.53, 0.30, 0.40, 0.24]
    private let chronic: [CGFloat] = [0.80, 0.78, 0.75, 0.72, 0.70, 0.67, 0.65, 0.62]
    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                path(for: acute, in: geo.size).stroke(Color.orange, lineWidth: 3)
                path(for: chronic, in: geo.size).stroke(Color.cyan, lineWidth: 3)
            }
        }
    }
    private func path(for values: [CGFloat], in size: CGSize) -> Path {
        var p = Path()
        let step = size.width / CGFloat(values.count - 1)
        for (i, v) in values.enumerated() {
            let point = CGPoint(x: CGFloat(i) * step, y: size.height * (1 - v))
            if i == 0 { p.move(to: point) } else { p.addLine(to: point) }
        }
        return p
    }
}

private struct IOSMetricCard: View {
    let icon: String
    let label: String
    let value: String
    var note: String = ""
    var color: Color = .primary
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(label, systemImage: icon).font(.caption).foregroundStyle(.secondary)
            Text(value).font(.title2.weight(.semibold)).foregroundStyle(color)
            if !note.isEmpty { Text(note).font(.caption2).foregroundStyle(.secondary) }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 16))
    }
}
