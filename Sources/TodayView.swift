import SwiftUI

struct WorkoutTarget: Identifiable { let id: Int }

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var target: WorkoutTarget?
    @State private var showOff = false
    @Namespace private var dayNS
    private let letters = ["L", "M", "X", "J", "V", "S", "D"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: DS.s3) {
                    coach.appear(0)
                    hero.appear(0)
                    dayPicker.appear(1)
                    preview.appear(2)
                    weekCard.appear(3)
                    streakCard.appear(4)
                    offCard
                }.padding(DS.s2)
            }
            .background(DS.bg.ignoresSafeArea())
            .navigationTitle("Hoy")
        }
        .fullScreenCover(item: $target) { t in WorkoutView(day: t.id).environmentObject(store) }
        .sheet(isPresented: $showOff) { OffSheet().environmentObject(store) }
    }

    private var coach: some View {
        let today = ymd(Date())
        let done = store.data.sessions.contains { $0.date == today }
        if store.isOff(today) {
            return Coach(mood: .dormido, lines: ["Zzz… estás en descanso. Yo también.", "Descansar también es parte del plan."])
        }
        if done {
            return Coach(mood: .feliz, lines: ["¡Hoy sí cumpliste! Ronroneo de orgullo.", "Listo por hoy. A tomar agüita."])
        }
        return Coach(mood: .serio, lines: ["¿Y entonces? Las pesas no se levantan solas.", "Miau. Te estoy esperando.", "Empieza suave, pero empieza."])
    }

    private var hero: some View {
        let d = routine[store.data.selected]
        return Hero(icon: DS.dayIcons[d.id]) {
            Text(store.data.selected == store.nextDay ? "Te toca hoy" : "Tu elección").font(.subheadline.weight(.semibold))
            Text(d.displayTitle).font(.largeTitle.bold())
            Text(d.subtitle).font(.subheadline).opacity(0.85)
            HStack {
                Stat(value: "\(d.all.count)", label: "ejercicios")
                Stat(value: "\(d.main.reduce(0) { $0 + $1.sets })", label: "series")
                Stat(value: "Día \(d.id + 1)", label: "de 4")
            }.padding(.vertical, DS.s1)
            Button { haptic(.success); target = WorkoutTarget(id: d.id) } label: {
                PrimaryLabel(title: "Empezar", icon: "play.fill", tint: .white, text: DS.accent)
            }.buttonStyle(PressStyle())
        }
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: DS.s1) {
            Text("Lo de hoy").font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: DS.s1) {
                    ForEach(routine[store.data.selected].main) { e in
                        VStack(alignment: .leading, spacing: DS.s1) {
                            IconTile(icon: e.icon)
                            Text(e.name).font(.subheadline.weight(.semibold)).lineLimit(2)
                            Spacer(minLength: 0)
                            Text(e.reps).font(.footnote.weight(.semibold)).foregroundColor(DS.accent)
                        }
                        .frame(width: 112, height: 128, alignment: .topLeading)
                        .card()
                        .frame(width: 144)
                    }
                }
            }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }

    private var dayPicker: some View {
        HStack(spacing: DS.s1) {
            ForEach(0..<4) { i in
                let on = store.data.selected == i
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.75)) { store.data.selected = i }
                } label: {
                    VStack(spacing: DS.s1) {
                        Image(systemName: DS.dayIcons[i]).font(.title3)
                        Text("Día \(i + 1)").font(.caption.weight(.semibold))
                    }
                    .foregroundColor(on ? .white : .primary)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .background {
                        if on { RoundedRectangle(cornerRadius: 16, style: .continuous).fill(DS.accent).matchedGeometryEffect(id: "day", in: dayNS) }
                    }
                }.buttonStyle(PressStyle())
            }
        }
        .padding(DS.s1)
        .background(DS.surface, in: RoundedRectangle(cornerRadius: DS.radius + 8, style: .continuous))
    }

    @ViewBuilder private var offCard: some View {
        if let r = store.upcomingOff {
            let now = r.from <= ymd(Date())
            HStack(spacing: 12) {
                Image(systemName: "moon.fill").foregroundColor(DS.accent).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(now ? "Descanso hasta el \(dm(r.to))" : "Descanso del \(dm(r.from)) al \(dm(r.to))").font(.headline)
                    Text("Tu racha no se rompe.").font(.footnote).foregroundColor(.secondary)
                }
                Spacer()
                Button(now ? "Terminar" : "Cancelar") { store.endOff() }.buttonStyle(.bordered)
            }.card()
        } else {
            Button { showOff = true } label: { Label("Programar descanso", systemImage: "moon.zzz") }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
        }
    }

    private var weekCard: some View {
        let start = weekStart(Date())
        let dates = Set(store.data.sessions.map { $0.date })
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Esta semana").font(.headline)
                Spacer()
                Text("\(store.weekCounts()[ymd(start)] ?? 0) de 4").font(.subheadline.weight(.semibold)).foregroundColor(DS.accent)
            }
            HStack {
                ForEach(0..<7) { i in
                    let k = ymd(addDays(start, i))
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().fill(dates.contains(k) ? DS.accent : Color.white.opacity(0.12)).frame(width: 36, height: 36)
                            if dates.contains(k) { Image(systemName: "checkmark").font(.footnote.bold()).foregroundColor(.white) }
                            else if store.isOff(k) { Image(systemName: "moon.fill").font(.caption).foregroundColor(DS.accent) }
                            if k == ymd(Date()) && !dates.contains(k) { Circle().stroke(DS.accent, lineWidth: 2).frame(width: 36, height: 36) }
                        }
                        Text(letters[i]).font(.caption).foregroundColor(.secondary)
                    }.frame(maxWidth: .infinity)
                }
            }
        }.card()
    }

    private var streakCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "flame.fill").font(.system(size: 34)).foregroundColor(DS.accent)
            VStack(alignment: .leading) {
                Text("\(store.streak)").font(.system(size: 34, weight: .bold, design: .rounded))
                Text(store.streak == 1 ? "semana de racha" : "semanas de racha").font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
        }.card()
    }
}
