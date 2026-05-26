import SwiftUI

struct ContentView: View {
    @StateObject private var store = RouletteAppStore()

    var body: some View {
        Group {
            if store.data.hasCompletedOnboarding {
                MainTabView()
                    .environmentObject(store)
            } else {
                OnboardingView()
                    .environmentObject(store)
            }
        }
        .preferredColorScheme(.dark)
        .alert("Something needs attention", isPresented: Binding(get: { store.lastErrorMessage != nil }, set: { if !$0 { store.lastErrorMessage = nil } })) {
            Button("OK", role: .cancel) { store.lastErrorMessage = nil }
        } message: {
            Text(store.lastErrorMessage ?? "")
        }
        .alert("Session update", isPresented: Binding(get: { store.lastSuccessMessage != nil }, set: { if !$0 { store.lastSuccessMessage = nil } })) {
            Button("OK", role: .cancel) { store.lastSuccessMessage = nil }
        } message: {
            Text(store.lastSuccessMessage ?? "")
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Home", systemImage: "square.grid.2x2") }
            AcademyView()
                .tabItem { Label("Academy", systemImage: "book") }
            SimulatorView()
                .tabItem { Label("Spin", systemImage: "target") }
            PlannerView()
                .tabItem { Label("Planner", systemImage: "checklist") }
            ProfileView()
                .tabItem { Label("Profile", systemImage: "person") }
        }
        .tint(CasinoColor.gold)
    }
}

struct OnboardingView: View {
    @EnvironmentObject private var store: RouletteAppStore
    @State private var page = 0

    private let pages: [(String, String, String)] = [
        ("Prepare Before You Spin", "Train your discipline, test strategies, and build smarter roulette sessions.", "circle.circle"),
        ("Understand the Odds", "Master probabilities, bankroll discipline, and roulette strategies.", "chart.bar.xaxis"),
        ("Train Without Risk", "Use virtual balance simulations to practice before real sessions.", "dollarsign.circle"),
        ("Create Your Session Rules", "Set stop-loss, take-profit, and session timers before every game.", "checklist.checked"),
        ("Discipline Beats Luck", "Play consciously. Stay in control. Enter the lounge.", "shield")
    ]

    var body: some View {
        ZStack {
            AppBackground()
            VStack {
                HStack {
                    Spacer()
                    Button("Skip") { store.finishOnboarding() }
                        .foregroundStyle(.secondary)
                        .padding()
                        .accessibilityLabel("Skip onboarding")
                }
                TabView(selection: $page) {
                    ForEach(pages.indices, id: \.self) { index in
                        VStack(spacing: 28) {
                            Spacer(minLength: 24)
                            pageGraphic(index: index)
                            Text(pages[index].0)
                                .font(.system(.largeTitle, design: .serif).weight(.bold))
                                .foregroundStyle(CasinoColor.gold)
                                .multilineTextAlignment(.center)
                                .textCase(.uppercase)
                                .minimumScaleFactor(0.65)
                            Text(pages[index].1)
                                .font(.title3)
                                .foregroundStyle(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 32)
                            Spacer()
                        }
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                PrimaryGoldButton(title: page == pages.count - 1 ? "Enter the Lounge" : "Continue") {
                    if page == pages.count - 1 {
                        store.finishOnboarding()
                    } else {
                        withAnimation { page += 1 }
                    }
                }
                .padding(.horizontal, 54)
                .padding(.bottom, 34)
            }
        }
    }

    private func pageGraphic(index: Int) -> some View {
        ZStack {
            Circle()
                .fill(CasinoColor.panel)
                .frame(width: 210, height: 210)
                .shadow(color: CasinoColor.gold.opacity(0.20), radius: 24)
            Circle()
                .stroke(CasinoColor.gold.opacity(0.75), lineWidth: index == 4 ? 2 : 0)
                .frame(width: 126, height: 126)
            Image(systemName: pages[index].2)
                .font(.system(size: 52, weight: .semibold))
                .foregroundStyle(CasinoColor.gold)
            if index == 1 {
                VStack(spacing: 10) {
                    oddsBar("Red / Black", value: 0.486, color: .pink)
                    oddsBar("Dozen Bet", value: 0.324, color: CasinoColor.winGreen)
                }
                .offset(y: 132)
                .padding(.horizontal, 36)
            }
        }
        .frame(height: 260)
    }

    private func oddsBar(_ title: String, value: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.caption.monospaced())
                Spacer()
                Text("\(Int(value * 1000) / 10)%").font(.caption.monospaced()).foregroundStyle(color)
            }
            ProgressView(value: value)
                .tint(color)
        }
    }
}

struct DashboardView: View {
    @EnvironmentObject private var store: RouletteAppStore
    @State private var isEditingName = false
    @State private var draftName = ""

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        BrandHeader(showBell: false)
                            .padding(.horizontal, -20)
                        HStack(alignment: .top) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Welcome to the Lounge")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                HStack {
                                    Text(store.data.playerName)
                                        .font(.system(.largeTitle, design: .serif).weight(.bold))
                                    Button {
                                        draftName = store.data.playerName
                                        isEditingName = true
                                    } label: {
                                        Image(systemName: "pencil")
                                    }
                                    .accessibilityLabel("Edit player name")
                                }
                            }
                            Spacer()
                            Text(String(store.data.playerName.prefix(1)).uppercased())
                                .font(.title2.weight(.medium))
                                .frame(width: 56, height: 56)
                                .background(Circle().fill(CasinoColor.gold))
                                .foregroundStyle(.black)
                        }

                        CasinoCard {
                            HStack(spacing: 22) {
                                ProgressRing(value: store.readiness, size: 112)
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Session Readiness")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .textCase(.uppercase)
                                    Text("\(store.completedChecklistCount) of \(store.data.checklist.count) checklist items complete")
                                        .font(.headline)
                                    ProgressView(value: store.readiness)
                                        .tint(CasinoColor.gold)
                                }
                            }
                        }

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            MetricTile(title: "Sessions", value: "\(store.data.spinHistory.count)", symbol: "target")
                            MetricTile(title: "Win Rate", value: "\(store.winRate)%", symbol: "chart.line.uptrend.xyaxis")
                            MetricTile(title: "Virtual ROI", value: String(format: "%.1f%%", store.roiPercent), symbol: "chart.bar")
                        }

                        CasinoCard(tint: CasinoColor.rouletteRed.opacity(0.35)) {
                            HStack(alignment: .top, spacing: 12) {
                                Image(systemName: "exclamationmark.triangle")
                                    .foregroundStyle(.pink)
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Pre-Session Reminder")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .textCase(.uppercase)
                                    Text("\"Set your Stop-Loss before every session. A decision made under pressure is rarely the right one.\"")
                                        .font(.body)
                                        .foregroundStyle(.primary)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $isEditingName) {
            NavigationStack {
                Form {
                    TextField("Player name", text: $draftName)
                        .textInputAutocapitalization(.words)
                }
                .navigationTitle("Player Name")
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { isEditingName = false }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Save") {
                            store.updatePlayerName(draftName)
                            isEditingName = false
                        }
                    }
                }
                .keyboardDismissTools()
            }
            .presentationDetents([.medium])
        }
    }
}

struct AcademyView: View {
    @EnvironmentObject private var store: RouletteAppStore

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 14) {
                        BrandHeader()
                            .padding(.horizontal, -20)
                        Text("Roulette Academy")
                            .font(.system(.largeTitle, design: .serif).weight(.bold))
                            .padding(.top, 8)
                        Text("Master the fundamentals. Train the mind.")
                            .foregroundStyle(.secondary)

                        ForEach(RouletteAppStore.lessons) { lesson in
                            NavigationLink(value: lesson) {
                                LessonRow(lesson: lesson, isFavorite: store.data.favoriteLessonIDs.contains(lesson.id))
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationDestination(for: AcademyLesson.self) { lesson in
                LessonDetailView(lesson: lesson)
                    .environmentObject(store)
            }
            .navigationBarHidden(true)
        }
    }
}

struct LessonRow: View {
    var lesson: AcademyLesson
    var isFavorite: Bool

    var body: some View {
        CasinoCard {
            HStack(spacing: 14) {
                Text(lesson.symbol)
                    .font(.title2)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(CasinoColor.panelAlt))
                VStack(alignment: .leading, spacing: 7) {
                    Text(lesson.title)
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text(lesson.summary)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                    Text(lesson.category)
                        .font(.caption2)
                        .foregroundStyle(CasinoColor.gold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(CasinoColor.gold.opacity(0.12)))
                }
                Spacer()
                Image(systemName: isFavorite ? "star.fill" : "star")
                    .foregroundStyle(isFavorite ? CasinoColor.gold : .secondary)
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct LessonDetailView: View {
    @EnvironmentObject private var store: RouletteAppStore
    @Environment(\.dismiss) private var dismiss
    var lesson: AcademyLesson

    var body: some View {
        ZStack {
            AppBackground()
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    BrandHeader()
                        .padding(.horizontal, -20)
                    Button {
                        dismiss()
                    } label: {
                        Label("Back to Academy", systemImage: "chevron.left")
                    }
                    .foregroundStyle(.secondary)
                    .accessibilityLabel("Back to Academy")

                    VStack(spacing: 12) {
                        Text(lesson.symbol)
                            .font(.system(size: 42))
                        Text(lesson.category)
                            .font(.caption)
                            .foregroundStyle(CasinoColor.gold)
                            .textCase(.uppercase)
                        Text(lesson.title)
                            .font(.system(.largeTitle, design: .serif).weight(.bold))
                            .multilineTextAlignment(.center)
                            .textCase(.uppercase)
                    }
                    .frame(maxWidth: .infinity)

                    CasinoCard {
                        Text(lesson.body)
                            .font(.body)
                            .lineSpacing(5)
                    }

                    CasinoCard(tint: CasinoColor.gold.opacity(0.35)) {
                        Text("House Edge: EU 2.70% | US 5.26%")
                            .font(.system(.subheadline, design: .monospaced))
                            .foregroundStyle(CasinoColor.gold)
                    }

                    Button {
                        store.toggleFavorite(lesson.id)
                    } label: {
                        Label(store.data.favoriteLessonIDs.contains(lesson.id) ? "Saved to Favorites" : "Save to Favorites", systemImage: store.data.favoriteLessonIDs.contains(lesson.id) ? "star.fill" : "star")
                            .font(.headline)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .foregroundStyle(CasinoColor.gold)
                            .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.gold.opacity(0.12)))
                            .overlay(RoundedRectangle(cornerRadius: 16).stroke(CasinoColor.gold))
                    }
                    .accessibilityLabel("Toggle favorite")
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 28)
                .frame(maxWidth: 760)
                .frame(maxWidth: .infinity)
            }
        }
        .navigationBarBackButtonHidden(true)
        .navigationBarHidden(true)
    }
}

struct SimulatorView: View {
    @EnvironmentObject private var store: RouletteAppStore

    private var lastNumber: Int? {
        store.data.spinHistory.first?.number
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(spacing: 16) {
                        BrandHeader()
                            .padding(.horizontal, -20)

                        Picker("Wheel type", selection: Binding(get: { store.activeWheel }, set: { store.setWheel($0) })) {
                            ForEach(WheelKind.allCases) { kind in
                                Text(kind.title).tag(kind)
                            }
                        }
                        .pickerStyle(.segmented)
                        .accessibilityLabel("Select roulette type")

                        HStack {
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Virtual Balance")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                Text("$\(store.data.virtualBalance)")
                                    .font(.system(.title2, design: .monospaced).weight(.bold))
                                    .foregroundStyle(CasinoColor.gold)
                            }
                            Spacer()
                            VStack(alignment: .leading, spacing: 5) {
                                Text("Current Bet")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                Text("$\(store.currentBetTotal)")
                                    .font(.system(.title2, design: .monospaced).weight(.bold))
                            }
                            Button {
                                store.clearBets()
                            } label: {
                                Image(systemName: "arrow.counterclockwise")
                                    .frame(width: 44, height: 44)
                                    .background(Circle().fill(CasinoColor.panelAlt))
                            }
                            .accessibilityLabel("Clear current bets")
                        }
                        .padding(16)
                        .background(RoundedRectangle(cornerRadius: 18).fill(CasinoColor.panel))

                        RouletteWheelView(kind: store.activeWheel, rotation: store.wheelRotation, lastNumber: lastNumber)
                            .frame(maxWidth: 360)
                            .padding(.vertical, 6)

                        ChipSelector(selection: $store.selectedChip)

                        Button {
                            Task { await store.spin() }
                        } label: {
                            if store.isSpinning {
                                ProgressView()
                                    .tint(.black)
                                    .frame(width: 92, height: 92)
                            } else {
                                Text("Spin")
                                    .font(.system(.headline, design: .serif).weight(.bold))
                                    .textCase(.uppercase)
                                    .foregroundStyle(.black)
                                    .frame(width: 92, height: 92)
                            }
                        }
                        .background(Circle().fill(CasinoColor.softGold))
                        .shadow(color: CasinoColor.gold.opacity(store.currentBetTotal > 0 ? 0.55 : 0.08), radius: 24)
                        .disabled(store.isSpinning || store.currentBetTotal == 0)
                        .opacity(store.currentBetTotal == 0 ? 0.45 : 1)
                        .accessibilityLabel("Spin roulette wheel")

                        RouletteTableView(bets: store.currentBets) { number in
                            store.placeStraightBet(number)
                        } placeOutside: { type in
                            store.placeBet(type: type)
                        }

                        LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 4), spacing: 10) {
                            MetricTile(title: "Spins", value: "\(store.data.spinHistory.count)", symbol: "target")
                            MetricTile(title: "Won", value: "\(store.data.spinHistory.filter { $0.profit > 0 }.count)", symbol: "checkmark")
                            MetricTile(title: "Lost", value: "\(store.data.spinHistory.filter { $0.profit < 0 }.count)", symbol: "xmark")
                            MetricTile(title: "P&L", value: profitLabel, symbol: "dollarsign", color: profitColor)
                        }

                        if !store.data.spinHistory.isEmpty {
                            CasinoCard {
                                VStack(alignment: .leading, spacing: 10) {
                                    Text("Last Numbers")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .textCase(.uppercase)
                                    ScrollView(.horizontal, showsIndicators: false) {
                                        HStack {
                                            ForEach(store.data.spinHistory.prefix(10)) { record in
                                                Text(record.number == -1 ? "00" : "\(record.number)")
                                                    .font(.system(.caption, design: .monospaced).weight(.bold))
                                                    .foregroundStyle(.white)
                                                    .frame(width: 34, height: 34)
                                                    .background(Circle().fill(RouletteMath.color(for: record.number)))
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 24)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarHidden(true)
        }
    }

    private var totalProfit: Int {
        store.data.spinHistory.reduce(0) { $0 + $1.profit }
    }

    private var profitLabel: String {
        totalProfit >= 0 ? "+$\(totalProfit)" : "$\(totalProfit)"
    }

    private var profitColor: Color {
        totalProfit >= 0 ? CasinoColor.winGreen : .pink
    }
}

struct PlannerView: View {
    @EnvironmentObject private var store: RouletteAppStore
    @State private var confirmingItem: ChecklistItem?
    @State private var confirmationNote = ""
    @State private var isAddingItem = false
    @State private var newItemTitle = ""
    @State private var showResetConfirmation = false
    @State private var pendingDeleteItem: ChecklistItem?

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        BrandHeader(showBell: false)
                            .padding(.horizontal, -20)
                        Text("Pre-Game Planner")
                            .font(.system(.largeTitle, design: .serif).weight(.bold))
                        Text("Complete before every session")
                            .foregroundStyle(.secondary)

                        VStack(spacing: 12) {
                            ProgressRing(value: plannerProgress, size: 116)
                            Text("\(store.completedChecklistCount) / \(store.data.checklist.count) completed")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)

                        ForEach(store.data.checklist) { item in
                            ChecklistRow(item: item) {
                                if item.isComplete {
                                    store.uncheckChecklistItem(id: item.id)
                                } else {
                                    confirmationNote = ""
                                    confirmingItem = item
                                }
                            } delete: {
                                pendingDeleteItem = item
                            }
                        }

                        Button {
                            isAddingItem = true
                        } label: {
                            Label("Add Custom Item", systemImage: "plus")
                                .font(.headline)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .foregroundStyle(CasinoColor.gold)
                                .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.gold.opacity(0.05)))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(CasinoColor.gold.opacity(0.65)))
                        }
                        .accessibilityLabel("Add custom checklist item")

                        Button(role: .destructive) {
                            showResetConfirmation = true
                        } label: {
                            Label("Reset Checklist", systemImage: "arrow.counterclockwise")
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 15)
                                .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.panel))
                                .overlay(RoundedRectangle(cornerRadius: 16).stroke(.white.opacity(0.08)))
                        }
                        .disabled(store.completedChecklistCount == 0)
                        .opacity(store.completedChecklistCount == 0 ? 0.45 : 1)
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarHidden(true)
        }
        .sheet(item: $confirmingItem) { item in
            ConfirmItemSheet(item: item, note: $confirmationNote) {
                store.confirmChecklistItem(id: item.id, note: confirmationNote)
                confirmingItem = nil
            }
        }
        .sheet(isPresented: $isAddingItem) {
            AddChecklistItemSheet(title: $newItemTitle) {
                store.addChecklistItem(title: newItemTitle)
                newItemTitle = ""
                isAddingItem = false
            }
        }
        .confirmationDialog("Reset checklist?", isPresented: $showResetConfirmation, titleVisibility: .visible) {
            Button("Reset Checklist", role: .destructive) { store.resetChecklist() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("All confirmations and notes will be cleared.")
        }
        .confirmationDialog("Delete custom item?", isPresented: Binding(get: { pendingDeleteItem != nil }, set: { if !$0 { pendingDeleteItem = nil } }), titleVisibility: .visible) {
            Button("Delete Item", role: .destructive) {
                if let item = pendingDeleteItem {
                    store.deleteChecklistItem(id: item.id)
                    pendingDeleteItem = nil
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This custom item will be removed from this checklist.")
        }
    }

    private var plannerProgress: Double {
        guard !store.data.checklist.isEmpty else { return 0 }
        return Double(store.completedChecklistCount) / Double(store.data.checklist.count)
    }
}

struct ChecklistRow: View {
    var item: ChecklistItem
    var action: () -> Void
    var delete: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            Button(action: action) {
                rowContent
            }
            .buttonStyle(.plain)
            .accessibilityLabel(item.isComplete ? "Uncheck \(item.title)" : "Confirm \(item.title)")

            if item.isCustom {
                Button(role: .destructive, action: delete) {
                    Image(systemName: "trash")
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(CasinoColor.panel))
                }
                .accessibilityLabel("Delete \(item.title)")
            }
        }
    }

    private var rowContent: some View {
        HStack(spacing: 12) {
            Image(systemName: item.isComplete ? "checkmark.circle.fill" : "circle")
                .font(.title2)
                .foregroundStyle(item.isComplete ? CasinoColor.winGreen : .secondary)
            VStack(alignment: .leading, spacing: 5) {
                Text(item.title)
                    .font(.body)
                    .foregroundStyle(item.isComplete ? CasinoColor.winGreen : .primary)
                    .multilineTextAlignment(.leading)
                if item.isComplete && !item.note.isEmpty {
                    Text("\"\(item.note)\"")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
            Spacer()
            if !item.isComplete {
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 16).fill(item.isComplete ? CasinoColor.winGreen.opacity(0.12) : CasinoColor.panel))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(item.isComplete ? CasinoColor.winGreen.opacity(0.45) : .white.opacity(0.08)))
    }
}

struct ConfirmItemSheet: View {
    var item: ChecklistItem
    @Binding var note: String
    var confirm: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Confirm: \(item.title)")
                    .font(.system(.title3, design: .serif).weight(.bold))
                    .textCase(.uppercase)
                Text("Add a note to make this commitment specific.")
                    .foregroundStyle(.secondary)
                TextField("e.g. Stop-loss set at $150", text: $note, axis: .vertical)
                    .lineLimit(1...4)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 14).fill(CasinoColor.panelAlt))
                PrimaryGoldButton(title: "Confirm") { confirm() }
                Button("Cancel") { dismiss() }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(CasinoColor.panelAlt))
                Spacer()
            }
            .padding(24)
            .background(AppBackground())
            .keyboardDismissTools()
        }
        .presentationDetents([.medium])
    }
}

struct AddChecklistItemSheet: View {
    @Binding var title: String
    var add: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("Add Custom Item")
                    .font(.system(.title3, design: .serif).weight(.bold))
                    .textCase(.uppercase)
                TextField("Enter your checklist item", text: $title, axis: .vertical)
                    .lineLimit(1...3)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 14).fill(CasinoColor.panelAlt))
                PrimaryGoldButton(title: "Add Item", isDisabled: title.trimmingCharacters(in: .whitespacesAndNewlines).count < 3) { add() }
                Button("Cancel") { dismiss() }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(Capsule().fill(CasinoColor.panelAlt))
                Spacer()
            }
            .padding(24)
            .background(AppBackground())
            .keyboardDismissTools()
        }
        .presentationDetents([.medium])
    }
}

struct ProfileView: View {
    @EnvironmentObject private var store: RouletteAppStore
    @State private var showResetConfirmation = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppBackground()
                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        BrandHeader(showBell: false)
                            .padding(.horizontal, -20)

                        VStack(spacing: 8) {
                            Text(String(store.data.playerName.prefix(1)).uppercased())
                                .font(.system(.largeTitle, design: .serif))
                                .foregroundStyle(.white)
                                .frame(width: 88, height: 88)
                                .background(Circle().fill(CasinoColor.gold))
                                .shadow(color: CasinoColor.gold.opacity(0.4), radius: 18)
                            Text(store.data.playerName)
                                .font(.system(.title, design: .serif).weight(.bold))
                            Text("Intermediate Player")
                                .font(.caption)
                                .foregroundStyle(CasinoColor.gold)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(CasinoColor.gold.opacity(0.12)))
                        }
                        .frame(maxWidth: .infinity)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            MetricTile(title: "Win Rate", value: "\(store.winRate)%", symbol: "percent")
                            MetricTile(title: "Virtual ROI", value: String(format: "%.1f%%", store.roiPercent), symbol: "chart.line.downtrend.xyaxis", color: store.roiPercent >= 0 ? CasinoColor.winGreen : .pink)
                            MetricTile(title: "Average Bet", value: "$\(store.averageBet)", symbol: "dollarsign")
                            MetricTile(title: "Sessions", value: "\(store.data.spinHistory.count)", symbol: "target", color: CasinoColor.winGreen)
                        }

                        CasinoCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Bankroll Progress")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                LineChart(entries: bankrollEntries)
                            }
                        }

                        CasinoCard {
                            VStack(alignment: .leading, spacing: 14) {
                                Text("Bet Distribution")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                    .textCase(.uppercase)
                                HStack(spacing: 20) {
                                    PieChart(segments: pieSegments)
                                    VStack(alignment: .leading, spacing: 9) {
                                        ForEach(distributionRows) { row in
                                            legend(row.title, color: row.color, value: row.percentText)
                                        }
                                    }
                                }
                            }
                        }

                        Text("Achievements")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            AchievementTile(symbol: "function", title: "Mathematician", subtitle: "Complete 500 simulator spins", isUnlocked: store.data.spinHistory.count >= 500)
                            AchievementTile(symbol: "clipboard", title: "Plan Completed", subtitle: "Finish a full pre-game checklist", isUnlocked: store.data.completedPlans > 0)
                            AchievementTile(symbol: "shield", title: "Discipline Master", subtitle: "10 sessions within stop-loss", isUnlocked: store.data.spinHistory.count >= 10 && store.roiPercent > -10)
                            AchievementTile(symbol: "trophy", title: "Sharp Player", subtitle: "Maintain positive ROI for 5 sessions", isUnlocked: store.data.spinHistory.prefix(5).reduce(0) { $0 + $1.profit } > 0 && store.data.spinHistory.count >= 5)
                        }

                        Text("Settings")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .textCase(.uppercase)
                        settings
                    }
                    .padding(.horizontal, 20)
                    .padding(.bottom, 28)
                    .frame(maxWidth: 760)
                    .frame(maxWidth: .infinity)
                }
            }
            .navigationBarHidden(true)
        }
        .confirmationDialog("Reset all progress?", isPresented: $showResetConfirmation, titleVisibility: .visible) {
            Button("Reset Progress", role: .destructive) { store.resetAllProgress() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This clears checklist notes, favorites, simulator history, and profile stats.")
        }
    }

    private var settings: some View {
        VStack(spacing: 10) {
            Picker("Default wheel", selection: Binding(get: { store.data.defaultWheel }, set: { store.setWheel($0) })) {
                ForEach(WheelKind.allCases) { kind in
                    Text(kind.title).tag(kind)
                }
            }
            .pickerStyle(.menu)
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.panel))

            Picker("Wheel speed", selection: Binding(get: { store.data.wheelSpeed }, set: { store.setWheelSpeed($0) })) {
                ForEach(WheelSpeed.allCases) { speed in
                    Text(speed.title).tag(speed)
                }
            }
            .pickerStyle(.segmented)
            .padding()
            .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.panel))

            Toggle("Notifications", isOn: Binding(get: { store.data.notificationsEnabled }, set: { store.setNotifications($0) }))
                .padding()
                .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.panel))

            Button(role: .destructive) {
                showResetConfirmation = true
            } label: {
                Label("Reset Progress", systemImage: "trash")
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.panel))
            }
        }
    }

    private var bankrollEntries: [BankrollChartEntry] {
        var balance = 1000
        let records = Array(store.data.spinHistory.reversed().suffix(12))
        let firstVisibleSpin = max(store.data.spinHistory.count - records.count + 1, 1)
        guard !records.isEmpty else {
            return [
                BankrollChartEntry(id: 0, label: "S0", value: balance, result: "No spins", profit: 0)
            ]
        }
        return records.enumerated().map { index, record in
            balance += record.profit
            let spinNumber = firstVisibleSpin + index
            let number = record.number == -1 ? "00" : "\(record.number)"
            return BankrollChartEntry(
                id: spinNumber,
                label: "S\(spinNumber)",
                value: balance,
                result: "n: \(number)",
                profit: record.profit
            )
        }
    }

    private var distributionRows: [BetDistributionRow] {
        let totals = store.data.spinHistory
            .compactMap(\.bets)
            .flatMap { $0 }
            .reduce(into: [BetDistributionCategory: Int]()) { result, bet in
                result[BetDistributionCategory(type: bet.type), default: 0] += bet.amount
            }
        let totalAmount = totals.values.reduce(0, +)
        return BetDistributionCategory.allCases.map { category in
            let amount = totals[category, default: 0]
            let ratio = totalAmount > 0 ? Double(amount) / Double(totalAmount) : 0
            return BetDistributionRow(
                category: category,
                amount: amount,
                ratio: ratio
            )
        }
    }

    private var pieSegments: [(Color, Double)] {
        let rows = distributionRows.filter { $0.amount > 0 }
        guard !rows.isEmpty else {
            return [(.secondary.opacity(0.45), 1)]
        }
        return rows.map { ($0.color, $0.ratio) }
    }

    private func legend(_ title: String, color: Color, value: String) -> some View {
        HStack {
            Circle().fill(color).frame(width: 10, height: 10)
            Text(title).foregroundStyle(.secondary)
            Spacer()
            Text(value).foregroundStyle(color).font(.system(.callout, design: .monospaced).weight(.semibold))
        }
    }
}

private enum BetDistributionCategory: CaseIterable {
    case outside
    case inside
    case dozens
    case columns

    init(type: BetType) {
        switch type {
        case .straight:
            self = .inside
        case .firstDozen, .secondDozen, .thirdDozen:
            self = .dozens
        case .red, .black, .even, .odd, .low, .high:
            self = .outside
        }
    }

    var title: String {
        switch self {
        case .outside: "Outside"
        case .inside: "Inside"
        case .dozens: "Dozens"
        case .columns: "Columns"
        }
    }

    var color: Color {
        switch self {
        case .outside: CasinoColor.gold
        case .inside: CasinoColor.rouletteRed
        case .dozens: CasinoColor.winGreen
        case .columns: CasinoColor.purpleChip
        }
    }
}

private struct BetDistributionRow: Identifiable {
    var category: BetDistributionCategory
    var amount: Int
    var ratio: Double

    var id: BetDistributionCategory { category }
    var title: String { category.title }
    var color: Color { amount > 0 ? category.color : .secondary.opacity(0.45) }
    var percentText: String { "\(Int((ratio * 100).rounded()))%" }
}

struct AchievementTile: View {
    var symbol: String
    var title: String
    var subtitle: String
    var isUnlocked: Bool

    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(isUnlocked ? CasinoColor.gold : .secondary)
            Text(title)
                .font(.system(.caption, design: .serif).weight(.bold))
                .textCase(.uppercase)
                .foregroundStyle(isUnlocked ? CasinoColor.gold : .secondary)
                .multilineTextAlignment(.center)
            Text(subtitle)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, minHeight: 116)
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 16).fill(CasinoColor.panel.opacity(isUnlocked ? 1 : 0.55)))
        .overlay(RoundedRectangle(cornerRadius: 16).stroke(isUnlocked ? CasinoColor.gold.opacity(0.45) : .white.opacity(0.08)))
        .accessibilityElement(children: .combine)
    }
}
