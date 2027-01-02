import SwiftUI
import Charts
import UniformTypeIdentifiers

// Gráfica de peso por ejercicio
struct WeightChart: View {
    @EnvironmentObject var store: Store
    @State private var picked = ""

    var body: some View {
        let names = store.data.weights.keys.sorted().filter { !(store.data.weights[$0] ?? []).isEmpty }
        if let first = names.first {
            let name = names.contains(picked) ? picked : first
            let entries = (store.data.weights[name] ?? []).sorted { $0.date < $1.date }
            let best = entries.map { $0.kg }.max() ?? 0
            let diff = (entries.last?.kg ?? 0) - (entries.first?.kg ?? 0)
            VStack(alignment: .leading, spacing: DS.s2) {
                Text(T("Tus pesos")).font(.headline)
                Picker(name, selection: Binding(get: { name }, set: { picked = $0 })) {
                    ForEach(names, id: \.self) { Text($0).tag($0) }
                }.pickerStyle(.menu)
                HStack {
                    Stat(value: "\(kgText(entries.last?.kg ?? 0)) kg", label: L("último", "latest", "último"))
                    Stat(value: "\(kgText(best)) kg", label: L("récord", "record", "recorde"))
                    Stat(value: (diff > 0 ? "+" : "") + "\(kgText(diff)) kg", label: L("cambio", "change", "mudança"))
                }
                Chart(entries, id: \.date) { e in
                    LineMark(x: .value("Fecha", parse(e.date), unit: .day), y: .value("kg", e.kg))
                        .foregroundStyle(DS.accent)
                    PointMark(x: .value("Fecha", parse(e.date), unit: .day), y: .value("kg", e.kg))
                        .foregroundStyle(DS.accent)
                }
                .frame(height: 176)
            }.card()
        }
    }
}

// El gato evoluciona según la racha
struct CatCard: View {
    let streak: Int
    var body: some View {
        let steps = [(2, L("gafas", "glasses", "óculos")), (4, L("cadena de oro", "gold chain", "corrente de ouro")), (8, L("corona", "crown", "coroa"))]
        let next = steps.first { streak < $0.0 }
        HStack(spacing: DS.s2) {
            Gato(mood: streak > 0 ? .feliz : .serio, size: 96)
            VStack(alignment: .leading, spacing: DS.s1) {
                Text(L("Tu gato", "Your cat", "Seu gato")).font(.headline)
                if let n = next {
                    Text(L("Próximo premio: ", "Next reward: ", "Próximo prêmio: ") + n.1).font(.subheadline)
                    ProgressView(value: Double(streak), total: Double(n.0))
                    Text("\(streak)/\(n.0) " + L("semanas", "weeks", "semanas")).font(.footnote).foregroundColor(.secondary)
                } else {
                    Text(L("Nivel máximo. Qué nivel de gato.", "Max level. What a cat.", "Nível máximo. Que gato.")).font(.subheadline)
                }
            }
        }.card()
    }
}

// Copia de seguridad en un archivo (se puede guardar en iCloud Drive)
struct BackupSection: View {
    @EnvironmentObject var store: Store
    @State private var file: URL?
    @State private var importing = false
    @State private var incoming: Saved?
    @State private var message = ""

    var body: some View {
        Section {
            if let url = file {
                ShareLink(item: url) { Label(L("Guardar copia", "Save backup", "Salvar cópia"), systemImage: "icloud.and.arrow.up") }
            }
            Button { importing = true } label: { Label(L("Restaurar copia", "Restore backup", "Restaurar cópia"), systemImage: "icloud.and.arrow.down") }
        } header: {
            Text(L("Copia de seguridad", "Backup", "Cópia de segurança"))
        } footer: {
            Text(message.isEmpty ? L("Toca Guardar copia, luego Guardar en Archivos y elige iCloud Drive.", "Tap Save backup, then Save to Files and pick iCloud Drive.", "Toque em Salvar cópia, Salvar em Arquivos e escolha iCloud Drive.") : message)
        }
        .onAppear(perform: prepare)
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json]) { result in
            guard case .success(let url) = result else { return }
            let access = url.startAccessingSecurityScopedResource()
            defer { if access { url.stopAccessingSecurityScopedResource() } }
            if let raw = try? Data(contentsOf: url), let saved = try? JSONDecoder().decode(Saved.self, from: raw) {
                incoming = saved
            } else {
                message = L("Ese archivo no es una copia válida.", "That file is not a valid backup.", "Esse arquivo não é uma cópia válida.")
            }
        }
        .alert(L("¿Reemplazar tu historial?", "Replace your history?", "Substituir o histórico?"), isPresented: Binding(get: { incoming != nil }, set: { if !$0 { incoming = nil } })) {
            Button(L("Reemplazar", "Replace", "Substituir"), role: .destructive) {
                if let s = incoming { store.data = s; message = L("Copia restaurada.", "Backup restored.", "Cópia restaurada."); prepare() }
            }
            Button(T("Cancelar"), role: .cancel) {}
        } message: {
            Text(L("La copia tiene ", "The backup has ", "A cópia tem ") + "\(incoming?.sessions.count ?? 0) " + L("sesiones.", "sessions.", "treinos."))
        }
    }

    private func prepare() {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("MiRutina-\(ymd(Date())).json")
        if let raw = try? JSONEncoder().encode(store.data), (try? raw.write(to: url)) != nil { file = url }
    }
}
