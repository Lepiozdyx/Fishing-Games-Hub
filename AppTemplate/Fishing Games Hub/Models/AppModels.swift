import Foundation
import SwiftUI

enum FishingGame: String, Codable, CaseIterable, Identifiable {
    case fishinFrenzy
    case iceFishing
    case bigBassBonanza

    var id: String { rawValue }

    var name: String {
        switch self {
        case .fishinFrenzy: "Fishin' Frenzy"
        case .iceFishing: "IceFishing"
        case .bigBassBonanza: "Big Bass Bonanza"
        }
    }

    var shortName: String {
        switch self {
        case .fishinFrenzy: "Fishin'"
        case .iceFishing: "Ice"
        case .bigBassBonanza: "Big Bass"
        }
    }

    var cardAsset: String {
        switch self {
        case .fishinFrenzy: "fishin_frenzy_card"
        case .iceFishing: "ice_fishing_card"
        case .bigBassBonanza: "big_bass_bonanza_card"
        }
    }

    var backgroundAsset: String {
        switch self {
        case .fishinFrenzy: "fishin_frenzy_background"
        case .iceFishing: "ice_fishing_background"
        case .bigBassBonanza: "big_bass_bonanza_background"
        }
    }

    var accent: Color {
        switch self {
        case .fishinFrenzy: Color(red: 0.31, green: 0.75, blue: 0.93)
        case .iceFishing: Color(red: 0.16, green: 0.29, blue: 0.40)
        case .bigBassBonanza: Color(red: 0.00, green: 0.75, blue: 0.65)
        }
    }

    var secondaryAccent: Color {
        switch self {
        case .fishinFrenzy: .yellow
        case .iceFishing: Color(red: 0.45, green: 0.84, blue: 0.95)
        case .bigBassBonanza: Color(red: 1.00, green: 0.42, blue: 0.21)
        }
    }

    var tip: String {
        switch self {
        case .fishinFrenzy:
            "The fisherman collects all visible fish values during free spins. Look for retriggers to maximize your catch."
        case .iceFishing:
            "Watch the colorful fish segments. Lil' Blues are common, but Huge Reds can deliver massive multipliers."
        case .bigBassBonanza:
            "Fisherman symbols collect fish values. Each additional fisherman increases the multiplier. Aim for retriggers."
        }
    }

    var eventOptions: [SessionEventKind] {
        switch self {
        case .fishinFrenzy:
            [.bonusTriggered, .fishermanCollected, .retrigger, .normalSpin]
        case .iceFishing:
            [.lilBlues, .bigOranges, .hugeReds, .normalSpin]
        case .bigBassBonanza:
            [.bonusTriggered, .fishermanCollected, .multiplierUpgrade, .retrigger, .normalSpin]
        }
    }
}

enum SessionEventKind: String, Codable, Identifiable {
    case normalSpin
    case bonusTriggered
    case fishermanCollected
    case retrigger
    case multiplierUpgrade
    case lilBlues
    case bigOranges
    case hugeReds

    var id: String { rawValue }

    var title: String {
        switch self {
        case .normalSpin: "Normal Spin"
        case .bonusTriggered: "Bonus Triggered"
        case .fishermanCollected: "Fisherman Collected"
        case .retrigger: "Retrigger"
        case .multiplierUpgrade: "Multiplier Upgrade"
        case .lilBlues: "Lil' Blues"
        case .bigOranges: "Big Oranges"
        case .hugeReds: "Huge Reds"
        }
    }

    var isBonus: Bool {
        self != .normalSpin
    }
}

struct SessionSettings: Codable, Hashable {
    var startingBalance = 100.0
    var takeProfitBalance = 150.0
    var stopLossAmount = 50.0
    var durationMinutes = 30
    var baseBet = 0.5
}

struct RecordedSessionEvent: Codable, Identifiable, Hashable {
    let id: UUID
    let kind: SessionEventKind
    let timestamp: Date
    let amount: Double
    let freeSpins: Int?
    let multiplier: Double?

    init(
        id: UUID = UUID(),
        kind: SessionEventKind,
        timestamp: Date = .now,
        amount: Double = 0,
        freeSpins: Int? = nil,
        multiplier: Double? = nil
    ) {
        self.id = id
        self.kind = kind
        self.timestamp = timestamp
        self.amount = amount
        self.freeSpins = freeSpins
        self.multiplier = multiplier
    }
}

struct FishingSession: Codable, Identifiable, Hashable {
    let id: UUID
    let game: FishingGame
    let startedAt: Date
    let endedAt: Date
    let settings: SessionSettings
    let endingBalance: Double
    let events: [RecordedSessionEvent]
    var note: String

    var profit: Double { endingBalance - settings.startingBalance }

    var roi: Double {
        guard settings.startingBalance > 0 else { return 0 }
        return profit / settings.startingBalance * 100
    }

    var duration: TimeInterval {
        max(0, endedAt.timeIntervalSince(startedAt))
    }

    var bonusCount: Int {
        events.filter(\.kind.isBonus).count
    }
}

struct ResponsiblePlayLimits: Codable, Hashable {
    var daily = 100.0
    var weekly = 500.0
    var monthly = 2_000.0
}

struct UserProfile: Codable, Hashable {
    var displayName = "Fisherman"
    var memberSince = Date()
    var limits = ResponsiblePlayLimits()
}

struct QuizAttempt: Codable, Hashable {
    let date: Date
    let correctAnswers: Int
    let totalQuestions: Int

    var accuracy: Double {
        guard totalQuestions > 0 else { return 0 }
        return Double(correctAnswers) / Double(totalQuestions)
    }
}

struct QuizQuestion: Identifiable, Hashable {
    let id: String
    let prompt: String
    let answers: [String]
    let correctIndex: Int
}

struct PersistedAppData: Codable {
    var sessions: [FishingSession] = []
    var profile = UserProfile()
    var quizAttempts: [QuizAttempt] = []
}

enum SessionLimitWarning: String, Identifiable {
    case takeProfit
    case stopLoss
    case timer
    case responsibleDaily
    case responsibleWeekly
    case responsibleMonthly

    var id: String { rawValue }

    var title: String {
        switch self {
        case .takeProfit: "Take-profit reached"
        case .stopLoss: "Stop-loss reached"
        case .timer: "Session time reached"
        case .responsibleDaily: "Daily limit reached"
        case .responsibleWeekly: "Weekly limit reached"
        case .responsibleMonthly: "Monthly limit reached"
        }
    }

    var message: String {
        switch self {
        case .takeProfit:
            "You reached your target balance. Consider cashing out while you are ahead."
        case .stopLoss:
            "You reached your stop-loss. Continuing may increase your loss."
        case .timer:
            "Your planned session time has elapsed. Take a moment before continuing."
        case .responsibleDaily:
            "Your recorded losses have reached the daily responsible play limit."
        case .responsibleWeekly:
            "Your recorded losses have reached the weekly responsible play limit."
        case .responsibleMonthly:
            "Your recorded losses have reached the monthly responsible play limit."
        }
    }
}
