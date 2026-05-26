import Foundation
import SwiftUI
import Combine

@MainActor
final class RouletteAppStore: ObservableObject {
    @Published private(set) var data: AppData
    @Published var selectedChip = 25
    @Published var currentBets: [RouletteBet] = []
    @Published var lastErrorMessage: String?
    @Published var lastSuccessMessage: String?
    @Published var isSpinning = false
    @Published var wheelRotation = Angle.zero
    @Published var activeWheel: WheelKind

    private let storageURL: URL
    private let encoder = JSONEncoder()
    private let decoder = JSONDecoder()

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
        storageURL = (documents ?? FileManager.default.temporaryDirectory).appendingPathComponent("roulette-prep-spin-data.json")
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let loadedData: AppData
        if let saved = try? Data(contentsOf: storageURL),
           let decoded = try? decoder.decode(AppData.self, from: saved) {
            loadedData = decoded
        } else {
            loadedData = .fresh
        }
        data = loadedData
        activeWheel = loadedData.defaultWheel
    }

    var readiness: Double {
        guard !data.checklist.isEmpty else { return 0 }
        let checklistScore = Double(data.checklist.filter(\.isComplete).count) / Double(data.checklist.count)
        let practiceScore = min(Double(data.spinHistory.count) / 25.0, 1.0)
        return min((checklistScore * 0.75) + (practiceScore * 0.25), 1.0)
    }

    var currentBetTotal: Int {
        currentBets.reduce(0) { $0 + $1.amount }
    }

    var completedChecklistCount: Int {
        data.checklist.filter(\.isComplete).count
    }

    var winRate: Int {
        guard !data.spinHistory.isEmpty else { return 0 }
        let wins = data.spinHistory.filter { $0.profit > 0 }.count
        return Int((Double(wins) / Double(data.spinHistory.count) * 100).rounded())
    }

    var roiPercent: Double {
        let staked = data.spinHistory.reduce(0) { $0 + $1.amountBet }
        guard staked > 0 else { return 0 }
        let profit = data.spinHistory.reduce(0) { $0 + $1.profit }
        return Double(profit) / Double(staked) * 100
    }

    var averageBet: Int {
        guard !data.spinHistory.isEmpty else { return selectedChip }
        let staked = data.spinHistory.reduce(0) { $0 + $1.amountBet }
        return max(1, staked / data.spinHistory.count)
    }

    func finishOnboarding() {
        data.hasCompletedOnboarding = true
        save()
    }

    func updatePlayerName(_ name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            lastErrorMessage = "Enter a player name first."
            return
        }
        data.playerName = trimmed
        save()
    }

    func toggleFavorite(_ lessonID: Int) {
        if data.favoriteLessonIDs.contains(lessonID) {
            data.favoriteLessonIDs.remove(lessonID)
            lastSuccessMessage = "Removed from favorites."
        } else {
            data.favoriteLessonIDs.insert(lessonID)
            lastSuccessMessage = "Saved to favorites."
        }
        save()
    }

    func addChecklistItem(title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count >= 3 else {
            lastErrorMessage = "Add a checklist item with at least 3 characters."
            return
        }
        data.checklist.append(ChecklistItem(title: trimmed, note: "", isComplete: false, isCustom: true))
        save()
    }

    func confirmChecklistItem(id: UUID, note: String) {
        guard let index = data.checklist.firstIndex(where: { $0.id == id }) else { return }
        data.checklist[index].isComplete = true
        data.checklist[index].note = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if data.checklist.allSatisfy(\.isComplete) {
            data.completedPlans += 1
            lastSuccessMessage = "Plan complete. Your session rules are locked in."
        }
        save()
    }

    func uncheckChecklistItem(id: UUID) {
        guard let index = data.checklist.firstIndex(where: { $0.id == id }) else { return }
        data.checklist[index].isComplete = false
        data.checklist[index].note = ""
        save()
    }

    func deleteChecklistItem(at offsets: IndexSet) {
        let canDelete = offsets.allSatisfy { data.checklist[$0].isCustom }
        guard canDelete else {
            lastErrorMessage = "Only custom checklist items can be deleted."
            return
        }
        data.checklist.remove(atOffsets: offsets)
        save()
    }

    func deleteChecklistItem(id: UUID) {
        guard let index = data.checklist.firstIndex(where: { $0.id == id }) else { return }
        guard data.checklist[index].isCustom else {
            lastErrorMessage = "Only custom checklist items can be deleted."
            return
        }
        data.checklist.remove(at: index)
        save()
    }

    func resetChecklist() {
        data.checklist = data.checklist.map {
            ChecklistItem(id: $0.id, title: $0.title, note: "", isComplete: false, isCustom: $0.isCustom)
        }
        save()
    }

    func setWheel(_ kind: WheelKind) {
        activeWheel = kind
        data.defaultWheel = kind
        save()
    }

    func setWheelSpeed(_ speed: WheelSpeed) {
        data.wheelSpeed = speed
        save()
    }

    func setNotifications(_ isEnabled: Bool) {
        data.notificationsEnabled = isEnabled
        save()
    }

    func placeStraightBet(_ number: Int) {
        placeBet(type: .straight, number: number)
    }

    func placeBet(type: BetType, number: Int? = nil) {
        guard selectedChip > 0 else { return }
        guard currentBetTotal + selectedChip <= data.virtualBalance else {
            lastErrorMessage = "Your virtual balance cannot cover that chip. Clear the table or choose a smaller chip."
            return
        }
        if let index = currentBets.firstIndex(where: { $0.type == type && $0.number == number }) {
            currentBets[index].amount += selectedChip
        } else {
            currentBets.append(RouletteBet(type: type, number: number, amount: selectedChip))
        }
    }

    func clearBets() {
        currentBets.removeAll()
    }

    func resetSimulatorBalance() {
        data.virtualBalance = 1000
        currentBets.removeAll()
        save()
    }

    func spin() async {
        guard !currentBets.isEmpty else {
            lastErrorMessage = "Place at least one chip before spinning."
            return
        }
        guard currentBetTotal <= data.virtualBalance else {
            lastErrorMessage = "Your current bet is higher than your virtual balance."
            return
        }

        isSpinning = true
        let extraTurns: Double
        switch data.wheelSpeed {
        case .calm: extraTurns = 4
        case .normal: extraTurns = 6
        case .fast: extraTurns = 8
        }
        withAnimation(.easeInOut(duration: data.wheelSpeed == .fast ? 1.2 : 1.8)) {
            wheelRotation += .degrees(360 * extraTurns + Double.random(in: 20...340))
        }
        try? await Task.sleep(nanoseconds: data.wheelSpeed == .fast ? 1_200_000_000 : 1_800_000_000)

        let result = drawNumber()
        let stake = currentBetTotal
        var payout = 0
        for bet in currentBets {
            if RouletteMath.numbers(for: bet).contains(result) {
                payout += bet.amount * (bet.type.payout + 1)
            }
        }
        let profit = payout - stake
        data.virtualBalance = max(0, data.virtualBalance + profit)
        data.spinHistory.insert(SpinRecord(number: result, amountBet: stake, profit: profit, bets: currentBets), at: 0)
        data.spinHistory = Array(data.spinHistory.prefix(80))
        currentBets.removeAll()
        isSpinning = false
        lastSuccessMessage = resultMessage(number: result, profit: profit)
        save()
    }

    func resetAllProgress() {
        data = .fresh
        activeWheel = data.defaultWheel
        currentBets.removeAll()
        selectedChip = 25
        save()
    }

    private func drawNumber() -> Int {
        switch activeWheel {
        case .european:
            return Int.random(in: 0...36)
        case .american:
            let value = Int.random(in: 0...37)
            return value == 37 ? -1 : value
        }
    }

    private func resultMessage(number: Int, profit: Int) -> String {
        let label = number == -1 ? "00" : "\(number)"
        if profit > 0 {
            return "Number \(label). You won $\(profit)."
        }
        if profit < 0 {
            return "Number \(label). Loss \(abs(profit)) virtual dollars."
        }
        return "Number \(label). Break-even spin."
    }

    private func save() {
        do {
            let payload = try encoder.encode(data)
            try payload.write(to: storageURL, options: [.atomic])
        } catch {
            lastErrorMessage = "Could not save your progress. Your current session is still available until the app closes."
        }
    }
}

extension RouletteAppStore {
    static let lessons: [AcademyLesson] = [
        AcademyLesson(id: 1, title: "European vs American Roulette", summary: "The single zero makes a critical difference in house edge.", body: "European roulette features 37 pockets (0-36), giving a house edge of 2.70%. American roulette adds a double zero (00), creating 38 pockets and nearly doubling the house edge to 5.26%. When you can choose, always play European.", category: "Basics", symbol: "🇪🇺"),
        AcademyLesson(id: 2, title: "Outside Bets Protect Bankroll", summary: "Red/Black and Even/Odd pay 1:1 with lower volatility.", body: "Outside bets cover large groups of numbers and usually hit close to 48.6% on a European wheel. They do not beat the house, but they make bankroll swings easier to manage.", category: "Strategies", symbol: "📐"),
        AcademyLesson(id: 3, title: "Single Numbers Are High Risk", summary: "A straight-up bet pays 35:1 but hits rarely.", body: "A straight-up number covers one pocket. On a European wheel the chance is about 2.7%. Use it as a deliberate small-risk choice, not as a recovery tool.", category: "Probability", symbol: "🎯"),
        AcademyLesson(id: 4, title: "The House Edge Never Sleeps", summary: "Betting systems do not change long-term RTP.", body: "Systems can change bet size and volatility, but they cannot change the math of the wheel. The longer you play, the closer your result moves toward the casino edge.", category: "Bankroll", symbol: "🏦"),
        AcademyLesson(id: 5, title: "Dozens and Columns", summary: "Twelve-number bets pay 2:1 and balance risk.", body: "Dozens and columns cover 12 numbers. They win about 32.4% on European roulette and can be useful for structured practice sessions.", category: "Strategies", symbol: "📊"),
        AcademyLesson(id: 6, title: "Sector Bets Need a Plan", summary: "Wheel sectors are different from table layout.", body: "Voisins, Orphelins, and Tiers cover physical zones of the wheel. They can reduce randomness in how you think about coverage, but they require understanding the wheel order.", category: "Strategies", symbol: "🌍"),
        AcademyLesson(id: 7, title: "Progressions Need Hard Limits", summary: "Long losing streaks are normal.", body: "Seven or eight losses in a row can happen. A progression without a hard stop can grow faster than your bankroll and faster than table limits allow.", category: "Bankroll", symbol: "📉"),
        AcademyLesson(id: 8, title: "Table Limits Break Martingale", summary: "Maximum bets prevent endless doubling.", body: "The table limit exists for a reason. If you keep doubling, eventually the next required bet may be too large to place.", category: "Strategies", symbol: "🚧"),
        AcademyLesson(id: 9, title: "Set Stop-Loss First", summary: "Budget decisions belong before the first spin.", body: "Choose a stop-loss before playing and write it down. During play, emotions make the same decision feel negotiable.", category: "Bankroll", symbol: "🛑"),
        AcademyLesson(id: 10, title: "Time Is Part of Risk", summary: "Long sessions increase exposure to the house edge.", body: "A session timer protects focus. If your plan says 30 or 45 minutes, stop when the timer ends even if the last spin was frustrating.", category: "Discipline", symbol: "⏳"),
        AcademyLesson(id: 11, title: "Log Your Bets", summary: "A written record beats memory.", body: "Track bet type, amount, and result. Patterns in your behavior are easier to see after the session than during it.", category: "Discipline", symbol: "📝"),
        AcademyLesson(id: 12, title: "The Wheel Has No Memory", summary: "Hot and cold numbers are cognitive traps.", body: "Past spins do not influence future spins on a fair wheel or RNG. A number being overdue is a feeling, not a probability signal.", category: "Psychology", symbol: "🔁"),
        AcademyLesson(id: 13, title: "Split Bankroll Into Sessions", summary: "One session should be a small slice of total bankroll.", body: "Treat each session as its own entertainment budget. A useful rule is 1-2% of total bankroll per session.", category: "Bankroll", symbol: "💰"),
        AcademyLesson(id: 14, title: "Avoid American Top Line", summary: "Top Line has an especially high edge.", body: "The American Top Line bet covers 0, 00, 1, 2, and 3. Its house edge is about 7.89%, worse than most roulette bets.", category: "Probability", symbol: "🇺🇸"),
        AcademyLesson(id: 15, title: "Practice Without Risk", summary: "Virtual money trains discipline, not greed.", body: "Use the simulator to practice bet sizing and stopping rules. The goal is to rehearse decisions before real emotions are involved.", category: "Practice", symbol: "🧪"),
        AcademyLesson(id: 16, title: "Do Not Mix Strategies", summary: "Choose one rule set and test it honestly.", body: "Switching systems after every loss makes results impossible to interpret. Pick one approach and test it for at least 50 spins.", category: "Strategies", symbol: "🧩"),
        AcademyLesson(id: 17, title: "RNG and Wheels Share the Same Math", summary: "Physical and digital roulette both follow probability.", body: "A fair physical wheel and a fair RNG differ in presentation, not in the core math. Do not treat animation as a prediction signal.", category: "Probability", symbol: "🎰"),
        AcademyLesson(id: 18, title: "Take Breaks", summary: "Fatigue turns plans into impulses.", body: "Pause every 30-45 minutes. Breaks make it easier to notice frustration and return to the written plan.", category: "Discipline", symbol: "🧘"),
        AcademyLesson(id: 19, title: "Take Profit Without Apology", summary: "Winning is luck in the moment.", body: "When you reach your take-profit, leave. A target is useful only if you honor it while the result feels good.", category: "Discipline", symbol: "🏁"),
        AcademyLesson(id: 20, title: "Gambling Is Entertainment", summary: "Never treat roulette as income.", body: "Play only with money you are prepared to lose. Limits protect the fun from becoming pressure.", category: "Psychology", symbol: "🤝")
    ]
}
