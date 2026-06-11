import Charts
import SwiftUI

struct SessionArchiveView: View {
    @EnvironmentObject private var store: AppStore
    @State private var searchText = ""
    @State private var selectedGame: FishingGame?
    @State private var editingSession: FishingSession?
    @State private var editedNote = ""
    @FocusState private var searchFocused: Bool

    private var filteredSessions: [FishingSession] {
        store.sessions.filter { session in
            let matchesGame = selectedGame == nil || session.game == selectedGame
            let matchesSearch = searchText.isEmpty ||
                session.game.name.localizedCaseInsensitiveContains(searchText) ||
                session.note.localizedCaseInsensitiveContains(searchText)
            return matchesGame && matchesSearch
        }
    }

    var body: some View {
        ZStack {
            ScreenBackground(assetName: "session_archive_background")

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("SESSION ARCHIVE")
                        .font(.title.bold())
                    Text("Review your fishing history")
                        .foregroundStyle(.white.opacity(0.8))
                }
                .foregroundStyle(.white)
                .padding(.horizontal)

                TextField("Search sessions...", text: $searchText)
                    .textFieldStyle(.roundedBorder)
                    .focused($searchFocused)
                    .submitLabel(.search)
                    .onSubmit {
                        searchFocused = false
                    }
                    .padding(.horizontal)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        filterButton(title: "All Games", game: nil)
                        ForEach(FishingGame.allCases) { game in
                            filterButton(title: game.name, game: game)
                        }
                    }
                    .padding(.horizontal)
                }

                if filteredSessions.isEmpty {
                    GeometryReader { proxy in
                        EmptyStateView(
                            icon: searchText.isEmpty && selectedGame == nil ? "fish" : "magnifyingglass",
                            title: searchText.isEmpty && selectedGame == nil ? "Cast Your First Line" : "No Matching Sessions",
                            message: searchText.isEmpty && selectedGame == nil
                                ? "No sessions recorded yet. Start tracking from Harbor."
                                : "Try a different search or game filter."
                        )
                        .frame(width: proxy.size.width, height: proxy.size.height, alignment: .center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(filteredSessions) { session in
                            SessionRow(session: session)
                                .listRowBackground(Color.clear)
                                .listRowSeparator(.hidden)
                                .swipeActions(edge: .trailing) {
                                    Button(role: .destructive) {
                                        if let index = filteredSessions.firstIndex(where: { $0.id == session.id }) {
                                            store.deleteSessions(at: IndexSet(integer: index), from: filteredSessions)
                                        }
                                    } label: {
                                        Label("Delete", systemImage: "trash")
                                    }
                                    Button {
                                        editedNote = session.note
                                        editingSession = session
                                    } label: {
                                        Label("Note", systemImage: "square.and.pencil")
                                    }
                                    .tint(.blue)
                                }
                        }
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .padding(.top)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .toolbar(.hidden, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    searchFocused = false
                }
            }
        }
        .sheet(item: $editingSession) { session in
            SessionNoteEditor(note: $editedNote) {
                store.updateNote(sessionID: session.id, note: editedNote)
                editingSession = nil
            } onCancel: {
                editingSession = nil
            }
        }
    }

    private func filterButton(title: String, game: FishingGame?) -> some View {
        Button(title) {
            selectedGame = game
        }
        .buttonStyle(.borderedProminent)
        .tint(selectedGame == game ? .cyan : .white.opacity(0.22))
        .fixedSize(horizontal: true, vertical: false)
    }
}

private struct SessionNoteEditor: View {
    @Binding var note: String
    let onSave: () -> Void
    let onCancel: () -> Void
    @FocusState private var noteFocused: Bool

    var body: some View {
        NavigationStack {
            Form {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Session Note")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    TextField("Add details about this session", text: $note, axis: .vertical)
                        .lineLimit(4...8)
                        .focused($noteFocused)
                }
            }
            .navigationTitle("Edit Note")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: onCancel)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: onSave)
                }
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

private struct SessionRow: View {
    let session: FishingSession

    var body: some View {
        AppCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(session.game.name)
                            .font(.headline)
                        Text(session.endedAt.formatted(date: .abbreviated, time: .shortened))
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text(session.profit.signedCurrencyText)
                        .font(.headline.monospaced())
                        .foregroundStyle(session.profit >= 0 ? .green : .red)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background((session.profit >= 0 ? Color.green : Color.red).opacity(0.1), in: Capsule())
                }

                HStack {
                    rowMetric("Duration", value: session.duration.shortDurationText, icon: "clock")
                    Spacer()
                    rowMetric("Bonuses", value: "\(session.bonusCount)", icon: "trophy")
                    Spacer()
                    rowMetric("ROI", value: session.roi.percentText, icon: "chart.line.uptrend.xyaxis")
                }

                if !session.note.isEmpty {
                    Label(session.note, systemImage: "note.text")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private func rowMetric(_ title: String, value: String, icon: String) -> some View {
        HStack(alignment: .center, spacing: 7) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(.secondary)
                .frame(width: 16)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.caption.monospaced())
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private enum AnalyticsPeriod: String, CaseIterable, Identifiable {
    case week = "Week"
    case month = "Month"
    case allTime = "All Time"

    var id: String { rawValue }
}

struct AnalyticsView: View {
    @EnvironmentObject private var store: AppStore
    @State private var period: AnalyticsPeriod = .allTime

    private var sessions: [FishingSession] {
        let calendar = Calendar.current
        let start: Date?
        switch period {
        case .week:
            start = calendar.dateInterval(of: .weekOfYear, for: .now)?.start
        case .month:
            start = calendar.dateInterval(of: .month, for: .now)?.start
        case .allTime:
            start = nil
        }
        guard let start else { return store.sessions }
        return store.sessions.filter { $0.endedAt >= start }
    }

    private var totalStartingBalance: Double {
        sessions.reduce(0) { $0 + $1.settings.startingBalance }
    }

    private var totalProfit: Double {
        sessions.reduce(0) { $0 + $1.profit }
    }

    private var overallROI: Double {
        totalStartingBalance > 0 ? totalProfit / totalStartingBalance * 100 : 0
    }

    private var averageDuration: TimeInterval {
        sessions.isEmpty ? 0 : sessions.reduce(0) { $0 + $1.duration } / Double(sessions.count)
    }

    var body: some View {
        ZStack {
            ScreenBackground(assetName: "analytics_background")

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("ECHO SOUNDER ANALYTICS")
                        .font(.title.bold())
                        .foregroundStyle(.white)
                    Text("Deep dive into your performance")
                        .foregroundStyle(.white.opacity(0.8))

                    Picker("Period", selection: $period) {
                        ForEach(AnalyticsPeriod.allCases) { period in
                            Text(period.rawValue).tag(period)
                        }
                    }
                    .pickerStyle(.segmented)

                    if sessions.isEmpty {
                        GeometryReader { proxy in
                            EmptyStateView(
                                icon: "chart.bar",
                                title: "No Data Yet",
                                message: "Complete a session to unlock performance insights."
                            )
                            .frame(width: proxy.size.width, height: proxy.size.height, alignment: .center)
                        }
                        .frame(minHeight: 420)
                    } else {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 14) {
                            MetricTile(icon: "chart.line.uptrend.xyaxis", value: overallROI.percentText, label: "Overall ROI", tint: overallROI >= 0 ? .green : .red)
                            MetricTile(icon: "target", value: "\(sessions.count)", label: "Total Sessions", tint: .green)
                            MetricTile(icon: "clock", value: averageDuration.shortDurationText, label: "Avg Session", tint: .orange)
                            MetricTile(icon: "dollarsign.circle", value: totalProfit.signedCurrencyText, label: "Total P/L", tint: totalProfit >= 0 ? .green : .red)
                        }

                        chartCard(title: "ROI by Game") {
                            Chart(FishingGame.allCases) { game in
                                BarMark(
                                    x: .value("Game", game.shortName),
                                    y: .value("ROI", roi(for: game))
                                )
                                .foregroundStyle(game.accent)
                                .cornerRadius(6)
                            }
                            .chartYAxisLabel("ROI %")
                        }

                        chartCard(title: "Time Distribution") {
                            Chart(FishingGame.allCases) { game in
                                SectorMark(
                                    angle: .value("Minutes", duration(for: game)),
                                    innerRadius: .ratio(0.45)
                                )
                                .foregroundStyle(game.accent)
                            }
                        }

                        chartCard(title: "Bankroll History") {
                            Chart(Array(sessions.sorted { $0.endedAt < $1.endedAt }.enumerated()), id: \.element.id) { index, session in
                                LineMark(
                                    x: .value("Session", index + 1),
                                    y: .value("Balance", cumulativeProfit(through: index))
                                )
                                .foregroundStyle(.green)
                                PointMark(
                                    x: .value("Session", index + 1),
                                    y: .value("Balance", cumulativeProfit(through: index))
                                )
                                .foregroundStyle(.green)
                            }
                        }

                        AppCard {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Insights")
                                    .font(.headline)
                                Label(insightText, systemImage: "lightbulb")
                            }
                        }
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
        }
        .toolbar(.hidden, for: .navigationBar)
    }

    private func roi(for game: FishingGame) -> Double {
        let gameSessions = sessions.filter { $0.game == game }
        let starting = gameSessions.reduce(0) { $0 + $1.settings.startingBalance }
        let profit = gameSessions.reduce(0) { $0 + $1.profit }
        return starting > 0 ? profit / starting * 100 : 0
    }

    private func duration(for game: FishingGame) -> Double {
        sessions.filter { $0.game == game }.reduce(0) { $0 + $1.duration / 60 }
    }

    private func cumulativeProfit(through index: Int) -> Double {
        let chronological = sessions.sorted { $0.endedAt < $1.endedAt }
        return chronological.prefix(index + 1).reduce(0) { $0 + $1.profit }
    }

    private var insightText: String {
        let best = FishingGame.allCases.max { roi(for: $0) < roi(for: $1) } ?? .fishinFrenzy
        return "\(best.name) currently delivers your highest ROI."
    }

    private func chartCard<Content: View>(title: String, @ViewBuilder content: () -> Content) -> some View {
        AppCard {
            VStack(alignment: .leading, spacing: 14) {
                Text(title)
                    .font(.headline)
                content()
                    .frame(height: 230)
            }
        }
    }
}
