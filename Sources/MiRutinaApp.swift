import SwiftUI

@main
struct MiRutinaApp: App {
    @StateObject private var store = Store()
    var body: some Scene {
        WindowGroup { RootView().environmentObject(store) }
    }
}

struct RootView: View {
    var body: some View {
        TabView {
            TodayView().tabItem { Label("Hoy", systemImage: "figure.strengthtraining.traditional") }
            RoutineView().tabItem { Label("Rutina", systemImage: "list.bullet.rectangle") }
            ProgresoView().tabItem { Label("Progreso", systemImage: "chart.bar.fill") }
        }
    }
}

extension View {
    func card() -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}
