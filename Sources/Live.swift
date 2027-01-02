import ActivityKit
import Foundation

// Una sola actividad para todo el entreno
enum Live {
    private static var id: String?
    private static var exercise = "", progress = "", reps = "", next = "", button = ""
    private static var start: Date?, end: Date?

    static func show(exercise e: String, progress p: String, reps r: String, next n: String, button b: String) {
        exercise = e; progress = p; reps = r; next = n; button = b
        push()
    }

    static func timer(_ s: Date?, _ e: Date?) { start = s; end = e; push() }

    static func finish() {
        id = nil; exercise = ""; start = nil; end = nil
        guard #available(iOS 16.2, *) else { return }
        let old = Activity<RestAttributes>.activities
        Task { for a in old { await a.end(nil, dismissalPolicy: .immediate) } }
    }

    private static func push() {
        guard #available(iOS 16.2, *), !exercise.isEmpty else { return }
        let state = RestAttributes.ContentState(exercise: exercise, progress: progress, reps: reps, next: next, button: button, start: start, end: end)
        let content = ActivityContent(state: state, staleDate: nil)
        if let a = Activity<RestAttributes>.activities.first(where: { $0.id == id }) {
            Task { await a.update(content) }
        } else {
            id = (try? Activity.request(attributes: RestAttributes(), content: content))?.id
        }
    }
}
