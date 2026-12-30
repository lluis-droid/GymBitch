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
                        stat("flame.fill", .orange, "\(store.streak)", "semanas de racha")
                        stat("dumbbell.fill", .blue, "\(store.data.sessions.count)", "veces que has ido")
                        stat("calendar", .green, "\(thisW)/4", "esta semana")
                    }
                    bars(m)
                    history
                    weightsCard
                    VStack(spacing: 0) {
                        actionRow("calendar.badge.plus", .blue, "Registrar un día que olvidé") { showPast = true }
                        Divider().padding(.leading, 52)
                        actionRow("moon.zzz.fill", .orange, "Programar descanso") { showOff = true }
                        Divider().padding(.leading, 52)
                        actionRow("trash.fill", .red, "Borrar la última sesión") { store.undoLast() }
                    }
                    .padding(.horizontal, 16)
                    .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                }.padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Progreso")
            .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.75)) { grown = true } }
        }
        .sheet(isPresented: $showPast) { PastSheet().environmentObject(store) }
        .sheet(isPresented: $showOff) { OffSheet().environmentObject(store) }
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
        return VStack(alignment: .leading, spacing: 12) {
            Text("Últimas 8 semanas").font(.headline)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<8, id: \.self) { i in
                    let w = addDays(now, -7 * (7 - i))
                    let n = m[ymd(w)] ?? 0
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(n >= 3 ? Color.blue : Color(.tertiarySystemFill))
                            .frame(height: grown ? max(6, CGFloat(n) * 24) : 6)
                        Text(dm(ymd(w))).font(.system(size: 10)).foregroundColor(.secondary)
                    }.frame(maxWidth: .infinity)
                }
            }.frame(height: 130, alignment: .bottom)
        }.card()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Historial").font(.headline)
            if store.data.sessions.isEmpty { Text("Aún no hay sesiones. Empieza desde Hoy.").foregroundColor(.secondary) }
            ForEach(Array(store.data.sessions.suffix(7).reversed())) { s in
                HStack {
                    Image(systemName: "checkmark.circle.fill").foregroundColor(.green)
                    VStack(alignment: .leading) {
                        Text("Día \(s.day + 1)").font(.body.weight(.medium))
                        Text(routine[s.day].title).font(.footnote).foregroundColor(.secondary)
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
                Text("Tus pesos").font(.headline)
                ForEach(names, id: \.self) { n in
                    let a = store.data.weights[n] ?? []
                    let diff = (a.last?.kg ?? 0) - (a.first?.kg ?? 0)
                    HStack {
                        Text(n)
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
                Section(footer: Text("Para un entrenamiento que sí hiciste pero se te olvidó terminar.")) {
                    DatePicker("Fecha", selection: $date, in: ...Date(), displayedComponents: .date)
                    Picker("Día de la rutina", selection: $day) { ForEach(0..<4) { Text("Día \($0 + 1)").tag($0) } }
                }
            }
            .navigationTitle("Registrar un día")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Guardar") { store.finish(day: day, done: routine[day].all.count, total: routine[day].all.count, date: date); dismiss() }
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
                Section(footer: Text("Tu racha no se rompe las semanas de descanso.")) {
                    DatePicker("Desde", selection: $from, displayedComponents: .date)
                    DatePicker("Hasta", selection: $to, in: from..., displayedComponents: .date)
                }
            }
            .navigationTitle("Programar descanso")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancelar") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button("Programar") { store.addOff(from, max(from, to)); dismiss() } }
            }
        }.presentationDetents([.medium])
    }
}
