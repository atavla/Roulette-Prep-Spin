import Foundation
import SwiftUI

enum WheelKind: String, Codable, CaseIterable, Identifiable {
    case european
    case american

    var id: String { rawValue }

    var title: String {
        switch self {
        case .european: "European Roulette"
        case .american: "American Roulette"
        }
    }

    var sectorCount: Int {
        switch self {
        case .european: 37
        case .american: 38
        }
    }

    var houseEdge: String {
        switch self {
        case .european: "2.70%"
        case .american: "5.26%"
        }
    }
}

enum WheelSpeed: String, Codable, CaseIterable, Identifiable {
    case calm
    case normal
    case fast

    var id: String { rawValue }

    var title: String {
        switch self {
        case .calm: "Calm"
        case .normal: "Normal"
        case .fast: "Fast"
        }
    }
}

enum BetType: String, Codable, CaseIterable, Identifiable {
    case straight
    case red
    case black
    case even
    case odd
    case low
    case high
    case firstDozen
    case secondDozen
    case thirdDozen

    var id: String { rawValue }

    var title: String {
        switch self {
        case .straight: "Number"
        case .red: "Red"
        case .black: "Black"
        case .even: "Even"
        case .odd: "Odd"
        case .low: "1-18"
        case .high: "19-36"
        case .firstDozen: "1st 12"
        case .secondDozen: "2nd 12"
        case .thirdDozen: "3rd 12"
        }
    }

    var payout: Int {
        switch self {
        case .straight: 35
        case .firstDozen, .secondDozen, .thirdDozen: 2
        default: 1
        }
    }
}

struct RouletteBet: Identifiable, Codable, Hashable {
    var id = UUID()
    var type: BetType
    var number: Int?
    var amount: Int
}

struct SpinRecord: Identifiable, Codable, Hashable {
    var id = UUID()
    var number: Int
    var amountBet: Int
    var profit: Int
    var bets: [RouletteBet]?
    var date = Date()
}

struct ChecklistItem: Identifiable, Codable, Hashable {
    var id = UUID()
    var title: String
    var note: String
    var isComplete: Bool
    var isCustom: Bool
}

struct AcademyLesson: Identifiable, Codable, Hashable {
    var id: Int
    var title: String
    var summary: String
    var body: String
    var category: String
    var symbol: String
}

struct AppData: Codable {
    var playerName: String
    var hasCompletedOnboarding: Bool
    var defaultWheel: WheelKind
    var wheelSpeed: WheelSpeed
    var notificationsEnabled: Bool
    var virtualBalance: Int
    var checklist: [ChecklistItem]
    var favoriteLessonIDs: Set<Int>
    var spinHistory: [SpinRecord]
    var completedPlans: Int

    static var fresh: AppData {
        AppData(
            playerName: "Player",
            hasCompletedOnboarding: false,
            defaultWheel: .european,
            wheelSpeed: .normal,
            notificationsEnabled: true,
            virtualBalance: 1000,
            checklist: ChecklistItem.defaults,
            favoriteLessonIDs: [],
            spinHistory: [],
            completedPlans: 0
        )
    }
}

extension ChecklistItem {
    static var defaults: [ChecklistItem] {
        [
            ChecklistItem(title: "Session bankroll defined and set aside", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Playing strategy selected", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Stop-Loss amount confirmed", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Take-Profit target set", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Emotional state: calm and focused", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Session time limit decided", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "No alcohol or significant distractions", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Device charged and connection stable", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Last session notes reviewed", note: "", isComplete: false, isCustom: false),
            ChecklistItem(title: "Emergency funds separate from bankroll", note: "", isComplete: false, isCustom: false)
        ]
    }
}

enum GraphicFitMode {
    case cover
    case contain
    case fill
}

enum RouletteMath {
    static let redNumbers: Set<Int> = [1,3,5,7,9,12,14,16,18,19,21,23,25,27,30,32,34,36]
    static let europeanOrder = [0,32,15,19,4,21,2,25,17,34,6,27,13,36,11,30,8,23,10,5,24,16,33,1,20,14,31,9,22,18,29,7,28,12,35,3,26]
    static let americanOrder = [0,28,9,26,30,11,7,20,32,17,5,22,34,15,3,24,36,13,1,-1,27,10,25,29,12,8,19,31,18,6,21,33,16,4,23,35,14,2]

    static func isRed(_ number: Int) -> Bool {
        redNumbers.contains(number)
    }

    static func color(for number: Int) -> Color {
        if number <= 0 { return .green }
        return isRed(number) ? CasinoColor.rouletteRed : CasinoColor.nearBlack
    }

    static func numbers(for bet: RouletteBet) -> Set<Int> {
        switch bet.type {
        case .straight:
            if let number = bet.number { return [number] }
            return []
        case .red:
            return redNumbers
        case .black:
            return Set((1...36).filter { !redNumbers.contains($0) })
        case .even:
            return Set((1...36).filter { $0.isMultiple(of: 2) })
        case .odd:
            return Set((1...36).filter { !$0.isMultiple(of: 2) })
        case .low:
            return Set(1...18)
        case .high:
            return Set(19...36)
        case .firstDozen:
            return Set(1...12)
        case .secondDozen:
            return Set(13...24)
        case .thirdDozen:
            return Set(25...36)
        }
    }
}

enum CasinoColor {
    static let felt = Color(red: 0.02, green: 0.07, blue: 0.05)
    static let background = Color(red: 0.05, green: 0.05, blue: 0.05)
    static let panel = Color(red: 0.09, green: 0.09, blue: 0.09)
    static let panelAlt = Color(red: 0.12, green: 0.12, blue: 0.12)
    static let gold = Color(red: 0.83, green: 0.68, blue: 0.22)
    static let softGold = Color(red: 0.98, green: 0.83, blue: 0.32)
    static let rouletteRed = Color(red: 0.76, green: 0.10, blue: 0.21)
    static let winGreen = Color(red: 0.20, green: 0.78, blue: 0.45)
    static let purpleChip = Color(red: 0.49, green: 0.18, blue: 0.87)
    static let nearBlack = Color(red: 0.03, green: 0.03, blue: 0.03)
}
