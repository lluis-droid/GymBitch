import SwiftUI

struct WorkoutView: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    let day: Int
    @State private var page = 0
    @State private var setsDone: [String: Int] = [:]
    @State private var skipped: Set<String> = []
    @State private var weights: [String: Double] = [:]
    @StateObject private var clock = Clock()
    @State private var toast: String?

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
                    Text(T("%@ de %@", "\(page + 1)", "\(items.count)")).font(.subheadline.weight(.semibold)).foregroundColor(.secondary)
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
                bottomBar
            }
            if clock.running && clock.owner == nil { restPill.padding(.bottom, 128).transition(.move(edge: .bottom).combined(with: .opacity)) }
            if let t = toast { Text(t).font(.headline).padding(.horizontal, 18).padding(.vertical, 12).glass(Capsule()).frame(maxHeight: .infinity, alignment: .top).padding(.top, 60).transition(.move(edge: .top).combined(with: .opacity)) }
        }
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: clock.running)
        .animation(.spring(response: 0.45, dampingFraction: 0.85), value: toast)
        .onDisappear { clock.stop(); Live.finish() }
        .onAppear { publish() }
        .onChange(of: page) { _ in publish() }
        .onChange(of: setsDone) { _ in publish() }
        .onReceive(NotificationCenter.default.publisher(for: .doneSet)) { _ in
            let e = items[page]
            if isDone(e) { next() }
            else if clock.running && clock.owner == e.id { clock.stop(); completeSet(e) }
            else if let s = e.seconds { clock.begin(s, title: e.name, prep: 3, owner: e.id) }
            else { completeSet(e) }
        }
        .onAppear { clock.onEnd = { id in if let e = items.first(where: { $0.id == id }) { completeSet(e) } }; for e in items where e.kind == .main { weights[e.name] = store.last(e.name)?.kg ?? 0 } }
    }

    // Lo que se ve en la pantalla bloqueada
    private func publish() {
        let e = items[page]
        let done = setsDone[e.id] ?? 0
        let set = e.sets > 1 ? T("Serie %@ de %@", "\(min(done + 1, e.sets))", "\(e.sets)") : T("%@ de %@", "\(page + 1)", "\(items.count)")
        let following = page + 1 < items.count ? L("Sigue: ", "Next: ", "Depois: ") + items[page + 1].name : L("Último ejercicio", "Last exercise", "Último exercício")
        let button = isDone(e) ? L("Siguiente", "Next", "Próximo") : e.seconds != nil ? L("Empezar", "Start", "Começar") : L("Hecho", "Done", "Feito")
        Live.show(exercise: e.name, progress: set, reps: e.reps, next: following, button: button)
    }

    private var restPill: some View {
        HStack(spacing: DS.s2) {
            Text(T("Descanso %@", mmss(clock.left))).monospacedDigit().font(.title3.bold())
            Button("+15 s") { clock.add(15) }
            Button(T("Saltar")) { clock.stop() }
        }
        .padding(.horizontal, DS.s3).padding(.vertical, DS.s2)
        .glass(Capsule())
    }

    private func mmss(_ s: Int) -> String { String(format: "%d:%02d", s / 60, s % 60) }

    // Un único botón principal: cambia según el momento
    private var bottomBar: some View {
        let e = items[page]
        let done = setsDone[e.id] ?? 0
        let timing = clock.running && clock.owner == e.id
        let last = page == items.count - 1
        let title: String
        let icon: String
        if isDone(e) { title = last ? T("Terminar día") : T("Siguiente ejercicio"); icon = last ? "flag.checkered" : "arrow.right" }
        else if timing { title = T("Terminar ya"); icon = "stop.fill" }
        else if e.seconds != nil { title = T("Empezar tiempo"); icon = "play.fill" }
        else if e.sets > 1 { title = T("Terminé la serie %@ de %@", "\(done + 1)", "\(e.sets)"); icon = "checkmark" }
        else { title = T("Hecho"); icon = "checkmark" }
        return VStack(spacing: DS.s1) {
            Button {
                if isDone(e) { next() }
                else if timing { clock.stop(); completeSet(e) }
                else if let s = e.seconds { clock.begin(s, title: e.name, prep: 3, owner: e.id) }
                else { completeSet(e) }
            } label: { PrimaryLabel(title: title, icon: icon, tint: isDone(e) ? .green : DS.accent) }
                .buttonStyle(PressStyle())
            Button(last ? T("Saltar y terminar") : T("Saltar ejercicio")) { clock.stop(); skipped.insert(e.id); next() }
                .font(.subheadline).foregroundColor(.secondary).frame(minHeight: 32)
                .opacity(isDone(e) ? 0 : 1).disabled(isDone(e))
        }.padding(.horizontal, DS.s3).padding(.bottom, DS.s1)
    }

    private func next() {
        if page < items.count - 1 { withAnimation { page += 1 } }
        else {
            store.finish(day: day, done: doneCount, total: items.count)
            Notis.shared.plan(store)
            haptic(.success); dismiss()
        }
    }

    private func exercisePage(_ e: Ex) -> some View {
        let done = setsDone[e.id] ?? 0
        let w = weights[e.name] ?? 0
        return ScrollView {
            VStack(spacing: DS.s3) {
                Text(e.kind == .warm ? T("Calentamiento") : e.kind == .main ? T("Entrenamiento") : T("Cardio final"))
                    .font(.subheadline.weight(.semibold)).foregroundColor(.secondary).padding(.top, DS.s3)
                Coach(mood: isDone(e) ? .feliz : .serio,
                      lines: isDone(e) ? [T("¡Eso! Uno menos.")] : done > 0 ? [T("Buena. Respira y dale a la otra.")] : [T("Cuida la postura, yo vigilo."), T("Despacio y bien hecho.")],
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
                if let s = e.seconds {
                    let mine = clock.running && clock.owner == e.id
                    Text(mine && clock.prep > 0 ? "\(clock.prep)" : mmss(mine ? clock.left : s))
                        .font(.system(size: 72, weight: .bold, design: .rounded)).monospacedDigit()
                        .foregroundColor(mine && clock.prep > 0 ? DS.accent : .primary)
                }
                if !e.name.hasPrefix("Caminadora") {
                    Button { openHowTo(e.name) } label: { Label(T("Cómo se hace"), systemImage: "play.circle") }
                }
            }.padding(.bottom, 30)
        }
    }

    private func completeSet(_ e: Ex) {
        guard !isDone(e) else { return }
        setsDone[e.id, default: 0] += 1
        haptic(.success)
        if e.kind == .main, let w = weights[e.name], w > 0, let up = store.saveWeight(e.name, w) {
            toast = T("¡Subiste %@ kg!", kgText(up))
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.2) { toast = nil }
        }
        if isDone(e) {
            clock.stop()
            if page < items.count - 1 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { next() } }
        } else if e.kind == .main { clock.begin(Prefs.rest, title: T("Descanso")) }
    }
}

