import ActivityKit
import Foundation

struct WorkoutAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var title: String
        var detail: String
        var phase: String
        var end: Date?
        var step: String
    }
    var dayTitle: String
}
