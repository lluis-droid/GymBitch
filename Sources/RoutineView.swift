import SwiftUI

struct RoutineView: View {
    @EnvironmentObject var store: Store
    var body: some View {
        NavigationStack {
            List {
                ForEach(routine) { d in
                    Section(header: Text("Día \(d.id + 1) · \(d.title)")) {
                        ForEach(d.all) { e in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(e.name).font(.body.weight(.medium))
                                    if !e.detail.isEmpty { Text(e.detail).font(.footnote).foregroundColor(.secondary) }
                                    if e.kind == .main, let w = store.last(e.name) {
                                        Label("\(kgText(w.kg)) kg", systemImage: "scalemass").font(.caption.weight(.semibold)).foregroundColor(.blue)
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
            .navigationTitle("Rutina")
        }
    }
}
