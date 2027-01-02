import SwiftUI

struct TimerRing: View {
    @ObservedObject var model: TimerModel
    let id: String
    let total: Int
    let onStart: () -> Void
    var body: some View {
        let active = model.kind == .exercise(id)
        let left = active ? model.remaining : Double(total)
        Button { if active { model.cancel() } else { onStart() } } label: {
            ZStack {
                Circle().stroke(Color(.tertiarySystemFill), lineWidth: 12)
                Circle().trim(from: 0, to: active ? CGFloat(left / Double(total)) : 1)
                    .stroke(Color.accentColor, style: StrokeStyle(lineWidth: 12, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                    .animation(.linear(duration: 0.2), value: left)
                VStack(spacing: 4) {
                    Text(clock(Int(ceil(left)))).font(.system(size: 46, weight: .bold, design: .rounded)).monospacedDigit()
                    Image(systemName: active ? "stop.fill" : "play.fill").foregroundColor(.accentColor)
                }
            }.frame(width: 190, height: 190)
        }.buttonStyle(.plain)
    }
}

struct WorkoutView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @StateObject private var timer = TimerModel()
    let day: Int
    @State private var page = 0
    @State private var setsDone: [String: Int] = [:]
    @State private var skipped: Set<String> = []
    @State private var weights: [String: Double] = [:]
    @State private var toast: String?

    private var items: [Ex] { routine[day].all }
    private var cfg: Settings { store.data.settings }
    private func isDone(_ e: Ex) -> Bool { (setsDone[e.id] ?? 0) >= e.sets }
    private var doneCount: Int { items.filter { isDone($0) }.count }

    var body: some View {
        ZStack {
            Color(.systemBackground).ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                ProgressView(value: Double(page + 1), total: Double(items.count)).padding(.horizontal, 20).padding(.top, 8)
                TabView(selection: $page) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, e in exercisePage(e).tag(i) }
                }.tabViewStyle(.page(indexDisplayMode: .never))
                if timer.kind == .rest { restBar.transition(.move(edge: .bottom).combined(with: .opacity)) }
                primaryButton
            }
            if let t = toast {
                Text(t).font(.headline).padding(.horizontal, 18).padding(.vertical, 12)
                    .background(.ultraThinMaterial, in: Capsule())
                    .frame(maxHeight: .infinity, alignment: .top).padding(.top, 60)
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: timer.kind == .rest)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: toast)
        .onAppear {
            for e in items where e.kind == .main { weights[e.name] = store.last(e.name)?.kg ?? 0 }
            timer.onFinish = { k in handleFinish(k) }
            live(start: true)
        }
        .onChange(of: page) { _ in live() }
    }

    private var topBar: some View {
        HStack {
            Button { timer.cancel(); LiveManager.shared.end(); dismiss() } label: {
                Image(systemName: "xmark.circle.fill").font(.title2).foregroundColor(.secondary)
            }
            Spacer()
            Text(store.tf("nOf", page + 1, items.count)).font(.subheadline.weight(.semibold)).foregroundColor(.secondary)
            Spacer()
            Menu {
                Button { skip() } label: { Label(store.t("skip"), systemImage: "forward.end") }
                Button { openHowTo(items[page].name) } label: { Label(store.t("howto"), systemImage: "play.circle") }
            } label: { Image(systemName: "ellipsis.circle.fill").font(.title2).foregroundColor(.secondary) }
        }.padding(.horizontal, 20).padding(.top, 12)
    }

    private var restBar: some View {
        HStack(spacing: 16) {
            Image(systemName: "timer")
            Text("\(store.t("rest")) \(clock(Int(ceil(timer.remaining))))").font(.headline).monospacedDigit()
            Spacer()
            Button("+15 s") { startRest(Int(ceil(timer.remaining)) + 15) }
            Button { timer.cancel(); live() } label: { Image(systemName: "forward.fill") }
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .background(.regularMaterial, in: Capsule())
        .padding(.horizontal, 20).padding(.bottom, 10)
    }

    private var primaryButton: some View {
        let e = items[page]
        let last = page == items.count - 1
        let label: String = isDone(e) ? store.t(last ? "finish" : "next")
            : (e.sets > 1 ? store.tf("setOf", (setsDone[e.id] ?? 0) + 1, e.sets) : store.t("done"))
        return Button { primaryTap() } label: {
            Text(label).font(.title3.weight(.semibold)).frame(maxWidth: .infinity).padding(.vertical, 16)
                .background(isDone(e) ? Color.green : Color.accentColor, in: Capsule()).foregroundColor(.white)
        }.padding(.horizontal, 24).padding(.bottom, 16)
    }

    private func exercisePage(_ e: Ex) -> some View {
        let done = setsDone[e.id] ?? 0
        let w = weights[e.name] ?? 0
        return ScrollView {
            VStack(spacing: 20) {
                Text(store.t(e.kind == .warm ? "warm" : e.kind == .main ? "train" : "cardio"))
                    .font(.subheadline.weight(.semibold)).foregroundColor(.secondary).padding(.top, 24)
                Text(store.name(e)).font(.system(size: 32, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
                if let h = store.hint(e) { Text(h).font(.title3).foregroundColor(.accentColor).multilineTextAlignment(.center) }
                if !e.detail.isEmpty { Text(e.detail).font(.body).foregroundColor(.secondary).multilineTextAlignment(.center) }
                if !e.reps.isEmpty { Text(e.reps).font(.system(size: 44, weight: .heavy, design: .rounded)).foregroundColor(.accentColor) }
                if e.sets > 1 {
                    HStack(spacing: 10) {
                        ForEach(0..<e.sets, id: \.self) { i in
                            Circle().fill(i < done ? Color.green : Color(.tertiarySystemFill)).frame(width: 18, height: 18)
                                .animation(.spring(), value: done)
                        }
                    }
                }
                if e.kind == .main {
                    HStack(spacing: 22) {
                        Button { weights[e.name] = max(0, w - 1) } label: { Image(systemName: "minus.circle.fill").font(.system(size: 38)) }
                        VStack(spacing: 0) {
                            Text(w > 0 ? kgText(w) : "—").font(.system(size: 44, weight: .bold, design: .rounded)).monospacedDigit()
                            Text("kg").font(.footnote).foregroundColor(.secondary)
                        }.frame(minWidth: 90)
                        Button { weights[e.name] = w + 1 } label: { Image(systemName: "plus.circle.fill").font(.system(size: 38)) }
                    }
                }
                if let s = e.seconds { TimerRing(model: timer, id: e.id, total: s) { startExercise(e, s) } }
            }.padding(.bottom, 30)
        }
    }

    // MARK: acciones
    private func primaryTap() {
        let e = items[page]
        if isDone(e) { next(); return }
        if timer.kind == .exercise(e.id) { timer.cancel() }
        completeSet(e)
    }

    private func next() {
        if page < items.count - 1 { withAnimation { page += 1 } }
        else {
            timer.cancel(); LiveManager.shared.end()
            store.finish(day: day, done: doneCount, total: items.count)
            haptic(.success); dismiss()
        }
    }

    private func skip() {
        skipped.insert(items[page].id)
        timer.cancel()
        next()
    }

    private func startExercise(_ e: Ex, _ secs: Int) {
        timer.start(.exercise(e.id), seconds: secs, settings: cfg, note: store.name(e) + " ✓")
        live()
    }

    private func startRest(_ secs: Int) {
        timer.start(.rest, seconds: secs, settings: cfg, note: store.raw("rest") + " ✓")
        live()
    }

    private func handleFinish(_ k: TimerModel.Kind) {
        switch k {
        case .exercise(let id): if let e = items.first(where: { $0.id == id }) { completeSet(e) }
        case .rest: live()
        }
    }

    private func completeSet(_ e: Ex) {
        guard !isDone(e) else { return }
        setsDone[e.id, default: 0] += 1
        haptic(.success)
        if e.kind == .main, let w = weights[e.name], w > 0, let up = store.saveWeight(e.name, w) {
            toast = store.tf("raised", kgText(up))
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { toast = nil }
        }
        if isDone(e) {
            if timer.kind == .rest { timer.cancel() }
            if page < items.count - 1 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { next() } }
        } else if e.kind == .main {
            startRest(cfg.rest)
        }
        live()
    }

    private func live(start: Bool = false) {
        let e = items[min(page, items.count - 1)]
        let resting = timer.kind == .rest
        let detail = e.sets > 1 ? store.tf("setOf", min((setsDone[e.id] ?? 0) + 1, e.sets), e.sets) : e.reps
        let phase = resting ? store.raw("rest") : store.raw(e.kind == .warm ? "warm" : e.kind == .main ? "train" : "cardio")
        let st = WorkoutAttributes.ContentState(title: store.name(e), detail: detail, phase: phase,
                                                end: timer.kind == nil ? nil : timer.end, step: "\(page + 1)/\(items.count)")
        if start { LiveManager.shared.start(dayTitle: store.raw("d\(day)"), state: st) } else { LiveManager.shared.update(st) }
    }
}
