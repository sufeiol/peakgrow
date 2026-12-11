import SwiftUI

/// 圆环进度，用于恢复值、消耗等指标。
struct ProgressRing<Content: View>: View {
    let value: Double      // 0 - 100
    let color: Color
    let lineWidth: CGFloat
    let content: Content

    init(value: Double, color: Color, lineWidth: CGFloat = 12,
         @ViewBuilder content: () -> Content) {
        self.value = value
        self.color = color
        self.lineWidth = lineWidth
        self.content = content()
    }

    var body: some View {
        ZStack {
            Circle()
                .stroke(color.opacity(0.16), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(1, max(0, value / 100))))
                .stroke(
                    LinearGradient(colors: [color.opacity(0.65), color],
                                   startPoint: .topLeading, endPoint: .bottomTrailing),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.easeOut(duration: 0.8), value: value)
            content()
        }
    }
}

/// 小指标卡。
struct MetricCard: View {
    let icon: String
    let label: String
    let value: String
    var color: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Text(icon).font(.system(size: 10))
                Text(label).font(.system(size: 10)).foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 18, weight: .semibold, design: .rounded))
                .foregroundStyle(color)
                .minimumScaleFactor(0.7)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(9)
        .background(Color.white.opacity(0.055))
        .clipShape(RoundedRectangle(cornerRadius: 13))
    }
}

/// 按阶段生长的植物。
struct PlantView: View {
    let stage: Int

    var body: some View {
        ZStack(alignment: .bottom) {
            Ellipse()
                .fill(Color.green.opacity(0.12))
                .frame(width: 116, height: 10)
                .offset(y: -3)

            // 花盆
            Path { path in
                path.move(to: CGPoint(x: 48, y: 106))
                path.addLine(to: CGPoint(x: 102, y: 106))
                path.addLine(to: CGPoint(x: 96, y: 130))
                path.addLine(to: CGPoint(x: 54, y: 130))
                path.closeSubpath()
            }
            .fill(Color(red: 0.66, green: 0.42, blue: 0.27))

            if stage >= 1 {
                stem
                leaf(x: -11, y: -22, angle: -28, size: 15)
                leaf(x: 11, y: -24, angle: 28, size: 15)
            }
            if stage >= 2 {
                leaf(x: -17, y: -40, angle: -25, size: 13)
                leaf(x: 17, y: -42, angle: 25, size: 13)
            }
            if stage >= 3 {
                Path { path in
                    path.move(to: CGPoint(x: 75, y: 62))
                    path.addLine(to: CGPoint(x: 55, y: 46))
                    path.move(to: CGPoint(x: 75, y: 68))
                    path.addLine(to: CGPoint(x: 95, y: 50))
                }
                .stroke(Color(red: 0.48, green: 0.35, blue: 0.23), lineWidth: 3)
                leaf(x: -22, y: -52, angle: -18, size: 19)
                leaf(x: 22, y: -56, angle: 18, size: 19)
                leaf(x: 0, y: -70, angle: 0, size: 22)
            }
            if stage >= 4 {
                leaf(x: -30, y: -68, angle: -20, size: 16)
                leaf(x: 30, y: -72, angle: 20, size: 16)
                Circle().fill(Color.yellow).frame(width: 6, height: 6)
                    .offset(x: -13, y: -58)
                Circle().fill(Color.orange).frame(width: 6, height: 6)
                    .offset(x: 15, y: -64)
            }
        }
        .frame(width: 150, height: 140)
        .animation(.spring(response: 0.5, dampingFraction: 0.7), value: stage)
    }

    private var stem: some View {
        Path { path in
            path.move(to: CGPoint(x: 75, y: 107))
            path.addCurve(to: CGPoint(x: 75, y: 48),
                          control1: CGPoint(x: 71, y: 84),
                          control2: CGPoint(x: 79, y: 66))
        }
        .stroke(Color(red: 0.31, green: 0.80, blue: 0.45), lineWidth: stage >= 3 ? 5 : 3.5)
    }

    private func leaf(x: CGFloat, y: CGFloat, angle: Double, size: CGFloat) -> some View {
        Ellipse()
            .fill(LinearGradient(colors: [Color(red: 0.49, green: 0.94, blue: 0.65),
                                          Color(red: 0.24, green: 0.86, blue: 0.51)],
                                 startPoint: .top, endPoint: .bottom))
            .frame(width: size * 1.7, height: size)
            .rotationEffect(.degrees(angle))
            .offset(x: x, y: y)
    }
}
