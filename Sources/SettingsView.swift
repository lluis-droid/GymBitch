import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @AppStorage("lang") private var lang = "es"
    @AppStorage("theme") private var theme = 0
    @AppStorage("learn") private var learn = false
    @AppStorage("level") private var level = 0
    @AppStorage("sound") private var sound = ""
    @AppStorage("rest") private var rest = 60
    @AppStorage("reminders") private var reminders = true
    @AppStorage("hour") private var hour = 18
    @AppStorage("hard") private var hard = true

    var body: some View {
        NavigationStack {
            Form {
                Section(L("Idioma", "Language", "Idioma")) {
                    Picker(L("Idioma de la app", "App language", "Idioma do app"), selection: $lang) {
                        Text("Español").tag("es"); Text("English").tag("en"); Text("Português").tag("pt")
                    }
                    Toggle(L("Aprender portugués", "Learn Portuguese", "Aprender português"), isOn: $learn)
                    if learn {
                        Picker(L("Nivel", "Level", "Nível"), selection: $level) {
                            Text(L("Automático", "Automatic", "Automático")).tag(0)
                            Text(L("1: palabras", "1: words", "1: palavras")).tag(1)
                            Text(L("2: botones", "2: buttons", "2: botões")).tag(2)
                            Text(L("3: frases", "3: phrases", "3: frases")).tag(3)
                        }
                        Text(L("Nivel actual: ", "Current level: ", "Nível atual: ") + "\(Prefs.level)").foregroundColor(.secondary)
                    }
                }
                BackupSection()
                Section(L("Apariencia", "Appearance", "Aparência")) {
                    Picker(L("Tema", "Theme", "Tema"), selection: $theme) {
                        ForEach(0..<DS.themes.count, id: \.self) { Text(DS.themes[$0].0).tag($0) }
                    }
                }
                Section(L("Temporizador", "Timer", "Cronômetro")) {
                    Picker(L("Sonido", "Sound", "Som"), selection: $sound) {
                        Text(L("Clásico", "Classic", "Clássico")).tag("")
                        Text(L("Campana", "Bell", "Sino")).tag("_campana")
                        Text(L("Silbato", "Whistle", "Apito")).tag("_silbato")
                    }
                    Button(L("Probar sonido", "Test sound", "Testar som")) { Sound.play("end") }
                    Stepper(L("Descanso: ", "Rest: ", "Descanso: ") + "\(rest) s", value: $rest, in: 30...180, step: 15)
                }
                Section(L("Notificaciones", "Notifications", "Notificações")) {
                    Toggle(L("Recordatorios", "Reminders", "Lembretes"), isOn: $reminders)
                    Stepper(L("Hora: ", "Time: ", "Hora: ") + "\(hour):00", value: $hour, in: 5...22)
                    Toggle(L("Gato grosero", "Rude cat", "Gato grosso"), isOn: $hard)
                }
            }
            .scrollContentBackground(.hidden)
            .background(DS.bg.ignoresSafeArea())
            .navigationTitle(T("Ajustes"))
            .onChange(of: learn) { on in
                if on && Prefs.d.object(forKey: "learnStart") == nil { Prefs.d.set(Date(), forKey: "learnStart") }
            }
            .onChange(of: reminders) { _ in Notis.shared.plan(store) }
            .onChange(of: hour) { _ in Notis.shared.plan(store) }
            .onChange(of: hard) { _ in Notis.shared.plan(store) }
            .onChange(of: lang) { _ in Notis.shared.plan(store) }
        }
    }
}
