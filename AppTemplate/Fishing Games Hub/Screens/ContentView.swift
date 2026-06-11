import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: AppStore
    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = false

    var body: some View {
        Group {
            if hasCompletedOnboarding {
                MainTabView()
            } else {
                OnboardingView {
                    hasCompletedOnboarding = true
                }
            }
        }
        .alert(
            "Storage Error",
            isPresented: Binding(
                get: { store.persistenceError != nil },
                set: { if !$0 { store.persistenceError = nil } }
            )
        ) {
            Button("OK", role: .cancel) {
                store.persistenceError = nil
            }
        } message: {
            Text(store.persistenceError ?? "")
        }
    }
}

struct MainTabView: View {
    var body: some View {
        TabView {
            NavigationStack {
                HarborView()
            }
            .tabItem {
                Label("Harbor", systemImage: "sailboat")
            }

            NavigationStack {
                SessionArchiveView()
            }
            .tabItem {
                Label("Sessions", systemImage: "clock.arrow.circlepath")
            }

            NavigationStack {
                AnalyticsView()
            }
            .tabItem {
                Label("Analytics", systemImage: "chart.bar.xaxis")
            }

            NavigationStack {
                QuizView()
            }
            .tabItem {
                Label("Quiz", systemImage: "questionmark.circle")
            }

            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person")
            }
        }
        .tint(.blue)
    }
}
