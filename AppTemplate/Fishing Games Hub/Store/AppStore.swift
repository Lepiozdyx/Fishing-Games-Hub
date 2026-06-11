import Combine
import Foundation
import SwiftUI

@MainActor
final class AppStore: ObservableObject {
    @Published private(set) var sessions: [FishingSession] = []
    @Published var profile = UserProfile()
    @Published private(set) var quizAttempts: [QuizAttempt] = []
    @Published private(set) var avatarImage: UIImage?
    @Published var persistenceError: String?

    @AppStorage("hasCompletedOnboarding") var hasCompletedOnboarding = false

    private let calendar = Calendar.current
    private let fileManager = FileManager.default

    init() {
        load()
    }

    var todayAttempt: QuizAttempt? {
        quizAttempts.first { calendar.isDateInToday($0.date) }
    }

    func addSession(_ session: FishingSession) {
        sessions.insert(session, at: 0)
        save()
    }

    func deleteSessions(at offsets: IndexSet, from filteredSessions: [FishingSession]) {
        let ids = offsets.map { filteredSessions[$0].id }
        sessions.removeAll { ids.contains($0.id) }
        save()
    }

    func updateNote(sessionID: UUID, note: String) {
        guard let index = sessions.firstIndex(where: { $0.id == sessionID }) else { return }
        sessions[index].note = note
        save()
    }

    func saveProfile(name: String, limits: ResponsiblePlayLimits) {
        let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        profile.displayName = trimmedName.isEmpty ? "Fisherman" : trimmedName
        profile.limits = limits
        save()
    }

    func recordQuizAttempt(correct: Int, total: Int) {
        guard todayAttempt == nil else { return }
        quizAttempts.append(QuizAttempt(date: .now, correctAnswers: correct, totalQuestions: total))
        save()
    }

    func saveAvatar(data: Data) {
        guard let image = UIImage(data: data),
              let jpeg = image.jpegData(compressionQuality: 0.82) else {
            persistenceError = "The selected image could not be used."
            return
        }

        do {
            try jpeg.write(to: avatarURL, options: .atomic)
            avatarImage = image
        } catch {
            persistenceError = "Your avatar could not be saved."
        }
    }

    func gameSessions(_ game: FishingGame) -> [FishingSession] {
        sessions.filter { $0.game == game }
    }

    func totalLoss(from startDate: Date) -> Double {
        sessions
            .filter { $0.endedAt >= startDate }
            .reduce(0) { result, session in
                result + max(0, -session.profit)
            }
    }

    func responsibleWarning(including projectedLoss: Double = 0, at date: Date = .now) -> SessionLimitWarning? {
        let dayStart = calendar.startOfDay(for: date)
        let weekStart = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? dayStart
        let monthStart = calendar.dateInterval(of: .month, for: date)?.start ?? dayStart

        if totalLoss(from: dayStart) + projectedLoss >= profile.limits.daily {
            return .responsibleDaily
        }
        if totalLoss(from: weekStart) + projectedLoss >= profile.limits.weekly {
            return .responsibleWeekly
        }
        if totalLoss(from: monthStart) + projectedLoss >= profile.limits.monthly {
            return .responsibleMonthly
        }
        return nil
    }

    private var appSupportURL: URL {
        let base = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        let directory = base.appending(path: "FishingGamesHub", directoryHint: .isDirectory)
        try? fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory
    }

    private var dataURL: URL {
        appSupportURL.appending(path: "app_data.json")
    }

    private var avatarURL: URL {
        appSupportURL.appending(path: "profile_avatar.jpg")
    }

    private func load() {
        do {
            if fileManager.fileExists(atPath: dataURL.path) {
                let data = try Data(contentsOf: dataURL)
                let persisted = try JSONDecoder.app.decode(PersistedAppData.self, from: data)
                sessions = persisted.sessions.sorted { $0.endedAt > $1.endedAt }
                profile = persisted.profile
                quizAttempts = persisted.quizAttempts
            }

            if fileManager.fileExists(atPath: avatarURL.path) {
                avatarImage = UIImage(contentsOfFile: avatarURL.path)
            }
        } catch {
            persistenceError = "Saved data could not be loaded. New changes will still be saved."
        }
    }

    private func save() {
        do {
            let persisted = PersistedAppData(
                sessions: sessions,
                profile: profile,
                quizAttempts: quizAttempts
            )
            let data = try JSONEncoder.app.encode(persisted)
            try data.write(to: dataURL, options: .atomic)
        } catch {
            persistenceError = "Your changes could not be saved."
        }
    }
}

private extension JSONEncoder {
    static var app: JSONEncoder {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return encoder
    }
}

private extension JSONDecoder {
    static var app: JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return decoder
    }
}
