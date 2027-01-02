import SwiftUI

@main
struct MiRutinaApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .themed(store)
                .onAppear { Notifier.reschedule(store) }
                .onChange(of: phase) { p in if p == .active { Notifier.reschedule(store) } }
        }
    }
}

struct RootView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        TabView {
            TodayView().tabItem { Label(store.t("tab.today"), systemImage: "figure.strengthtraining.traditional") }
            RoutineView().tabItem { Label(store.t("tab.routine"), systemImage: "list.bullet.rectangle") }
            ProgresoView().tabItem { Label(store.t("tab.progress"), systemImage: "chart.bar.fill") }
            SettingsView().tabItem { Label(store.t("tab.settings"), systemImage: "gearshape.fill") }
        }
    }
}
