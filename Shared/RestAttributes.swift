import ActivityKit
import AppIntents
import Foundation

@available(iOS 16.2, *)
struct RestAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var exercise = ""
        var progress = ""   // "Serie 2 de 4"
        var reps = ""
        var next = ""
        var button = ""
        var start: Date?
        var end: Date?
    }
}

extension Notification.Name { static let doneSet = Notification.Name("doneSet") }

// Botón de la pantalla bloqueada: se ejecuta dentro de la app
@available(iOS 17.0, *)
struct DoneSetIntent: LiveActivityIntent {
    static var title: LocalizedStringResource = "Serie hecha"
    func perform() async throws -> some IntentResult {
        await MainActor.run { NotificationCenter.default.post(name: .doneSet, object: nil) }
        try? await Task.sleep(nanoseconds: 1_500_000_000)
        return .result()
    }
}
