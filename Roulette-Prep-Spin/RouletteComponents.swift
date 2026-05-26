import SwiftUI

struct RouletteWheelView: View {
    var kind: WheelKind
    var rotation: Angle
    var lastNumber: Int?

    private var order: [Int] {
        kind == .european ? RouletteMath.europeanOrder : RouletteMath.americanOrder
    }

    var body: some View {
        ZStack {
            Canvas { context, size in
                let rect = CGRect(origin: .zero, size: size).insetBy(dx: 8, dy: 8)
                let center = CGPoint(x: rect.midX, y: rect.midY)
                let radius = min(rect.width, rect.height) / 2
                let inner = radius * 0.33
                let segment = 360.0 / Double(order.count)

                for (index, number) in order.enumerated() {
                    let start = Angle.degrees(Double(index) * segment - 90)
                    let end = Angle.degrees(Double(index + 1) * segment - 90)
                    var path = Path()
                    path.addArc(center: center, radius: radius, startAngle: start, endAngle: end, clockwise: false)
                    path.addArc(center: center, radius: inner, startAngle: end, endAngle: start, clockwise: true)
                    path.closeSubpath()
                    context.fill(path, with: .color(RouletteMath.color(for: number)))
                    context.stroke(path, with: .color(CasinoColor.gold.opacity(0.55)), lineWidth: 0.7)
                }

                context.stroke(Path(ellipseIn: rect), with: .color(CasinoColor.gold), lineWidth: 3)
                context.stroke(Path(ellipseIn: rect.insetBy(dx: radius * 0.12, dy: radius * 0.12)), with: .color(CasinoColor.gold.opacity(0.6)), lineWidth: 1)
                context.fill(Path(ellipseIn: CGRect(x: center.x - inner + 8, y: center.y - inner + 8, width: (inner - 8) * 2, height: (inner - 8) * 2)), with: .color(CasinoColor.panel))
                context.stroke(Path(ellipseIn: CGRect(x: center.x - inner + 8, y: center.y - inner + 8, width: (inner - 8) * 2, height: (inner - 8) * 2)), with: .color(CasinoColor.gold), lineWidth: 2)
            }
            .rotationEffect(rotation)
            .shadow(color: CasinoColor.gold.opacity(0.35), radius: 22)

            ForEach(Array(order.enumerated()), id: \.offset) { index, number in
                GeometryReader { proxy in
                    let radius = min(proxy.size.width, proxy.size.height) * 0.37
                    let segment = 360.0 / Double(order.count)
                    let angle = Double(index) * segment + (segment / 2) - 90
                    Text(number == -1 ? "00" : "\(number)")
                        .font(.system(size: kind == .american ? 6 : 7, weight: .bold, design: .rounded))
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(angle + 90))
                        .position(
                            x: proxy.size.width / 2 + cos(angle * .pi / 180) * radius,
                            y: proxy.size.height / 2 + sin(angle * .pi / 180) * radius
                        )
                }
                .rotationEffect(rotation)
            }

            Circle()
                .fill(CasinoColor.gold)
                .frame(width: 18, height: 18)
                .shadow(color: CasinoColor.gold.opacity(0.6), radius: 10)

            if let lastNumber {
                VStack {
                    Spacer()
                    Text(lastNumber == -1 ? "00" : "\(lastNumber)")
                        .font(.system(.headline, design: .rounded).weight(.bold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(Circle().fill(RouletteMath.color(for: lastNumber)))
                        .overlay(Circle().stroke(.white.opacity(0.5)))
                        .offset(y: 22)
                }
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityLabel("\(kind.title) wheel")
    }
}

struct ChipSelector: View {
    @Binding var selection: Int
    let chips = [1, 5, 25, 100, 500]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(chips, id: \.self) { chip in
                Button {
                    selection = chip
                } label: {
                    Text("\(chip)")
                        .font(.system(.callout, design: .monospaced).weight(.bold))
                        .foregroundStyle(chip == 1 ? .black : .white)
                        .frame(width: chip == selection ? 54 : 48, height: chip == selection ? 54 : 48)
                        .background(Circle().fill(color(for: chip)))
                        .overlay(Circle().stroke(chip == selection ? CasinoColor.softGold : .white.opacity(0.4), lineWidth: chip == selection ? 3 : 1))
                        .shadow(color: chip == selection ? CasinoColor.gold.opacity(0.45) : .clear, radius: 12)
                }
                .accessibilityLabel("Select \(chip) dollar chip")
            }
        }
    }

    private func color(for chip: Int) -> Color {
        switch chip {
        case 1: Color(red: 0.92, green: 0.90, blue: 0.90)
        case 5: CasinoColor.rouletteRed
        case 25: CasinoColor.winGreen
        case 100: CasinoColor.nearBlack
        default: CasinoColor.purpleChip
        }
    }
}

struct RouletteTableView: View {
    var bets: [RouletteBet]
    var placeNumber: (Int) -> Void
    var placeOutside: (BetType) -> Void

    private let rows = [
        [3, 6, 9, 12, 15, 18, 21, 24, 27, 30, 33, 36],
        [2, 5, 8, 11, 14, 17, 20, 23, 26, 29, 32, 35],
        [1, 4, 7, 10, 13, 16, 19, 22, 25, 28, 31, 34]
    ]

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                numberCell(0, height: 106)
                VStack(spacing: 4) {
                    ForEach(rows.indices, id: \.self) { row in
                        HStack(spacing: 4) {
                            ForEach(rows[row], id: \.self) { number in
                                numberCell(number, height: 32)
                            }
                        }
                    }
                }
            }
            HStack(spacing: 4) {
                outsideButton("1st 12", .firstDozen)
                outsideButton("2nd 12", .secondDozen)
                outsideButton("3rd 12", .thirdDozen)
            }
            HStack(spacing: 4) {
                outsideButton("1-18", .low)
                outsideButton("EVEN", .even)
                outsideButton("RED", .red, fill: CasinoColor.rouletteRed)
                outsideButton("BLACK", .black)
                outsideButton("ODD", .odd)
                outsideButton("19-36", .high)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(Color.green.opacity(0.10)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.green.opacity(0.25)))
    }

    private func numberCell(_ number: Int, height: CGFloat) -> some View {
        Button {
            placeNumber(number)
        } label: {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(RouletteMath.color(for: number).opacity(number == 0 ? 0.85 : 1))
                Text("\(number)")
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                if let chip = chipAmount(type: .straight, number: number) {
                    Text("$\(chip)")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .padding(3)
                        .background(Circle().fill(CasinoColor.softGold))
                        .offset(x: 6, y: -8)
                }
            }
            .frame(minWidth: 22, maxWidth: .infinity, minHeight: height, maxHeight: height)
        }
        .accessibilityLabel("Bet on number \(number)")
    }

    private func outsideButton(_ title: String, _ type: BetType, fill: Color = CasinoColor.panelAlt) -> some View {
        Button {
            placeOutside(type)
        } label: {
            ZStack(alignment: .topTrailing) {
                RoundedRectangle(cornerRadius: 5)
                    .fill(fill.opacity(0.96))
                Text(title)
                    .font(.system(.caption, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.7)
                    .lineLimit(1)
                if let chip = chipAmount(type: type, number: nil) {
                    Text("$\(chip)")
                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                        .foregroundStyle(.black)
                        .padding(3)
                        .background(Circle().fill(CasinoColor.softGold))
                        .offset(x: 6, y: -8)
                }
            }
            .frame(minHeight: 32)
        }
        .accessibilityLabel("Bet on \(title)")
    }

    private func chipAmount(type: BetType, number: Int?) -> Int? {
        let amount = bets.filter { $0.type == type && $0.number == number }.reduce(0) { $0 + $1.amount }
        return amount > 0 ? amount : nil
    }
}
