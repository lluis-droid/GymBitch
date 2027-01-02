import SwiftUI

struct ProgresoView: View {
    @EnvironmentObject var store: Store
    @State private var showPast = false
    @State private var showOff = false
    @State private var grown = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    let m = store.weekCounts()
                    let thisW = m[ymd(weekStart(Date()))] ?? 0
                    HStack(spacing: 12) {
                        stat("flame.fill", .orange, "\(store.streak)", store.t(store.streak == 1 ? "streak1" : "streakN"))
                        stat("dumbbell.fill", .accentColor, "\(store.data.sessions.count)", store.t("stat.times"))
                        stat("calendar", .green, "\(thisW)/\(store.data.settings.goal)", store.t("stat.week"))
                    }
                    bars(m)
                    history
                    weightsCard
                    VStack(spacing: 0) {
                        actionRow("calendar.badge.plus", .accentColor, store.t("past")) { showPast = true }
                        Divider().padding(.leading, 52)
                        actionRow("moon.zzz.fill", .orange, store.t("off.set")) { showOff = true }
                        Divider().padding(.leading, 52)
                        actionRow("trash.fill", .red, store.t("undo")) { store.undoLast() }
                    }
                    .padding(.horizontal, 16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle(store.t("tab.progress"))
            .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.75)) { grown = true } }
        }
        .sheet(isPresented: $showPast) { PastSheet().environmentObject(store).themed(store) }
        .sheet(isPresented: $showOff) { OffSheet().environmentObject(store).themed(store) }
    }

    private func stat(_ icon: String, _ color: Color, _ big: String, _ small: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Image(systemName: icon).foregroundColor(color).font(.title3)
            Text(big).font(.system(size: 30, weight: .bold, design: .rounded))
            Text(small).font(.caption).foregroundColor(.secondary)
        }.card()
    }

    private func bars(_ m: [String: Int]) -> some View {
        let now = weekStart(Date())
        let goal = store.data.settings.goal
        return VStack(alignment: .leading, spacing: 12) {
            Text(store.t("bars")).font(.headline)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<8, id: \.self) { i in
                    let w = addDays(now, -7 * (7 - i))
                    let n = m[ymd(w)] ?? 0
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(n >= goal ? Color.accentColor : Color(.tertiarySystemFill))
                            .frame(height: grown ? max(6, CGFloat(n) * 24) : 6)
                        Text(dm(ymd(w))).font(.system(size: 10)).foregroundColor(.secondary)
                    }.frame(maxWidth: .infinity)
                }
            }.frame(height: 130, alignment: .bottom)
        }.card()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(store.t("history")).font(.headline)
            if store.data.sessions.isEmpty { Text(store.t("nohist")).foregroundColor(.secondary) }
            ForEach(Array(store.data.sessions.suffix(7).reversed())) { s in
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    VStack(alignment: .leading) {
                        Text("\(store.t("day")) \(s.day + 1)").font(.body.weight(.medium))
                        Text(store.t("d\(s.day)")).font(.footnote).foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(dm(s.date)).foregroundColor(.secondary)
                }
            }
        }.card()
    }

    @ViewBuilder private var weightsCard: some View {
        let names = store.data.weights.keys.sorted().filter { !(store.data.weights[$0] ?? []).isEmpty }
        if !names.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text(store.t("weights")).font(.headline)
                ForEach(names, id: \.self) { n in
                    let a = store.data.weights[n] ?? []
                    let diff = (a.last?.kg ?? 0) - (a.first?.kg ?? 0)
                    HStack {
                        Text(NAMES[n] == nil ? n : (store.data.settings.lang == .es ? n : (store.data.settings.lang == .en ? NAMES[n]!.0 : NAMES[n]!.1)))
                        Spacer()
                        Text("\(kgText(a.last?.kg ?? 0)) kg" + (diff > 0 ? " · +\(kgText(diff))" : "")).foregroundColor(.secondary)
                    }
                }
            }.card()
        }
    }

    private func actionRow(_ icon: String, _ color: Color, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).foregroundColor(.white).frame(width: 30, height: 30)
                    .background(color, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                Text(title).foregroundColor(.primary)
                Spacer()
                Image(systemName: "chevron.right").font(.footnote.bold()).foregroundColor(Color(.tertiaryLabel))
            }.padding(.vertical, 12)
        }
    }
}

struct PastSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var date = addDays(Date(), -1)
    @State private var day = 0
    var body: some View {
        NavigationStack {
            Form {
                Section(footer: Text(store.raw("pastHelp"))) {
                    DatePicker(store.raw("date"), selection: $date, in: ...Date(), displayedComponents: .date)
                    Picker(store.raw("day"), selection: $day) { ForEach(0..<4) { Text("\(store.raw("day")) \($0 + 1)").tag($0) } }
                }
            }
            .navigationTitle(store.raw("past"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(store.raw("cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(store.raw("save")) { store.finish(day: day, done: routine[day].all.count, total: routine[day].all.count, date: date); dismiss() }
                }
            }
            .onAppear { day = store.nextDay }
        }.presentationDetents([.medium])
    }
}

struct OffSheet: View {
    @EnvironmentObject var store: Store
    @Environment(\.dismiss) private var dismiss
    @State private var from = addDays(Date(), 1)
    @State private var to = addDays(Date(), 7)
    var body: some View {
        NavigationStack {
            Form {
                Section(footer: Text(store.raw("off.safe"))) {
                    DatePicker(store.raw("from"), selection: $from, displayedComponents: .date)
                    DatePicker(store.raw("to"), selection: $to, in: from..., displayedComponents: .date)
                }
            }
            .navigationTitle(store.raw("off.set"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(store.raw("cancel")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(store.raw("save")) { store.addOff(from, max(from, to)); dismiss() } }
            }
        }.presentationDetents([.medium])
    }
}
