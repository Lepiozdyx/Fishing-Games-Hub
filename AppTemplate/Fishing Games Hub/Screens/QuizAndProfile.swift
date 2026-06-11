import PhotosUI
import SwiftUI

struct QuizView: View {
    @EnvironmentObject private var store: AppStore
    @State private var questions = QuizContent.dailyQuestions(for: .now)
    @State private var currentIndex = 0
    @State private var correctAnswers = 0
    @State private var selectedAnswer: Int?
    @State private var questionStartedAt = Date()
    @State private var completedAttempt: QuizAttempt?
    @State private var isAdvancing = false
    @State private var phase: QuizPhase = .ready

    private let secondsPerQuestion: TimeInterval = 30

    var body: some View {
        ZStack {
            ScreenBackground(assetName: "quiz_background")

            VStack(alignment: .leading, spacing: 18) {
                Text("DAILY FISHERMAN QUIZ")
                    .font(.title.bold())
                    .foregroundStyle(.white)
                Text("Test your fishing knowledge")
                    .foregroundStyle(.white.opacity(0.8))

                if let completedAttempt {
                    resultView(completedAttempt)
                } else if let attempt = store.todayAttempt {
                    lockedView(attempt)
                } else if phase == .active {
                    TimelineView(.periodic(from: .now, by: 0.25)) { context in
                        questionView(now: context.date)
                    }
                } else {
                    startView
                }

                Spacer()
            }
            .padding()
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private enum QuizPhase {
        case ready
        case active
    }

    private var startView: some View {
        AppCard {
            VStack(spacing: 20) {
                SafeAssetImage(name: "onboarding_quiz", mode: .contain, cornerRadius: 18)
                    .frame(height: 190)
                Image(systemName: "questionmark.circle.fill")
                    .font(.system(size: 58))
                    .foregroundStyle(.cyan)
                Text("Ready for Today's Quiz?")
                    .font(.title2.bold())
                Text("Answer 5 questions. Each question has 30 seconds, and today's attempt can only be submitted once.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                Button("START QUIZ") {
                    startQuiz()
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
    }

    private func questionView(now: Date) -> some View {
        let remaining = max(0, secondsPerQuestion - now.timeIntervalSince(questionStartedAt))
        let question = questions[currentIndex]

        return VStack(spacing: 18) {
            HStack {
                Text("Question \(currentIndex + 1) of \(questions.count)")
                    .foregroundStyle(.white)
                Spacer()
                Text("\(Int(ceil(remaining)))s")
                    .font(.headline.monospaced())
                    .foregroundStyle(.blue)
                    .frame(width: 56, height: 56)
                    .background(.white, in: Circle())
            }

            ProgressView(value: remaining, total: secondsPerQuestion)
                .tint(.cyan)
                .onChange(of: Int(remaining)) {
                    if remaining <= 0, selectedAnswer == nil {
                        finishQuiz()
                    }
                }

            AppCard {
                VStack(alignment: .leading, spacing: 16) {
                    Text(question.prompt)
                        .font(.title3)
                        .fixedSize(horizontal: false, vertical: true)

                    ForEach(question.answers.indices, id: \.self) { index in
                        Button {
                            answer(index)
                        } label: {
                            HStack(spacing: 14) {
                                Text(answerLetter(for: index))
                                    .font(.headline)
                                    .foregroundStyle(.blue)
                                    .frame(width: 38, height: 38)
                                    .background(.blue.opacity(0.1), in: Circle())
                                Text(question.answers[index])
                                    .multilineTextAlignment(.leading)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                if let selectedAnswer {
                                    if index == question.correctIndex {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(.green)
                                    } else if index == selectedAnswer {
                                        Image(systemName: "xmark.circle.fill")
                                            .foregroundStyle(.red)
                                    }
                                }
                            }
                            .padding(10)
                            .background(answerBackground(index: index, question: question), in: RoundedRectangle(cornerRadius: 14))
                            .overlay {
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(.blue.opacity(0.2))
                            }
                        }
                        .buttonStyle(.plain)
                        .disabled(selectedAnswer != nil || isAdvancing)
                    }
                }
            }
        }
    }

    private func answerBackground(index: Int, question: QuizQuestion) -> Color {
        guard let selectedAnswer else { return .clear }
        if index == question.correctIndex { return .green.opacity(0.12) }
        if index == selectedAnswer { return .red.opacity(0.12) }
        return .clear
    }

    private func answerLetter(for index: Int) -> String {
        let letters = ["A", "B", "C"]
        return letters.indices.contains(index) ? letters[index] : "?"
    }

    private func answer(_ index: Int?) {
        guard !isAdvancing, selectedAnswer == nil else { return }
        isAdvancing = true
        selectedAnswer = index
        if index == questions[currentIndex].correctIndex {
            correctAnswers += 1
        }

        Task {
            try? await Task.sleep(for: .milliseconds(850))
            if currentIndex == questions.count - 1 {
                finishQuiz()
            } else {
                currentIndex += 1
                selectedAnswer = nil
                questionStartedAt = .now
                isAdvancing = false
            }
        }
    }

    private func startQuiz() {
        questions = QuizContent.dailyQuestions(for: .now)
        currentIndex = 0
        correctAnswers = 0
        selectedAnswer = nil
        completedAttempt = nil
        isAdvancing = false
        questionStartedAt = .now
        phase = .active
    }

    private func finishQuiz() {
        guard completedAttempt == nil, store.todayAttempt == nil else { return }
        let attempt = QuizAttempt(date: .now, correctAnswers: correctAnswers, totalQuestions: questions.count)
        completedAttempt = attempt
        store.recordQuizAttempt(correct: correctAnswers, total: questions.count)
        phase = .ready
        isAdvancing = false
    }

    private func lockedView(_ attempt: QuizAttempt) -> some View {
        AppCard {
            VStack(spacing: 18) {
                Image(systemName: "lock.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.cyan)
                Text("Today's Quiz Is Complete")
                    .font(.title2.bold())
                    .multilineTextAlignment(.center)
                Text("You answered \(attempt.correctAnswers) out of \(attempt.totalQuestions) questions correctly. Come back tomorrow for a new set.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)
                HStack {
                    resultMetric("\(Int(attempt.accuracy * 100))%", label: "Accuracy")
                    resultMetric("\(attempt.correctAnswers)", label: "Correct")
                }
                Text("AVAILABLE TOMORROW")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(.gray, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
        }
    }

    private func resultView(_ attempt: QuizAttempt) -> some View {
        AppCard {
            VStack(spacing: 20) {
                SafeAssetImage(
                    name: attempt.correctAnswers == attempt.totalQuestions ? "quiz_result_success" : "quiz_result_retry",
                    mode: .contain,
                    cornerRadius: 18
                )
                .frame(height: 170)

                Text(attempt.correctAnswers == attempt.totalQuestions ? "Great Job!" : "Quiz Complete!")
                    .font(.title2)
                Text("You answered \(attempt.correctAnswers) out of \(attempt.totalQuestions) questions correctly.")
                    .multilineTextAlignment(.center)
                    .foregroundStyle(.secondary)

                HStack {
                    resultMetric("\(Int(attempt.accuracy * 100))%", label: "Accuracy")
                    resultMetric("\(attempt.correctAnswers)", label: "Correct")
                }

                Label("Come back tomorrow for a new quiz.", systemImage: "calendar")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func resultMetric(_ value: String, label: String) -> some View {
        VStack(spacing: 6) {
            Text(value)
                .font(.largeTitle.monospaced())
            Text(label)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, minHeight: 100)
        .background(.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 16))
    }
}

struct ProfileView: View {
    @EnvironmentObject private var store: AppStore
    @State private var displayName = ""
    @State private var dailyLimit = ""
    @State private var weeklyLimit = ""
    @State private var monthlyLimit = ""
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var validationMessage: String?
    @State private var savedMessage: String?
    @FocusState private var focusedField: Field?

    private enum Field {
        case name, daily, weekly, monthly
    }

    var body: some View {
        ZStack {
            ScreenBackground(assetName: "profile_background")

            ScrollView {
                VStack(spacing: 20) {
                    AppCard {
                        VStack(spacing: 12) {
                            PhotosPicker(selection: $selectedPhoto, matching: .images) {
                                avatarView
                                    .overlay(alignment: .bottomTrailing) {
                                        Image(systemName: "camera.fill")
                                            .foregroundStyle(.white)
                                            .frame(width: 34, height: 34)
                                            .background(.blue, in: Circle())
                                    }
                            }
                            .accessibilityLabel("Choose profile avatar")

                            VStack(alignment: .leading, spacing: 6) {
                                Text("Display Name")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                TextField("Fisherman", text: $displayName)
                                    .font(.title2.bold())
                                    .multilineTextAlignment(.center)
                                    .focused($focusedField, equals: .name)
                                    .textFieldStyle(.roundedBorder)
                            }

                            Text("Member since \(store.profile.memberSince.formatted(.dateTime.month(.wide).year()))")
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 14) {
                        Text("Lifetime Statistics")
                            .font(.title3.bold())
                            .foregroundStyle(.white)

                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            MetricTile(icon: "target", value: "\(store.sessions.count)", label: "Total Sessions")
                            MetricTile(icon: "trophy", value: highestWin.currencyText, label: "Highest Win", tint: .yellow)
                            MetricTile(icon: "chart.line.uptrend.xyaxis", value: totalProfit.signedCurrencyText, label: "Total P/L", tint: totalProfit >= 0 ? .green : .red)
                            MetricTile(icon: "star", value: bestGame?.name ?? "—", label: "Best Game")
                        }
                    }

                    AppCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Responsible Play Limits")
                                .font(.title3)
                            limitField("Daily Loss Limit ($)", text: $dailyLimit, field: .daily)
                            limitField("Weekly Loss Limit ($)", text: $weeklyLimit, field: .weekly)
                            limitField("Monthly Loss Limit ($)", text: $monthlyLimit, field: .monthly)

                            if let validationMessage {
                                Label(validationMessage, systemImage: "exclamationmark.triangle")
                                    .font(.footnote)
                                    .foregroundStyle(.red)
                            }
                            if let savedMessage {
                                Label(savedMessage, systemImage: "checkmark.circle")
                                    .font(.footnote)
                                    .foregroundStyle(.green)
                            }

                            Button("SAVE PROFILE & LIMITS", action: save)
                                .buttonStyle(PrimaryButtonStyle())
                        }
                    }

                    AppCard {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: "info.circle")
                                .foregroundStyle(.orange)
                            VStack(alignment: .leading, spacing: 6) {
                                Text("18+ Educational Tool")
                                    .font(.headline)
                                Text("This app is for tracking and educational purposes only. It has no real gambling integration and cannot guarantee winnings. Always play responsibly.")
                                    .font(.subheadline)
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") { focusedField = nil }
            }
        }
        .task {
            populateFields()
        }
        .onChange(of: selectedPhoto) {
            Task {
                guard let data = try? await selectedPhoto?.loadTransferable(type: Data.self) else { return }
                store.saveAvatar(data: data)
            }
        }
    }

    @ViewBuilder
    private var avatarView: some View {
        if let avatar = store.avatarImage {
            Image(uiImage: avatar)
                .resizable()
                .scaledToFill()
                .frame(width: 104, height: 104)
                .clipShape(Circle())
        } else {
            Image(systemName: "person.crop.circle.fill")
                .resizable()
                .scaledToFit()
                .foregroundStyle(.white.opacity(0.9))
                .frame(width: 104, height: 104)
                .background(.cyan.opacity(0.5), in: Circle())
        }
    }

    private var totalProfit: Double {
        store.sessions.reduce(0) { $0 + $1.profit }
    }

    private var highestWin: Double {
        max(0, store.sessions.map(\.profit).max() ?? 0)
    }

    private var bestGame: FishingGame? {
        FishingGame.allCases
            .filter { !store.gameSessions($0).isEmpty }
            .max { gameProfit($0) < gameProfit($1) }
    }

    private func gameProfit(_ game: FishingGame) -> Double {
        store.gameSessions(game).reduce(0) { $0 + $1.profit }
    }

    private func limitField(_ title: String, text: Binding<String>, field: Field) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
            TextField("0.00", text: text)
                .keyboardType(.decimalPad)
                .focused($focusedField, equals: field)
                .textFieldStyle(.roundedBorder)
        }
    }

    private func populateFields() {
        displayName = store.profile.displayName
        dailyLimit = String(format: "%.0f", store.profile.limits.daily)
        weeklyLimit = String(format: "%.0f", store.profile.limits.weekly)
        monthlyLimit = String(format: "%.0f", store.profile.limits.monthly)
    }

    private func save() {
        guard let daily = Double(dailyLimit), daily > 0,
              let weekly = Double(weeklyLimit), weekly >= daily,
              let monthly = Double(monthlyLimit), monthly >= weekly else {
            validationMessage = "Limits must be positive and increase from daily to monthly."
            savedMessage = nil
            return
        }

        validationMessage = nil
        store.saveProfile(
            name: displayName,
            limits: ResponsiblePlayLimits(daily: daily, weekly: weekly, monthly: monthly)
        )
        displayName = store.profile.displayName
        savedMessage = "Profile and limits saved."
        focusedField = nil
    }
}
