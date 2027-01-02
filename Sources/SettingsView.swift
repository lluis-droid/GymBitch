import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: Store
    @State private var denied = false

    private func bind<T>(_ kp: WritableKeyPath<Settings, T>, refresh: Bool = false) -> Binding<T> {
        Binding(get: { store.data.settings[keyPath: kp] },
                set: { store.data.settings[keyPath: kp] = $0; if refresh { Notifier.reschedule(store) } })
    }

    private var timeBinding: Binding<Date> {
        Binding(get: { cal.date(from: DateComponents(hour: store.data.settings.notifHour, minute: store.data.settings.notifMinute)) ?? Date() },
                set: { let c = cal.dateComponents([.hour, .minute], from: $0)
                       store.data.settings.notifHour = c.hour ?? 18; store.data.settings.notifMinute = c.minute ?? 0
                       Notifier.reschedule(store) })
    }

    var body: some View {
        let s = store.data.settings
        NavigationStack {
            Form {
                Section(header: Text(store.raw("set.lang"))) {
                    Picker(store.raw("set.lang"), selection: bind(\.lang)) { ForEach(AppLang.allCases) { Text($0.label).tag($0) } }
                    Picker(store.raw("set.learn"), selection: bind(\.learn)) {
                        Text(store.raw("set.none")).tag(AppLang?.none)
                        ForEach(AppLang.allCases) { Text($0.label).tag(Optional($0)) }
                    }
                    if s.learn != nil {
                        Toggle(store.raw("set.auto"), isOn: bind(\.levelAuto))
                        if s.levelAuto { Text("\(store.raw("set.level")): \(store.learnLevel) / 5").foregroundColor(.secondary) }
                        else { Stepper("\(store.raw("set.level")): \(s.level) / 5", value: bind(\.level), in: 1...5) }
                        Text(store.raw("set.levelhelp")).font(.footnote).foregroundColor(.secondary)
                    }
                }
                Section(header: Text(store.raw("set.sounds"))) {
                    Toggle(store.raw("set.sound"), isOn: bind(\.sounds))
                    Picker(store.raw("set.theme"), selection: bind(\.theme)) { ForEach(SoundTheme.allCases) { Text(store.raw("snd.\($0.rawValue)")).tag($0) } }
                    Stepper("\(store.raw("set.count")): \(s.countdown)", value: bind(\.countdown), in: 1...10)
                    Toggle(store.raw("set.startsound"), isOn: bind(\.startSound))
                    Toggle(store.raw("set.haptics"), isOn: bind(\.haptics))
                    HStack {
                        Text(store.raw("set.test"))
                        Spacer()
                        Button("Start") { SoundEngine.shared.play(s.theme.start) }.buttonStyle(.borderless)
                        Button("Tick") { SoundEngine.shared.play(s.theme.tick) }.buttonStyle(.borderless)
                        Button("End") { SoundEngine.shared.play(s.theme.end) }.buttonStyle(.borderless)
                    }
                }
                Section(header: Text(store.raw("train"))) {
                    Stepper("\(store.raw("set.rest")): \(s.rest)", value: bind(\.rest), in: 30...180, step: 15)
                    Stepper("\(store.raw("set.goal")): \(s.goal)", value: bind(\.goal, refresh: true), in: 1...4)
                }
                Section(header: Text(store.raw("set.notif")), footer: Text(denied ? store.raw("set.denied") : "")) {
                    Toggle(store.raw("set.remind"), isOn: Binding(get: { store.data.settings.notifOn }, set: { v in
                        if v { Notifier.authorize { ok in store.data.settings.notifOn = ok; denied = !ok; if ok { Notifier.reschedule(store) } } }
                        else { store.data.settings.notifOn = false; Notifier.reschedule(store) }
                    }))
                    if s.notifOn {
                        DatePicker(store.raw("set.time"), selection: timeBinding, displayedComponents: .hourAndMinute)
                        Picker(store.raw("set.tone"), selection: bind(\.tone, refresh: true)) { ForEach(Tone.allCases) { Text(store.raw("tone.\($0.rawValue)")).tag($0) } }
                        Button(store.raw("set.testn")) { Notifier.test(store) }
                    }
                }
                Section(header: Text(store.raw("set.look"))) {
                    Picker(store.raw("set.mode"), selection: bind(\.appearance)) { ForEach(Appearance.allCases) { Text(store.raw("mode.\($0.rawValue)")).tag($0) } }
                    Picker(store.raw("set.accent"), selection: bind(\.accent)) { ForEach(Accent.allCases) { Text(store.raw("acc.\($0.rawValue)")).tag($0) } }
                }
            }
            .navigationTitle(store.t("tab.settings"))
        }
    }
}
