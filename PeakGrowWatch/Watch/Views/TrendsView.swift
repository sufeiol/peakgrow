import SwiftUI

struct TrendsView: View {
    private let readiness = [71, 84, 68, 79, 88, 72, 82]
    private let dayLabels = ["六", "日", "一", "二", "三", "四", "五"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                Text("近 7 天恢复值")
                    .font(.system(size: 11, weight: .semibold))
                HStack(alignment: .bottom, spacing: 5) {
                    ForEach(0..<readiness.count, id: \.self) { index in
                        VStack(spacing: 3) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(barColor(readiness[index]))
                                .frame(height: CGFloat(readiness[index]) * 0.42)
                            Text(dayLabels[index])
                                .font(.system(size: 8))
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 60)

                Divider()

                Text("训练负荷 ATL / CTL")
                    .font(.system(size: 11, weight: .semibold))
                LoadChart()
                    .frame(height: 66)
                HStack(spacing: 10) {
                    Label("ATL 62", systemImage: "circle.fill")
                        .font(.system(size: 9)).foregroundStyle(.orange)
                    Label("CTL 48", systemImage: "circle.fill")
                        .font(.system(size: 9)).foregroundStyle(.cyan)
                }

                Divider()

                VStack(alignment: .leading, spacing: 3) {
                    Text("✦ 洞察").font(.system(size: 11, weight: .semibold))
                    Text("急性负荷高于慢性负荷 14 点，短期疲劳累积中。建议未来 2 天降低强度。")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                }
                .padding(9)
                .background(Color.purple.opacity(0.10))
                .clipShape(RoundedRectangle(cornerRadius: 13))
            }
            .padding(.vertical, 4)
        }
        .navigationTitle("趋势")
    }

    private func barColor(_ value: Int) -> Color {
        value >= 80 ? .green : value >= 70 ? .cyan : .orange
    }
}

private struct LoadChart: View {
    private let acute: [CGFloat] = [0.62, 0.55, 0.68, 0.42, 0.53, 0.30, 0.40, 0.24]
    private let chronic: [CGFloat] = [0.80, 0.78, 0.75, 0.72, 0.70, 0.67, 0.65, 0.62]

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .bottom) {
                path(for: acute, in: geo.size)
                    .stroke(Color.orange, lineWidth: 2)
                path(for: chronic, in: geo.size)
                    .stroke(Color.cyan, lineWidth: 2)
            }
        }
    }

    private func path(for values: [CGFloat], in size: CGSize) -> Path {
        var path = Path()
        let step = size.width / CGFloat(values.count - 1)
        for (index, value) in values.enumerated() {
            let point = CGPoint(x: CGFloat(index) * step, y: size.height * (1 - value))
            if index == 0 { path.move(to: point) } else { path.addLine(to: point) }
        }
        return path
    }
}
