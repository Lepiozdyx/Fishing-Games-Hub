import Combine
import Foundation

@MainActor
final class LiveSessionViewModel: ObservableObject {
    let game: FishingGame
    let settings: SessionSettings
    let startedAt: Date

    @Published private(set) var currentBalance: Double
    @Published private(set) var events: [RecordedSessionEvent] = []
    @Published var selectedEvent: SessionEventKind?
    @Published var bonusWinText = ""
    @Published var freeSpinsText = ""
    @Published var multiplierText = ""
    @Published var validationMessage: String?
    @Published var activeWarning: SessionLimitWarning?

    private var shownWarnings: Set<SessionLimitWarning> = []

    init(game: FishingGame, settings: SessionSettings, startedAt: Date = .now) {
        self.game = game
        self.settings = settings
        self.startedAt = startedAt
        self.currentBalance = settings.startingBalance
    }

    var profit: Double { currentBalance - settings.startingBalance }

    var roi: Double {
        guard settings.startingBalance > 0 else { return 0 }
        return profit / settings.startingBalance * 100
    }

    var bonusCount: Int {
        events.filter(\.kind.isBonus).count
    }

    func recordNormalSpin(store: AppStore) {
        currentBalance = max(0, currentBalance - settings.baseBet)
        events.append(RecordedSessionEvent(kind: .normalSpin, amount: -settings.baseBet))
        evaluateWarnings(elapsed: Date.now.timeIntervalSince(startedAt), store: store)
    }

    func prepare(_ kind: SessionEventKind) {
        if kind == .normalSpin {
            return
        }
        selectedEvent = kind
        validationMessage = nil
        bonusWinText = ""
        freeSpinsText = ""
        multiplierText = ""
    }

    func recordSelectedEvent(store: AppStore) -> Bool {
        guard let selectedEvent else { return false }
        guard let bonusWin = Double(bonusWinText), bonusWin >= 0 else {
            validationMessage = "Enter a valid bonus win amount."
            return false
        }

        let freeSpins = freeSpinsText.isEmpty ? nil : Int(freeSpinsText)
        let multiplier = multiplierText.isEmpty ? nil : Double(multiplierText)

        if !freeSpinsText.isEmpty, freeSpins == nil {
            validationMessage = "Free spins must be a whole number."
            return false
        }
        if !multiplierText.isEmpty, multiplier == nil {
            validationMessage = "Enter a valid multiplier."
            return false
        }

        currentBalance += bonusWin
        events.append(
            RecordedSessionEvent(
                kind: selectedEvent,
                amount: bonusWin,
                freeSpins: freeSpins,
                multiplier: multiplier
            )
        )
        self.selectedEvent = nil
        return true
    }

    func evaluateWarnings(elapsed: TimeInterval, store: AppStore) {
        var warning: SessionLimitWarning?
        if currentBalance >= settings.takeProfitBalance {
            warning = .takeProfit
        } else if settings.startingBalance - currentBalance >= settings.stopLossAmount {
            warning = .stopLoss
        } else if elapsed >= Double(settings.durationMinutes * 60) {
            warning = .timer
        } else {
            warning = store.responsibleWarning(including: max(0, -profit))
        }

        if let warning, !shownWarnings.contains(warning) {
            shownWarnings.insert(warning)
            activeWarning = warning
        }
    }

    func makeSession(note: String = "") -> FishingSession {
        FishingSession(
            id: UUID(),
            game: game,
            startedAt: startedAt,
            endedAt: .now,
            settings: settings,
            endingBalance: currentBalance,
            events: events,
            note: note
        )
    }
}
