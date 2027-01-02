import SwiftUI

struct WorkoutTarget: Identifiable { let id: Int }

struct TodayView: View {
    @EnvironmentObject var store: Store
    @State private var target: WorkoutTarget?
    @State private var showOff = false

    private var letters: [String] {
        switch store.data.settings.lang {
        case .es: return ["L", "M", "X", "J", "V", "S", "D"]
        case .en: return ["M", "T", "W", "T", "F", "S", "S"]
        case .pt: return ["S", "T", "Q", "Q", "S", "S", "D"]
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    hero
                    Picker("", selection: Binding(get: { store.data.selected }, set: { store.data.selected = $0 })) {
                        ForEach(0..<4) { Text("\(store.t("day")) \($0 + 1)").tag($0) }
                    }.pickerStyle(.segmented)
                    wordCard
                    offCard
                    weekCard
                    streakCard
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(store.t("tab.today"))
        }
        .fullScreenCover(item: $target) { t in WorkoutView(day: t.id).environmentObject(store).themed(store) }
        .sheet(isPresented: $showOff) { OffSheet().environmentObject(store).themed(store) }
    }

    private var hero: some View {
        let d = routine[store.data.selected]
        return VStack(alignment: .leading, spacing: 6) {
            Text(store.data.selected == store.nextDay ? store.t("today.now") : store.t("today.choice")).font(.subheadline.weight(.semibold)).opacity(0.85)
            Text("\(store.t("day")) \(d.id + 1)").font(.system(size: 44, weight: .bold, design: .rounded))
            Text(store.t("d\(d.id)")).font(.title3.weight(.semibold))
            HStack {
                Label("\(d.all.count) \(store.t("exercises"))", systemImage: "list.bullet").font(.subheadline.weight(.medium))
                Spacer()
                Button { haptic(.success); target = WorkoutTarget(id: d.id) } label: {
                    Label(store.t("start"), systemImage: "play.fill")
                        .font(.headline).foregroundColor(store.data.settings.accent.color)
                        .padding(.horizontal, 20).padding(.vertical, 12)
                        .background(Color.white, in: Capsule())
                }
            }.padding(.top, 12)
        }
        .foregroundColor(.white)
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [store.data.settings.accent.color, store.data.settings.accent.color.opacity(0.6)], startPoint: .topLeading, endPoint: .bottomTrailing), in: RoundedRectangle(cornerRadius: 28, style: .continuous))
    }

    @ViewBuilder private var wordCard: some View {
        if let w = store.wordOfDay {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.raw("wotd")).font(.caption.weight(.semibold)).foregroundColor(.secondary)
                    Text(w.0).font(.title2.bold())
                    Text(w.1).foregroundColor(.secondary)
                }
                Spacer()
                Image(systemName: "character.book.closed.fill").font(.title).foregroundColor(.accentColor)
            }.card()
        }
    }

    @ViewBuilder private var offCard: some View {
        if let r = store.upcomingOff {
            let now = r.from <= ymd(Date())
            HStack(spacing: 12) {
                Image(systemName: "moon.fill").foregroundColor(.orange).font(.title2)
                VStack(alignment: .leading, spacing: 2) {
                    Text(now ? store.tf("off.until", dm(r.to)) : store.tf("off.range", dm(r.from), dm(r.to))).font(.headline)
                    Text(store.t("off.safe")).font(.footnote).foregroundColor(.secondary)
                }
                Spacer()
                Button(store.t("end")) { store.endOff() }.buttonStyle(.bordered)
            }.card()
        } else {
            Button { showOff = true } label: { Label(store.t("off.set"), systemImage: "moon.zzz") }
                .frame(maxWidth: .infinity, alignment: .leading).padding(.horizontal, 4)
        }
    }

    private var weekCard: some View {
        let start = weekStart(Date())
        let dates = Set(store.data.sessions.map { $0.date })
        return VStack(alignment: .leading, spacing: 14) {
            Text(store.t("thisweek")).font(.headline)
            HStack {
                ForEach(0..<7) { i in
                    let k = ymd(addDays(start, i))
                    VStack(spacing: 6) {
                        ZStack {
                            Circle().fill(dates.contains(k) ? Color.accentColor : Color(.tertiarySystemFill)).frame(width: 36, height: 36)
                            if dates.contains(k) { Image(systemName: "checkmark").font(.footnote.bold()).foregroundColor(.white) }
                            else if store.isOff(k) { Image(systemName: "moon.fill").font(.caption).foregroundColor(.orange) }
                            if k == ymd(Date()) && !dates.contains(k) { Circle().stroke(Color.accentColor, lineWidth: 2).frame(width: 36, height: 36) }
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
                Text(store.t(store.streak == 1 ? "streak1" : "streakN")).font(.subheadline).foregroundColor(.secondary)
            }
            Spacer()
        }.card()
    }
}
