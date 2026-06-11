import SwiftUI

struct OnboardingPage: Identifiable {
    let id: Int
    let asset: String
    let icon: String
    let title: String
    let message: String
}

struct OnboardingView: View {
    let onComplete: () -> Void
    @State private var selection = 0

    private let pages = [
        OnboardingPage(id: 0, asset: "onboarding_welcome", icon: "sailboat", title: "WELCOME TO FISHING GAMES HUB", message: "Track every session, build discipline, and analyze your performance across popular fishing-themed games."),
        OnboardingPage(id: 1, asset: "onboarding_worlds", icon: "water.waves", title: "THREE FISHING WORLDS", message: "Each game has its own tracking system, statistics, and personalized insights."),
        OnboardingPage(id: 2, asset: "onboarding_tracking", icon: "chart.line.uptrend.xyaxis", title: "TRACK EVERY SESSION", message: "Log bonuses, monitor bankroll changes, and stay within your limits."),
        OnboardingPage(id: 3, asset: "onboarding_quiz", icon: "trophy", title: "TEST YOUR KNOWLEDGE", message: "Complete a daily quiz and learn more about fishing games and real-world fishing."),
        OnboardingPage(id: 4, asset: "onboarding_analytics", icon: "chart.bar", title: "ANALYZE YOUR RESULTS", message: "Discover which games perform best for you and improve your decision-making.")
    ]

    var body: some View {
        ZStack {
            SafeAssetImage(name: "onboarding_background", mode: .cover)
                .ignoresSafeArea()

            VStack(spacing: 12) {
                HStack {
                    Spacer()
                    Button("Skip", action: onComplete)
                        .foregroundStyle(.white)
                        .padding(.horizontal)
                }

                TabView(selection: $selection) {
                    ForEach(pages) { page in
                        VStack(spacing: 24) {
                            SafeAssetImage(name: page.asset, mode: .cover, cornerRadius: 24)
                                .frame(height: 260)
                                .background(.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                                .overlay(alignment: .bottom) {
                                    Image(systemName: page.icon)
                                        .font(.title)
                                        .foregroundStyle(.cyan)
                                        .frame(width: 64, height: 64)
                                        .background(.white, in: Circle())
                                        .offset(y: 32)
                                }
                                .padding(.horizontal, 24)
                                .padding(.bottom, 24)

                            Text(page.title)
                                .font(.title2.bold())
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.white)

                            Text(page.message)
                                .font(.body)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.white)
                                .padding(.horizontal, 34)

                            Spacer()
                        }
                        .tag(page.id)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .always))

                Button(selection == pages.count - 1 ? "CAST YOUR FIRST LINE" : selection == 0 ? "GET STARTED" : "CONTINUE") {
                    if selection == pages.count - 1 {
                        onComplete()
                    } else {
                        withAnimation {
                            selection += 1
                        }
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
        }
    }
}

struct HarborView: View {
    @EnvironmentObject private var store: AppStore

    private var todaySessions: [FishingSession] {
        store.sessions.filter { Calendar.current.isDateInToday($0.endedAt) }
    }

    private var todayProfit: Double {
        todaySessions.reduce(0) { $0 + $1.profit }
    }

    private var todayDuration: TimeInterval {
        todaySessions.reduce(0) { $0 + $1.duration }
    }

    var body: some View {
        ZStack {
            ScreenBackground(assetName: "home_background")

            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(greeting)
                            .foregroundStyle(.white.opacity(0.78))
                        Text(store.profile.displayName)
                            .font(.title.bold())
                            .foregroundStyle(.white)
                    }

                    AppCard {
                        VStack(alignment: .leading, spacing: 14) {
                            Text("Today's Summary")
                                .font(.headline)
                            HStack {
                                summaryValue(title: "Bankroll", value: todayProfit.signedCurrencyText, tint: todayProfit >= 0 ? .green : .red)
                                Spacer()
                                summaryValue(title: "Session Time", value: todayDuration.shortDurationText, tint: .primary)
                            }
                        }
                    }

                    Text("Your Fishing Grounds")
                        .font(.title2.bold())
                        .foregroundStyle(.white)

                    ForEach(FishingGame.allCases) { game in
                        GameCardView(game: game, sessions: store.gameSessions(game))
                    }
                }
                .padding()
                .padding(.bottom, 20)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private var greeting: String {
        let hour = Calendar.current.component(.hour, from: .now)
        if hour < 12 { return "Good Morning," }
        if hour < 18 { return "Good Afternoon," }
        return "Good Evening,"
    }

    private func summaryValue(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline.monospaced())
                .foregroundStyle(tint)
        }
    }
}

private struct GameCardView: View {
    let game: FishingGame
    let sessions: [FishingSession]

    private var bestWin: Double {
        sessions.map(\.profit).max() ?? 0
    }

    private var roi: Double {
        let starting = sessions.reduce(0) { $0 + $1.settings.startingBalance }
        let profit = sessions.reduce(0) { $0 + $1.profit }
        return starting > 0 ? profit / starting * 100 : 0
    }

    var body: some View {
        VStack(spacing: 0) {
            SafeAssetImage(name: game.cardAsset, mode: .cover, cornerRadius: 22)
                .frame(height: 160)
                .overlay(alignment: .bottomLeading) {
                    Text(game.name)
                        .font(.title3.bold())
                        .foregroundStyle(.white)
                        .shadow(radius: 4)
                        .padding()
                }
                .overlay(alignment: .topTrailing) {
                    Text(roi.percentText)
                        .font(.subheadline.monospaced())
                        .foregroundStyle(roi >= 0 ? .green : .red)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.92), in: Capsule())
                        .padding(12)
                }

            VStack(spacing: 14) {
                HStack {
                    cardStat(icon: "clock", title: "Sessions", value: "\(sessions.count)")
                    Spacer()
                    cardStat(icon: "trophy", title: "Best Win", value: bestWin.currencyText)
                    Spacer()
                    cardStat(icon: "chart.line.uptrend.xyaxis", title: "ROI", value: roi.percentText)
                }

                NavigationLink {
                    SessionSetupView(game: game)
                } label: {
                    Label("START SESSION", systemImage: "play")
                }
                .buttonStyle(PrimaryButtonStyle(colors: [game.accent, game.secondaryAccent]))
            }
            .padding()
            .background(.regularMaterial)
        }
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(.white.opacity(0.6))
        }
    }

    private func cardStat(icon: String, title: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Label(title, systemImage: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.caption.monospaced())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}
