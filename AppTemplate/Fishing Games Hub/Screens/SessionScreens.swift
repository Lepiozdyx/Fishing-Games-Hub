import SwiftUI

struct SessionSetupView: View {
    let game: FishingGame
    @EnvironmentObject private var store: AppStore
    @Environment(\.dismiss) private var dismiss

    @State private var startBalance = "100"
    @State private var takeProfit = "150"
    @State private var stopLoss = "50"
    @State private var duration = 30.0
    @State private var baseBet = "0.50"
    @State private var validationMessage: String?
    @State private var liveSettings: SessionSettings?
    @FocusState private var focusedField: Field?

    private enum Field {
        case startBalance, takeProfit, stopLoss, baseBet
    }

    var body: some View {
        ZStack {
            ScreenBackground(assetName: game.backgroundAsset)

            ScrollView {
                VStack(spacing: 22) {
                    AppCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Session Settings")
                                .font(.title3)
                            currencyField("Start Balance ($)", text: $startBalance, field: .startBalance)
                            currencyField("Take Profit Balance ($)", text: $takeProfit, field: .takeProfit)
                            currencyField("Stop Loss ($)", text: $stopLoss, field: .stopLoss)

                            Text("Session Timer: \(Int(duration)) minutes")
                                .font(.headline)
                            Slider(value: $duration, in: 10...45, step: 5)
                                .tint(game.accent)
                                .accessibilityLabel("Session duration")

                            currencyField("Base Bet ($)", text: $baseBet, field: .baseBet)

                            if let validationMessage {
                                Label(validationMessage, systemImage: "exclamationmark.triangle")
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }
                        }
                    }

                    AppCard {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.cyan)
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Game Tips")
                                    .font(.headline)
                                Text(game.tip)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }

                    SafeAssetImage(name: game.cardAsset, mode: .cover, cornerRadius: 24)
                        .frame(height: 190)

                    Button {
                        startSession()
                    } label: {
                        Label("START TRACKING SESSION", systemImage: "play")
                    }
                    .buttonStyle(PrimaryButtonStyle(colors: [game.accent, game.secondaryAccent]))
                }
                .padding()
                .padding(.bottom, 24)
            }
        }
        .navigationTitle(game.name.uppercased())
        .navigationBarTitleDisplayMode(.inline)
        .toolbarColorScheme(.dark, for: .navigationBar)
        .toolbarBackground(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    focusedField = nil
                }
            }
        }
        .fullScreenCover(item: $liveSettings) { settings in
            NavigationStack {
                LiveSessionView(game: game, settings: settings) {
                    liveSettings = nil
                    dismiss()
                }
            }
            .environmentObject(store)
        }
    }

    private func currencyField(_ title: String, text: Binding<String>, field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("0.00", text: text)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: field)
                .textFieldStyle(.roundedBorder)
                .accessibilityLabel(title)
        }
    }

    private func startSession() {
        guard let starting = Double(startBalance), starting > 0 else {
            validationMessage = "Start balance must be greater than zero."
            return
        }
        guard let target = Double(takeProfit), target > starting else {
            validationMessage = "Take profit must be higher than the start balance."
            return
        }
        guard let loss = Double(stopLoss), loss > 0, loss <= starting else {
            validationMessage = "Stop loss must be between zero and the start balance."
            return
        }
        guard let bet = Double(baseBet), bet > 0, bet <= starting else {
            validationMessage = "Base bet must be greater than zero and within your balance."
            return
        }

        validationMessage = nil
        liveSettings = SessionSettings(
            startingBalance: starting,
            takeProfitBalance: target,
            stopLossAmount: loss,
            durationMinutes: Int(duration),
            baseBet: bet
        )
    }
}

struct LiveSessionView: View {
    @EnvironmentObject private var store: AppStore
    @StateObject private var viewModel: LiveSessionViewModel
    @State private var showCashOutConfirmation = false
    @State private var note = ""
    @State private var showCompletion = false
    let onCompleted: () -> Void

    init(game: FishingGame, settings: SessionSettings, onCompleted: @escaping () -> Void) {
        _viewModel = StateObject(wrappedValue: LiveSessionViewModel(game: game, settings: settings))
        self.onCompleted = onCompleted
    }

    var body: some View {
        ZStack {
            ScreenBackground(assetName: viewModel.game.backgroundAsset)

            ScrollView {
                VStack(spacing: 18) {
                    TimelineView(.periodic(from: .now, by: 1)) { context in
                        let elapsed = context.date.timeIntervalSince(viewModel.startedAt)
                        sessionHeader(elapsed: elapsed)
                            .onChange(of: Int(elapsed)) {
                                viewModel.evaluateWarnings(elapsed: elapsed, store: store)
                            }
                    }

                    AppCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Live Statistics")
                                .font(.title3)
                            HStack {
                                liveStat("Profit/Loss", value: viewModel.profit.signedCurrencyText, tint: viewModel.profit >= 0 ? .green : .red)
                                Spacer()
                                liveStat("Bonuses", value: "\(viewModel.bonusCount)", tint: .primary)
                            }
                            HStack {
                                liveStat("Target", value: viewModel.settings.takeProfitBalance.currencyText, tint: .green)
                                Spacer()
                                liveStat("Stop Loss", value: viewModel.settings.stopLossAmount.currencyText, tint: .red)
                            }
                        }
                    }

                    AppCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Event Tracking")
                                .font(.title3)

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                                ForEach(viewModel.game.eventOptions) { event in
                                    Button {
                                        if event == .normalSpin {
                                            viewModel.recordNormalSpin(store: store)
                                        } else {
                                            viewModel.prepare(event)
                                        }
                                    } label: {
                                        Text(event.title.uppercased())
                                            .font(.subheadline)
                                            .multilineTextAlignment(.center)
                                            .frame(maxWidth: .infinity, minHeight: 56)
                                    }
                                    .buttonStyle(.bordered)
                                    .tint(viewModel.game.accent)
                                    .disabled(event == .normalSpin && viewModel.currentBalance < viewModel.settings.baseBet)
                                }
                            }

                            if viewModel.currentBalance < viewModel.settings.baseBet {
                                Text("Your balance is below the base bet. Record a bonus or cash out.")
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }
                        }
                    }

                    Button(role: .destructive) {
                        showCashOutConfirmation = true
                    } label: {
                        Label("EMERGENCY CASH OUT", systemImage: "stop.circle")
                    }
                    .buttonStyle(PrimaryButtonStyle(colors: [.red, .red.opacity(0.82)]))
                }
                .padding()
                .padding(.bottom, 24)
            }
        }
        .navigationBarBackButtonHidden()
        .toolbar(.hidden, for: .navigationBar)
        .sheet(item: $viewModel.selectedEvent, onDismiss: {
            viewModel.evaluateWarnings(
                elapsed: Date.now.timeIntervalSince(viewModel.startedAt),
                store: store
            )
        }) { event in
            BonusEntrySheet(viewModel: viewModel, event: event)
                .presentationDetents([.medium])
        }
        .alert(item: $viewModel.activeWarning) { warning in
            Alert(
                title: Text(warning.title),
                message: Text(warning.message),
                dismissButton: .default(Text("Keep Tracking"))
            )
        }
        .confirmationDialog("Finish this session?", isPresented: $showCashOutConfirmation, titleVisibility: .visible) {
            Button("Cash Out and Save") {
                showCompletion = true
            }
            Button("Keep Tracking", role: .cancel) {
                showCashOutConfirmation = false
            }
        } message: {
            Text("The current balance and recorded events will be saved to your archive.")
        }
        .sheet(isPresented: $showCompletion) {
            CashOutSheet(
                viewModel: viewModel,
                note: $note
            ) {
                store.addSession(viewModel.makeSession(note: note))
                showCompletion = false
                onCompleted()
            }
            .interactiveDismissDisabled()
        }
    }

    private func sessionHeader(elapsed: TimeInterval) -> some View {
        HStack(spacing: 12) {
            MetricTile(icon: "clock", value: elapsed.timerText, label: "Time")
            MetricTile(icon: "dollarsign", value: viewModel.currentBalance.currencyText, label: "Balance")
            MetricTile(icon: "chart.line.uptrend.xyaxis", value: viewModel.roi.percentText, label: "ROI", tint: viewModel.roi >= 0 ? .green : .red)
        }
    }

    private func liveStat(_ title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.title3.monospaced())
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

}

private struct BonusEntrySheet: View {
    @EnvironmentObject private var store: AppStore
    @ObservedObject var viewModel: LiveSessionViewModel
    let event: SessionEventKind
    @FocusState private var focusedField: Field?

    private enum Field {
        case bonusWin
        case freeSpins
        case multiplier
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Event") {
                    LabeledContent("Event Type", value: event.title)
                }
                Section("Result") {
                    labeledField("Bonus Win ($)") {
                        TextField("0.00", text: $viewModel.bonusWinText)
                            .keyboardType(.decimalPad)
                            .focused($focusedField, equals: .bonusWin)
                    }

                    if viewModel.game != .iceFishing {
                        labeledField("Free Spins Won (Optional)") {
                            TextField("0", text: $viewModel.freeSpinsText)
                                .keyboardType(.numberPad)
                                .focused($focusedField, equals: .freeSpins)
                        }
                    }

                    if viewModel.game == .iceFishing || event == .multiplierUpgrade {
                        labeledField("Multiplier (Optional)") {
                            TextField("1.0", text: $viewModel.multiplierText)
                                .keyboardType(.decimalPad)
                                .focused($focusedField, equals: .multiplier)
                        }
                    }

                    if let validationMessage = viewModel.validationMessage {
                        Text(validationMessage)
                            .foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Record Bonus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        viewModel.selectedEvent = nil
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add Win") {
                        _ = viewModel.recordSelectedEvent(store: store)
                    }
                }
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
        }
    }

    private func labeledField<Content: View>(
        _ title: String,
        @ViewBuilder content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            content()
        }
    }
}

private struct CashOutSheet: View {
    @ObservedObject var viewModel: LiveSessionViewModel
    @Binding var note: String
    let onSave: () -> Void
    @FocusState private var noteFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                Section("Session Result") {
                    LabeledContent("Ending Balance", value: viewModel.currentBalance.currencyText)
                    LabeledContent("Profit / Loss", value: viewModel.profit.signedCurrencyText)
                    LabeledContent("ROI", value: viewModel.roi.percentText)
                }
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Session Note (Optional)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        TextField("What stood out in this session?", text: $note, axis: .vertical)
                            .lineLimit(3...6)
                            .focused($noteFocused)
                    }
                }
                Section {
                    Button("Save Session", action: onSave)
                        .frame(maxWidth: .infinity)
                }
            }
            .navigationTitle("Cash Out")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        noteFocused = false
                    }
                }
            }
        }
    }
}

extension SessionSettings: Identifiable {
    var id: String {
        "\(startingBalance)-\(takeProfitBalance)-\(stopLossAmount)-\(durationMinutes)-\(baseBet)"
    }
}
