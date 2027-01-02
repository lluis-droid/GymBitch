import SwiftUI

@main
struct MiRutinaApp: App {
    @StateObject private var store = Store()
    @Environment(\.scenePhase) private var phase
    var body: some Scene {
        WindowGroup { RootView().environmentObject(store)
            .onAppear { Notis.shared.setup(); Notis.shared.plan(store) }
            .onChange(of: store.data.sessions.count) { _ in Notis.shared.plan(store) }
            .onChange(of: phase) { p in if p == .active { Notis.shared.plan(store) } }
        }
    }
}

struct RootView: View {
    @State private var tab = 0
    @AppStorage("lang") private var lang = "es"
    @AppStorage("theme") private var theme = 0
    @AppStorage("learn") private var learn = false
    @AppStorage("level") private var level = 0
    var body: some View {
        TabView(selection: $tab) {
            TodayView().tabItem { Label(T("Hoy"), systemImage: "figure.strengthtraining.traditional") }.tag(0)
            RoutineView().tabItem { Label(T("Rutina"), systemImage: "list.bullet.rectangle") }.tag(1)
            ProgresoView().tabItem { Label(T("Progreso"), systemImage: "chart.bar.fill") }.tag(2)
            SettingsView().tabItem { Label(T("Ajustes"), systemImage: "gearshape.fill") }.tag(3)
        }
        .id("\(lang)\(theme)\(learn)\(level)")
        .environment(\.locale, Locale(identifier: lang))
        .tint(DS.accent)
        .preferredColorScheme(.dark)
    }
}

