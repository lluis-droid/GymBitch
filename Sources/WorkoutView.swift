import SwiftUI
import Combine
struct WorkoutView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let day: Int
    @State private var page = 0
    @State private var setsDone: [String: Int] = [:]
    @State private var skipped: Set<String> = []
    @State private var weights: [String: Double] = [:]
    @State private var rest = 0
    @State private var toast: String?
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()

    private var items: [Ex] { routine[day].all }
    private func isDone(_ e: Ex) -> Bool { (setsDone[e.id] ?? 0) >= e.sets }
    private var doneCount: Int { items.filter { isDone($0) }.count }

    var body: some View {
        ZStack(alignment: .bottom) {
            DS.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                HStack {
                    Button { dismiss() } label: { Image(systemName: "xmark").font(.headline).frame(width: 44, height: 44).glass(Circle()) }.accessibilityLabel("Cerrar")
                    Spacer()
                    Text("\(page + 1) de \(items.count)").font(.subheadline.weight(.semibold)).foregroundColor(.secondary)
                    Spacer()
                    Color.clear.frame(width: 44, height: 44)
                }.padding(.horizontal, 20).padding(.top, 12)
                ProgressView(value: Double(page + 1), total: Double(items.count)).padding(.horizontal, 20).padding(.top, 10)
                    .animation(.spring(response: 0.5), value: page)
                TabView(selection: $page) {
                    ForEach(Array(items.enumerated()), id: \.element.id) { i, e in
                        exercisePage(e).tag(i)
                    }
                }.tabViewStyle(.page(indexDisplayMode: .never))
                HStack(spacing: DS.s2) {
                    Button { skipped.insert(items[page].id); next() } label: {
                        Text("Saltar").font(.headline).frame(width: 112, height: 56).glass(Capsule())
                    }.buttonStyle(PressStyle())
                    Button { next() } label: {
                        PrimaryLabel(title: page == items.count - 1 ? "Terminar día" : "Siguiente", icon: page == items.count - 1 ? "flag.checkered" : "arrow.right")
                    }.buttonStyle(PressStyle())
                }.padding(.horizontal, DS.s3).padding(.bottom, DS.s2)
            }
            if rest > 0 { restPill.padding(.bottom, 88).transition(.move(edge: .bottom).combined(with: .opacity)) }
            if let t = toast { Text(t).font(.headline).padding(.horizontal, 18).padding(.vertical, 12).glass(Capsule()).frame(maxHeight: .infinity, alignment: .top).padding(.top, 60).transition(.move(edge: .top).combined(with: .opacity)) }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: rest > 0)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: toast)
        .onReceive(tick) { _ in if rest > 0 { rest -= 1; if rest == 0 { haptic(.warning) } } }
        .onAppear { for e in items where e.kind == .main { weights[e.name] = store.last(e.name)?.kg ?? 0 } }
    }

    private var restPill: some View {
        HStack(spacing: 14) {
            Image(systemName: "timer")
            Text("Descanso \(rest / 60):\(String(format: "%02d", rest % 60))").monospacedDigit().font(.headline)
            Button("+15 s") { rest += 15 }
            Button("Saltar") { rest = 0 }
        }
        .padding(.horizontal, 20).padding(.vertical, 12)
        .glass(Capsule())
    }

    private func next() {
        if page < items.count - 1 { withAnimation { page += 1 } }
        else {
            store.finish(day: day, done: doneCount, total: items.count)
            haptic(.success); dismiss()
        }
    }

    private func exercisePage(_ e: Ex) -> some View {
        let done = setsDone[e.id] ?? 0
        let w = weights[e.name] ?? 0
        return ScrollView {
            VStack(spacing: DS.s3) {
                Text(e.kind == .warm ? "Calentamiento" : e.kind == .main ? "Entrenamiento" : "Cardio final")
                    .font(.subheadline.weight(.semibold)).foregroundColor(.secondary).padding(.top, DS.s3)
                Coach(mood: isDone(e) ? .feliz : .serio,
                      lines: isDone(e) ? ["¡Eso! Uno menos."] : done > 0 ? ["Buena. Respira y dale a la otra."] : ["Cuida la postura, yo vigilo.", "Despacio y bien hecho."],
                      size: 56)
                    .padding(.horizontal, DS.s3)
                ZStack {
                    Circle().stroke(Color.white.opacity(0.1), lineWidth: 8)
                    Circle().trim(from: 0, to: CGFloat(done) / CGFloat(e.sets))
                        .stroke(DS.accent, style: StrokeStyle(lineWidth: 8, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.6), value: done)
                    Circle().fill(isDone(e) ? Color.green : DS.accent).padding(16)
                    Image(systemName: isDone(e) ? "checkmark" : e.icon).font(.system(size: 56, weight: .bold)).foregroundColor(.white)
                }
                .frame(width: 160, height: 160)
                    .scaleEffect(page < items.count && items[page].id == e.id ? 1 : 0.7)
                    .animation(.spring(response: 0.5, dampingFraction: 0.6), value: page)
                Text(e.name).font(.system(size: 32, weight: .bold, design: .rounded)).multilineTextAlignment(.center)
                if !e.detail.isEmpty { Text(e.detail).font(.body).foregroundColor(.secondary).multilineTextAlignment(.center) }
                if !e.reps.isEmpty { Text(e.reps).font(.system(size: 46, weight: .heavy, design: .rounded)).foregroundColor(.primary) }
                if e.sets > 1 {
                    HStack(spacing: 10) {
                        ForEach(0..<e.sets, id: \.self) { i in
                            Capsule().fill(i < done ? DS.accent : Color.white.opacity(0.16)).frame(width: 40, height: 8)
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
                if let s = e.seconds { CountdownView(total: s) }
                Button { completeSet(e) } label: {
                    PrimaryLabel(title: isDone(e) ? "Hecho" : (e.sets > 1 ? "Serie \(done + 1) de \(e.sets)" : "Hecho"), icon: isDone(e) ? "checkmark.circle.fill" : "checkmark", tint: isDone(e) ? .green : DS.accent)
                }.buttonStyle(PressStyle()).padding(.horizontal, DS.s4)
                if !e.name.hasPrefix("Caminadora") {
                    Button { openHowTo(e.name) } label: { Label("Cómo se hace", systemImage: "play.circle") }
                }
            }.padding(.bottom, 30)
        }
    }

    private func completeSet(_ e: Ex) {
        guard !isDone(e) else { return }
        setsDone[e.id, default: 0] += 1
        haptic(.success)
        if e.kind == .main, let w = weights[e.name], w > 0, let up = store.saveWeight(e.name, w) {
            toast = "¡Subiste \(kgText(up)) kg!"
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { toast = nil }
        }
        if isDone(e) {
            rest = 0
            if page < items.count - 1 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { next() } }
        } else if e.kind == .main { rest = 60 }
    }
}

struct CountdownView: View {
    let total: Int
    @State private var left: Int
    @State private var running = false
    private let tick = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    init(total: Int) { self.total = total; _left = State(initialValue: total) }

    var body: some View {
        HStack(spacing: 18) {
            Text("\(left / 60):\(String(format: "%02d", left % 60))")
                .font(.system(size: 40, weight: .bold, design: .rounded)).monospacedDigit()
            Button { if left == 0 { left = total }; running.toggle() } label: {
                Image(systemName: running ? "pause.circle.fill" : "play.circle.fill").font(.system(size: 44))
            }
        }
        .onReceive(tick) { _ in
            guard running else { return }
            if left > 0 { left -= 1 }
            if left == 0 { running = false; haptic(.success) }
        }
    }
}

