import SwiftUI
import WidgetKit
import ActivityKit
import AppIntents

private let blue = Color(red: 10/255, green: 132/255, blue: 1)
private typealias S = RestAttributes.ContentState

@main
struct MiRutinaWidgets: WidgetBundle {
    var body: some Widget { RestLive() }
}

struct RestLive: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: RestAttributes.self) { c in
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top) {
                    Text("🐱 " + c.state.exercise).font(.headline).lineLimit(2)
                    Spacer()
                    clock(c.state).font(.system(size: 28, weight: .bold, design: .rounded))
                }
                bottom(c.state)
            }
            .padding(16)
            .foregroundColor(.white)
            .activityBackgroundTint(Color(red: 28/255, green: 28/255, blue: 30/255))
        } dynamicIsland: { c in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text("🐱").font(.title) }
                DynamicIslandExpandedRegion(.trailing) { clock(c.state).font(.title2.bold()) }
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(c.state.exercise).font(.headline).lineLimit(1)
                        bottom(c.state)
                    }.frame(maxWidth: .infinity, alignment: .leading)
                }
            } compactLeading: { Text("🐱") }
            compactTrailing: {
                if c.state.end != nil { clock(c.state).frame(width: 48) }
                else { Text(c.state.progress.filter { $0.isNumber }.map(String.init).joined(separator: "/")).foregroundColor(blue) }
            }
            minimal: { Image(systemName: "dumbbell.fill").foregroundColor(blue) }
        }
    }

    @ViewBuilder private func clock(_ s: S) -> some View {
        if let a = s.start, let b = s.end, a <= b {
            Text(timerInterval: a...b, countsDown: true).monospacedDigit().multilineTextAlignment(.trailing).foregroundColor(blue)
        }
    }

    private func bottom(_ s: S) -> some View {
        HStack(alignment: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                Text([s.progress, s.reps].filter { !$0.isEmpty }.joined(separator: " · ")).font(.subheadline.weight(.bold)).foregroundColor(blue)
                Text(s.next).font(.footnote).foregroundColor(.secondary).lineLimit(1)
            }
            Spacer()
            if #available(iOS 17.0, *) {
                Button(intent: DoneSetIntent()) { Text(s.button).font(.subheadline.bold()) }.tint(blue)
            }
        }
    }
}
