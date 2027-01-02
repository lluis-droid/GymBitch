import SwiftUI

struct RoutineView: View {
    @EnvironmentObject var store: Store
    @State private var day = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: DS.s3) {
                    Picker(T("Día"), selection: $day.animation(.spring())) {
                        ForEach(0..<4) { Text(T("Día %@", "\($0 + 1)")).tag($0) }
                    }.pickerStyle(.segmented)
                    Coach(lines: [T("Míralo todo antes, sin afán."), T("Si no sabes uno, toca el botón de play."), T("El calentamiento no se salta. Te estoy viendo.")], size: 56)
                    Hero(icon: DS.dayIcons[day]) {
                        Text(routine[day].displayTitle).font(.title.bold())
                        Text(routine[day].subtitle).font(.subheadline).opacity(0.85)
                        HStack {
                            Stat(value: "\(routine[day].warm.count)", label: T("calentamiento"))
                            Stat(value: "\(routine[day].main.count)", label: T("entrenamiento"))
                            Stat(value: "\(routine[day].cardio.count)", label: T("cardio"))
                        }.padding(.top, DS.s1)
                    }.id(day).appear(0)
                    section(T("Calentamiento"), routine[day].warm).id("w\(day)").appear(1)
                    section(T("Entrenamiento"), routine[day].main).id("m\(day)").appear(2)
                    section(T("Cardio final"), routine[day].cardio).id("c\(day)").appear(3)
                }.padding(DS.s2)
            }
            .background(DS.bg.ignoresSafeArea())
            .navigationTitle(T("Rutina"))
            .onAppear { day = store.data.selected }
        }
    }

    private func section(_ title: String, _ items: [Ex]) -> some View {
        VStack(alignment: .leading, spacing: DS.s1) {
            Text(title).font(.headline).foregroundColor(.secondary)
            VStack(spacing: DS.s2) {
                ForEach(items) { row($0) }
            }.card()
        }
    }

    private func row(_ e: Ex) -> some View {
        HStack(spacing: DS.s2) {
            IconTile(icon: e.icon)
            VStack(alignment: .leading, spacing: 4) {
                Text(e.name).font(.body.weight(.semibold))
                if !e.detail.isEmpty { Text(e.detail).font(.footnote).foregroundColor(.secondary) }
                HStack(spacing: DS.s1) {
                    if !e.reps.isEmpty { Text(e.reps).foregroundColor(DS.accent) }
                    if e.kind == .main, let w = store.last(e.name) { Text("\(kgText(w.kg)) kg").foregroundColor(.secondary) }
                }.font(.subheadline.weight(.semibold))
            }
            Spacer(minLength: 0)
            if !e.name.hasPrefix("Caminadora") {
                Button { openHowTo(e.name) } label: {
                    Image(systemName: "play.fill").font(.footnote).frame(width: 40, height: 40).background(Color(.tertiarySystemFill), in: Circle())
                }.buttonStyle(PressStyle()).accessibilityLabel(T("Cómo se hace %@", e.name))
            }
        }
    }
}
