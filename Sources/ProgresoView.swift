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
                    Coach(mood: store.streak > 0 ? .feliz : .serio, lines: store.streak > 0 ? [T("¡Esa racha va linda! No me la dañes."), T("Así me gusta, constancia.")] : [T("La racha empieza con un día. Uno."), T("Cero por ahora. Tiene arreglo.")])
                    Hero(icon: "flame.fill") {
                        Text("\(store.streak)").font(.system(size: 64, weight: .bold, design: .rounded))
                        Text(store.streak == 1 ? T("semana de racha") : T("semanas de racha")).font(.headline)
                        HStack {
                            Stat(value: "\(store.data.sessions.count)", label: T("veces que has ido"))
                            Stat(value: "\(thisW)/4", label: T("esta semana"))
                        }.padding(.top, DS.s2)
                    }.appear(0)
                    bars(m).appear(1)
                    CatCard(streak: store.streak)
                    history.appear(2)
                    WeightChart()
                    VStack(spacing: 0) {
                        actionRow("calendar.badge.plus", DS.accent, T("Registrar un día que olvidé")) { showPast = true }
                        Divider().padding(.leading, 52)
                        actionRow("moon.zzz.fill", DS.accent, T("Programar descanso")) { showOff = true }
                        Divider().padding(.leading, 52)
                        actionRow("trash.fill", .red, T("Borrar la última sesión")) { store.undoLast() }
                    }
                    .padding(.horizontal, 16)
                    .background(DS.surface, in: RoundedRectangle(cornerRadius: DS.radius, style: .continuous))
                }.padding()
            }
            .background(DS.bg.ignoresSafeArea())
            .navigationTitle(T("Progreso"))
            .onAppear { withAnimation(.spring(response: 0.8, dampingFraction: 0.75)) { grown = true } }
        }
        .sheet(isPresented: $showPast) { PastSheet().environmentObject(store) }
        .sheet(isPresented: $showOff) { OffSheet().environmentObject(store) }
    }

    private func bars(_ m: [String: Int]) -> some View {
        let now = weekStart(Date())
        return VStack(alignment: .leading, spacing: 12) {
            Text(T("Últimas 8 semanas")).font(.headline)
            HStack(alignment: .bottom, spacing: 8) {
                ForEach(0..<8, id: \.self) { i in
                    let w = addDays(now, -7 * (7 - i))
                    let n = m[ymd(w)] ?? 0
                    VStack(spacing: 6) {
                        Text(n > 0 ? "\(n)" : " ").font(.caption.bold()).foregroundColor(DS.accent)
                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(n >= 3 ? DS.accent : Color.white.opacity(0.16))
                            .frame(height: grown ? max(6, CGFloat(n) * 24) : 6)
                        Text(dm(ymd(w))).font(.system(size: 10)).foregroundColor(.secondary)
                    }.frame(maxWidth: .infinity)
                }
            }.frame(height: 160, alignment: .bottom)
        }.card()
    }

    private var history: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(T("Historial")).font(.headline)
            if store.data.sessions.isEmpty { Text(T("Aún no hay sesiones. Empieza desde Hoy.")).foregroundColor(.secondary) }
            ForEach(Array(store.data.sessions.suffix(7).reversed())) { s in
                HStack {
                    IconTile(icon: DS.dayIcons[s.day])
                    VStack(alignment: .leading) {
                        Text(T("Día %@", "\(s.day + 1)")).font(.body.weight(.medium))
                        Text(routine[s.day].displayTitle).font(.footnote).foregroundColor(.secondary)
                    }
                    Spacer()
                    Text(dm(s.date)).foregroundColor(.secondary)
                }
            }
        }.card()
    }

    private func actionRow(_ icon: String, _ color: Color, _ title: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon).foregroundColor(.white).frame(width: 30, height: 30)
                    .background(color == .red ? Color.red : Color(.tertiarySystemFill), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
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
                Section(footer: Text(T("Para un entrenamiento que sí hiciste pero se te olvidó terminar."))) {
                    DatePicker(T("Fecha"), selection: $date, in: ...Date(), displayedComponents: .date)
                    Picker(T("Día de la rutina"), selection: $day) { ForEach(0..<4) { Text(T("Día %@", "\($0 + 1)")).tag($0) } }
                }
            }
            .navigationTitle(T("Registrar un día"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(T("Cancelar")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button(T("Guardar")) { store.finish(day: day, done: routine[day].all.count, total: routine[day].all.count, date: date); dismiss() }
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
                Section(footer: Text(T("Tu racha no se rompe las semanas de descanso."))) {
                    DatePicker(T("Desde"), selection: $from, displayedComponents: .date)
                    DatePicker(T("Hasta"), selection: $to, in: from..., displayedComponents: .date)
                }
            }
            .navigationTitle(T("Programar descanso"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button(T("Cancelar")) { dismiss() } }
                ToolbarItem(placement: .confirmationAction) { Button(T("Programar")) { store.addOff(from, max(from, to)); dismiss() } }
            }
        }.presentationDetents([.medium])
    }
}
