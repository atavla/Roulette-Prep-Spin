import SwiftUI

struct AppBackground: View {
    var body: some View {
        LinearGradient(
            colors: [CasinoColor.felt.opacity(0.72), CasinoColor.background, .black],
            startPoint: .top,
            endPoint: .bottom
        )
        .ignoresSafeArea()
    }
}

struct BrandHeader: View {
    var showBell = true

    var body: some View {
        HStack(spacing: 10) {
            Circle()
                .fill(CasinoColor.gold)
                .frame(width: 24, height: 24)
                .shadow(color: CasinoColor.gold.opacity(0.35), radius: 8)
            Text("Roulette Prep")
                .font(.system(.headline, design: .serif).weight(.bold))
                .textCase(.uppercase)
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            Spacer()
            Text("0% Ready")
                .font(.system(.caption2, design: .monospaced))
                .foregroundStyle(CasinoColor.gold)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(Capsule().fill(CasinoColor.gold.opacity(0.10)))
                .overlay(Capsule().stroke(CasinoColor.gold.opacity(0.35)))
            if showBell {
                Image(systemName: "bell")
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Notifications")
            }
        }
        .padding(.horizontal, 20)
        .padding(.top, 12)
        .padding(.bottom, 12)
        .background(.black.opacity(0.28))
    }
}

struct CasinoCard<Content: View>: View {
    var tint: Color = CasinoColor.gold.opacity(0.22)
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(CasinoColor.panel.opacity(0.94))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(tint, lineWidth: 1)
            )
    }
}

struct PrimaryGoldButton: View {
    var title: String
    var systemImage: String?
    var isDisabled = false
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                }
                Text(title)
                    .font(.system(.headline, design: .serif).weight(.bold))
                    .textCase(.uppercase)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 15)
            .foregroundStyle(.black)
            .background(
                Capsule()
                    .fill(LinearGradient(colors: [CasinoColor.softGold, CasinoColor.gold], startPoint: .topLeading, endPoint: .bottomTrailing))
            )
            .shadow(color: CasinoColor.gold.opacity(isDisabled ? 0 : 0.42), radius: 16)
            .opacity(isDisabled ? 0.45 : 1)
        }
        .disabled(isDisabled)
        .accessibilityLabel(title)
    }
}

struct ProgressRing: View {
    var value: Double
    var lineWidth: CGFloat = 8
    var size: CGFloat = 112

    var body: some View {
        ZStack {
            Circle()
                .stroke(CasinoColor.gold.opacity(0.15), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(value, 1)))
                .stroke(CasinoColor.gold, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 2) {
                Text("\(Int((value * 100).rounded()))%")
                    .font(.system(.title3, design: .monospaced).weight(.bold))
                    .foregroundStyle(CasinoColor.softGold)
                Text(value >= 1 ? "Ready" : "Not Prepared")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(value >= 1 ? CasinoColor.winGreen : .pink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
        }
        .frame(width: size, height: size)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Readiness \(Int((value * 100).rounded())) percent")
    }
}

struct MetricTile: View {
    var title: String
    var value: String
    var symbol: String
    var color: Color = CasinoColor.gold

    var body: some View {
        VStack(spacing: 9) {
            Image(systemName: symbol)
                .font(.caption.weight(.bold))
                .foregroundStyle(color)
            Text(value)
                .font(.system(.title3, design: .monospaced).weight(.bold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, minHeight: 96)
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 14).fill(CasinoColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(CasinoColor.gold.opacity(0.18)))
        .accessibilityElement(children: .combine)
    }
}

struct AdaptiveGraphic<Content: View>: View {
    var mode: GraphicFitMode
    @ViewBuilder var content: Content

    var body: some View {
        GeometryReader { proxy in
            content
                .frame(width: proxy.size.width, height: proxy.size.height)
                .clipped()
                .aspectRatio(contentMode: swiftUIMode)
        }
    }

    private var swiftUIMode: ContentMode {
        switch mode {
        case .cover: .fill
        case .contain: .fit
        case .fill: .fill
        }
    }
}

struct DismissKeyboardModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .scrollDismissesKeyboard(.interactively)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
                    }
                }
            }
    }
}

extension View {
    func keyboardDismissTools() -> some View {
        modifier(DismissKeyboardModifier())
    }
}

struct BankrollChartEntry: Identifiable, Hashable {
    var id: Int
    var label: String
    var value: Int
    var result: String
    var profit: Int
}

struct LineChart: View {
    var entries: [BankrollChartEntry]
    @State private var selectedIndex: Int?

    var body: some View {
        GeometryReader { proxy in
            let axisWidth: CGFloat = 42
            let plotRect = CGRect(x: axisWidth, y: 18, width: max(proxy.size.width - axisWidth - 8, 1), height: max(proxy.size.height - 42, 1))
            let scale = chartScale
            let points = normalizedPoints(in: plotRect, scale: scale)
            ZStack {
                RoundedRectangle(cornerRadius: 12)
                    .fill(.white.opacity(0.04))

                ForEach(axisTicks(for: scale), id: \.self) { tick in
                    let y = yPosition(for: tick, in: plotRect, scale: scale)
                    Path { path in
                        path.move(to: CGPoint(x: plotRect.minX, y: y))
                        path.addLine(to: CGPoint(x: plotRect.maxX, y: y))
                    }
                    .stroke(.white.opacity(0.05), lineWidth: 1)

                    Text("\(tick)")
                        .font(.system(size: 9, weight: .medium, design: .monospaced))
                        .foregroundStyle(.secondary.opacity(0.75))
                        .frame(width: axisWidth - 8, alignment: .trailing)
                        .position(x: (axisWidth - 8) / 2, y: y)
                }

                Path { path in
                    guard let first = points.first else { return }
                    path.move(to: first)
                    for point in points.dropFirst() {
                        path.addLine(to: point)
                    }
                }
                .stroke(CasinoColor.gold, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                ForEach(Array(points.enumerated()), id: \.offset) { _, point in
                    Circle()
                        .fill(CasinoColor.softGold)
                        .frame(width: 7, height: 7)
                        .position(point)
                }

                if let selectedIndex,
                   entries.indices.contains(selectedIndex),
                   points.indices.contains(selectedIndex) {
                    let entry = entries[selectedIndex]
                    let point = points[selectedIndex]
                    Path { path in
                        path.move(to: CGPoint(x: point.x, y: plotRect.minY))
                        path.addLine(to: CGPoint(x: point.x, y: plotRect.maxY))
                    }
                    .stroke(CasinoColor.gold.opacity(0.38), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                    VStack(alignment: .leading, spacing: 4) {
                        Text(entry.label)
                            .font(.system(.subheadline, design: .rounded).weight(.semibold))
                            .foregroundStyle(.white)
                        Text("v: \(entry.value)")
                            .font(.system(.caption, design: .monospaced).weight(.semibold))
                            .foregroundStyle(CasinoColor.softGold)
                        Text("\(entry.result)  \(entry.profit >= 0 ? "+" : "")\(entry.profit)")
                            .font(.system(.caption2, design: .monospaced).weight(.semibold))
                            .foregroundStyle(entry.profit >= 0 ? CasinoColor.winGreen : .pink)
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(.black)
                            .shadow(color: .black.opacity(0.32), radius: 12, y: 6)
                    )
                    .position(tooltipPosition(for: point, in: proxy.size))
                }

                VStack {
                    Spacer()
                    HStack {
                        ForEach(Array(entries.enumerated()), id: \.offset) { index, entry in
                            if shouldShowAxisLabel(at: index) {
                                Text(entry.label)
                                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity)
                            } else {
                                Spacer().frame(maxWidth: .infinity)
                            }
                        }
                    }
                    .padding(.horizontal, 4)
                }
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { value in
                        selectedIndex = nearestIndex(to: value.location.x, points: points)
                    }
            )
            .onAppear {
                selectedIndex = entries.isEmpty ? nil : min(entries.count - 1, 3)
            }
            .onChange(of: entries) { _, newValue in
                selectedIndex = newValue.isEmpty ? nil : min(newValue.count - 1, selectedIndex ?? newValue.count - 1)
            }
        }
        .frame(height: 156)
        .accessibilityLabel("Bankroll progress chart")
    }

    private var chartScale: ClosedRange<Int> {
        let source = entries.isEmpty ? [1000] : entries.map(\.value)
        let minValue = source.min() ?? 0
        let maxValue = source.max() ?? 1
        let rawRange = max(maxValue - minValue, 1)
        let padding = max(Int(Double(rawRange) * 0.16), 50)
        let lower = max(0, minValue - padding)
        let upper = maxValue + padding
        return lower...max(upper, lower + 1)
    }

    private func normalizedPoints(in rect: CGRect, scale: ClosedRange<Int>) -> [CGPoint] {
        let source = entries.isEmpty ? [1000] : entries.map(\.value)
        let minValue = scale.lowerBound
        let maxValue = scale.upperBound
        let range = max(maxValue - minValue, 1)
        return source.enumerated().map { index, value in
            let x = rect.minX + CGFloat(index) / CGFloat(max(source.count - 1, 1)) * rect.width
            let yRatio = CGFloat(value - minValue) / CGFloat(range)
            let y = rect.maxY - (yRatio * rect.height)
            return CGPoint(x: x, y: y)
        }
    }

    private func axisTicks(for scale: ClosedRange<Int>) -> [Int] {
        let range = max(scale.upperBound - scale.lowerBound, 1)
        let rawStep = Double(range) / 4.0
        let magnitude = pow(10.0, floor(log10(max(rawStep, 1))))
        let normalized = rawStep / magnitude
        let niceMultiplier: Double
        if normalized <= 1 {
            niceMultiplier = 1
        } else if normalized <= 2 {
            niceMultiplier = 2
        } else if normalized <= 5 {
            niceMultiplier = 5
        } else {
            niceMultiplier = 10
        }
        let step = max(Int(niceMultiplier * magnitude), 1)
        let first = Int(floor(Double(scale.lowerBound) / Double(step))) * step
        let last = Int(ceil(Double(scale.upperBound) / Double(step))) * step
        return Array(
            stride(from: first, through: last, by: step)
                .filter { $0 >= 0 && $0 >= scale.lowerBound && $0 <= scale.upperBound }
                .suffix(5)
        )
    }

    private func yPosition(for value: Int, in rect: CGRect, scale: ClosedRange<Int>) -> CGFloat {
        let range = max(scale.upperBound - scale.lowerBound, 1)
        let ratio = CGFloat(value - scale.lowerBound) / CGFloat(range)
        return rect.maxY - ratio * rect.height
    }

    private func nearestIndex(to x: CGFloat, points: [CGPoint]) -> Int? {
        guard !points.isEmpty else { return nil }
        return points.enumerated().min(by: { abs($0.element.x - x) < abs($1.element.x - x) })?.offset
    }

    private func tooltipPosition(for point: CGPoint, in size: CGSize) -> CGPoint {
        let width: CGFloat = 96
        let height: CGFloat = 82
        let proposedX = point.x + 36
        let x = min(max(proposedX, width / 2 + 6), size.width - width / 2 - 6)
        let y = max(point.y - 30, height / 2 + 6)
        return CGPoint(x: x, y: y)
    }

    private func shouldShowAxisLabel(at index: Int) -> Bool {
        entries.count <= 6 || index == 0 || index == entries.count - 1 || index.isMultiple(of: 2)
    }
}

struct PieChart: View {
    var segments: [(Color, Double)]

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size).insetBy(dx: 8, dy: 8)
            var start = Angle.degrees(-90)
            for segment in segments {
                let end = start + .degrees(segment.1 * 360)
                var path = Path()
                path.move(to: CGPoint(x: rect.midX, y: rect.midY))
                path.addArc(center: CGPoint(x: rect.midX, y: rect.midY), radius: min(rect.width, rect.height) / 2, startAngle: start, endAngle: end, clockwise: false)
                path.closeSubpath()
                context.fill(path, with: .color(segment.0))
                start = end
            }
            let hole = Path(ellipseIn: rect.insetBy(dx: rect.width * 0.28, dy: rect.height * 0.28))
            context.fill(hole, with: .color(CasinoColor.panel))
        }
        .frame(width: 116, height: 116)
        .accessibilityLabel("Bet distribution chart")
    }
}
