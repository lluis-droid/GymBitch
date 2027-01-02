import ActivityKit
import WidgetKit
import SwiftUI

@main
struct MiRutinaWidgets: WidgetBundle {
    var body: some Widget { WorkoutLiveActivity() }
}

struct CountdownText: View {
    let end: Date?
    let fallback: String
    var body: some View {
        if let end = end {
            let now = Date()
            Text(timerInterval: now...max(end, now), countsDown: true).monospacedDigit()
        } else {
            Text(fallback).monospacedDigit()
        }
    }
}

struct WorkoutLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WorkoutAttributes.self) { context in
            HStack(spacing: 14) {
                Image(systemName: "figure.strengthtraining.traditional").font(.title).foregroundColor(.blue)
                VStack(alignment: .leading, spacing: 2) {
                    Text(context.state.phase).font(.caption).foregroundColor(.secondary)
                    Text(context.state.title).font(.headline).lineLimit(1)
                    Text(context.state.detail).font(.subheadline).foregroundColor(.secondary)
                }
                Spacer()
                CountdownText(end: context.state.end, fallback: context.state.step)
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundColor(.blue)
                    .frame(width: 100, alignment: .trailing)
            }
            .padding(16)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "dumbbell.fill").font(.title2).foregroundColor(.blue)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    CountdownText(end: context.state.end, fallback: context.state.step)
                        .font(.system(size: 30, weight: .bold, design: .rounded)).foregroundColor(.blue)
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.state.title).font(.headline).lineLimit(1)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("\(context.state.phase) · \(context.state.detail) · \(context.state.step)")
                        .font(.subheadline).foregroundColor(.secondary)
                }
            } compactLeading: {
                Image(systemName: "dumbbell.fill").foregroundColor(.blue)
            } compactTrailing: {
                CountdownText(end: context.state.end, fallback: context.state.step).frame(width: 48)
            } minimal: {
                Image(systemName: "dumbbell.fill").foregroundColor(.blue)
            }
        }
    }
}
