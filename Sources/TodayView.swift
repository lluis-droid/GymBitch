import SwiftUI

struct WorkoutTarget: Identifiable { let id: Int }

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var target: WorkoutTarget?
    @State private var showOff = false
    private let letters = ["L", "M", "X", "J", "V", "S", "D"]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    Picker("Día", selection: Binding(get: { store.data.selected }, set: { store.data.selected = $0 })) {
                        ForEach(0..<4) { Text("Día \($0 + 1)").tag($0) }
                    }.pickerStyle(.segmented)
                    offCard
                    weekCard
                    streakCard
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Hoy")
        }
        .fullScreenCover(item: $target) { t in WorkoutView(day: t.id).environmentObject(store) }
        .sheet(isPresented: $showOff) { OffSheet().environmentObject(store) }
    }

    private var hero: some View {
        let d = routine[store.data.selected]
        return VStack(alignment: .leading, spacing: 6) {
            Text(store.data.selected == store.nextDay ? "Te toca hoy" : "Tu elección").font(.subheadline.weight(.semibold)).opacity(0.85)
            Text("Día \(d.id + 1)").font(.system(size: 44, weight: .bold, design: .rounded))
            Text(d.title).font(.title3.weight(.semibold))
            Text(d.subtitle).font(.subheadline).opacity(0.85)
            HStack {
                Label("\(d.all.count) ejercicios", systemImage: "list.bullet")
                Spacer()
                Button { haptic(.success); target = WorkoutTarget(id: d.id) } label: {
                    Label("Empezar", systemImage: "play.fill")
                        .font(.headline).foregroundColor(.blue)
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        .background(Color.white, in: Capsule())
                }
            }.padding(.top, 12).font(.subheadline.weight(.medium))
        }
        .foregroundColor(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [.blue, .indigo], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    @ViewBuilder private var offCard: some View {
        if let r = store.upcomingOff {
            let now = r.from <= ymd(Date())
            HStack(spacing: 12) {
                Image(systemName: "moon.fill").foregroundColor(.orange).font(.title2)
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
            Text("Esta semana").font(.headline)
            HStack {
                ForEach(0..<7) { i in
                    let k = ymd(addDays(start, i))
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().fill(dates.contains(k) ? Color.blue : Color(.tertiarySystemFill)).frame(width: 36, height: 36)
                            if dates.contains(k) { Image(systemName: "checkmark").font(.footnote.bold()).foregroundColor(.white) }
                            else if store.isOff(k) { Image(systemName: "moon.fill").font(.caption).foregroundColor(.orange) }
                            if k == ymd(Date()) && !dates.contains(k) { Circle().stroke(Color.blue, lineWidth: 2).frame(width: 36, height: 36) }
                        }
                        Text(letters[i]).font(.caption).foregroundColor(.secondary)
                    }.frame(maxWidth: .infinity)
                }
            }
        }.card()
    }

    private var streakCard: some View {
        HStack(spacing: 14) {
            Image(systemName: "flame.fill").font(.system(size: 34)).foregroundColor(.orange)
            VStack(alignment: .leading) {
                Text("\(store.streak)").font(.system(size: 34, weight: .bold, design: .rounded))
                Text(store.streak == 1 ? "semana de racha" : "semanas de racha").font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
        }.card()
    }
}
