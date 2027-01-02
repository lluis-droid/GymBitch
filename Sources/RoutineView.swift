import SwiftUI

struct RoutineView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            List {
                ForEach(routine) { d in
                    Section(header: Text("\(store.t("day")) \(d.id + 1) · \(store.t("d\(d.id)"))")) {
                        ForEach(d.all) { e in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(store.name(e)).font(.body.weight(.medium))
                                    if let h = store.hint(e) { Text(h).font(.footnote).foregroundColor(.accentColor) }
                                    if e.kind == .main, let w = store.last(e.name) {
                                        Label("\(kgText(w.kg)) kg", systemImage: "scalemass").font(.caption.weight(.semibold)).foregroundColor(.accentColor)
                                    }
                                }
                                Spacer()
                                Text(e.reps).font(.subheadline).foregroundColor(.secondary)
                                if !e.name.hasPrefix("Caminadora") {
                                    Button { openHowTo(e.name) } label: { Image(systemName: "play.circle").font(.title3) }.buttonStyle(.borderless)
                                }
                            }
                        }
                    }
                }
            }
            .listStyle(.insetGrouped)
            .navigationTitle(store.t("tab.routine"))
        }
    }
}
