import SwiftUI

struct Session: Codable, Identifiable { var id = UUID(); var date: String; var day: Int; var done: Int; var total: Int }
struct OffRange: Codable, Identifiable { var id = UUID(); var from: String; var to: String }
struct WEntry: Codable { var date: String; var kg: Double }

enum AppLang: String, Codable, CaseIterable, Identifiable {
    case es, en, pt
    var id: String { rawValue }
    var label: String { switch self { case .es: return "Español"; case .en: return "English"; case .pt: return "Português" } }
}
enum Tone: String, Codable, CaseIterable, Identifiable { case cat, hype, mix; var id: String { rawValue } }
enum Appearance: String, Codable, CaseIterable, Identifiable { case system, light, dark; var id: String { rawValue } }
enum Accent: String, Codable, CaseIterable, Identifiable {
    case blue, orange, green, pink
    var id: String { rawValue }
    var color: Color { switch self { case .blue: return .blue; case .orange: return .orange; case .green: return .green; case .pink: return .pink } }
}

struct Settings: Codable {
    var lang: AppLang = .es
    var learn: AppLang? = .pt
    var levelAuto = true
    var level = 1
    var learnStart = ymd(Date())
    var sounds = true
    var theme: SoundTheme = .classic
    var countdown = 3
    var startSound = true
    var haptics = true
    var rest = 60
    var goal = 3
    var notifOn = false
    var notifHour = 18
    var notifMinute = 0
    var tone: Tone = .cat
    var appearance: Appearance = .system
    var accent: Accent = .blue
}

struct Saved: Codable {
    var sessions: [Session] = []
    var offs: [OffRange] = []
    var weights: [String: [WEntry]] = [:]
    var selected: Int = 0
    var settings = Settings()
    init() {}
    init(from d: Decoder) throws {
        let c = try d.container(keyedBy: CodingKeys.self)
        sessions = try c.decodeIfPresent([Session].self, forKey: .sessions) ?? []
        offs = try c.decodeIfPresent([OffRange].self, forKey: .offs) ?? []
        weights = try c.decodeIfPresent([String: [WEntry]].self, forKey: .weights) ?? [:]
        selected = try c.decodeIfPresent(Int.self, forKey: .selected) ?? 0
        settings = try c.decodeIfPresent(Settings.self, forKey: .settings) ?? Settings()
    }
}

let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.firstWeekday = 2; return c }()
private let fmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f }()
func ymd(_ d: Date) -> String { fmt.string(from: d) }
func parse(_ s: String) -> Date { fmt.date(from: s) ?? Date() }
func weekStart(_ d: Date) -> Date { cal.dateInterval(of: .weekOfYear, for: d)?.start ?? d }
func addDays(_ d: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: d) ?? d }
func dm(_ s: String) -> String { let d = parse(s); return "\(cal.component(.day, from: d))/\(cal.component(.month, from: d))" }
func kgText(_ v: Double) -> String { v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(format: "%.1f", v) }
func clock(_ s: Int) -> String { "\(s / 60):\(String(format: "%02d", s % 60))" }
func haptic(_ t: UINotificationFeedbackGenerator.FeedbackType = .success) { UINotificationFeedbackGenerator().notificationOccurred(t) }
func openHowTo(_ name: String) {
    let q = name + " ejercicio cómo se hace"
    let enc = q.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
    if let u = URL(string: "snssdk1233://search?keyword=\(enc)") {
        UIApplication.shared.open(u, options: [:]) { ok in
            if !ok, let w = URL(string: "https://www.tiktok.com/search?q=\(enc)") { UIApplication.shared.open(w) }
        }
    }
}

extension View {
    func card() -> some View {
        self.padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
    func themed(_ s: Store) -> some View { self.tint(s.data.settings.accent.color).preferredColorScheme(s.scheme) }
}

final class Store: ObservableObject {
    @Published var data: Saved { didSet { persist() } }
    private let key = "rutina_native_v1"

    init() {
        if let raw = UserDefaults.standard.data(forKey: key), let s = try? JSONDecoder().decode(Saved.self, from: raw) { data = s } else { data = Saved() }
        data.selected = nextDay
    }
    private func persist() { if let raw = try? JSONEncoder().encode(data) { UserDefaults.standard.set(raw, forKey: key) } }

    var scheme: ColorScheme? {
        switch data.settings.appearance { case .system: return nil; case .light: return .light; case .dark: return .dark }
    }

    // MARK: idioma
    var learnLevel: Int {
        let s = data.settings
        if !s.levelAuto { return s.level }
        let days = cal.dateComponents([.day], from: parse(s.learnStart), to: Date()).day ?? 0
        return min(5, 1 + days / 21)
    }
    private func pick(_ e: (String, String, String, Int), _ l: AppLang) -> String {
        switch l { case .es: return e.0; case .en: return e.1; case .pt: return e.2 }
    }
    func raw(_ key: String) -> String { guard let e = STR[key] else { return key }; return pick(e, data.settings.lang) }
    func t(_ key: String) -> String {
        guard let e = STR[key] else { return key }
        let s = data.settings
        if let l = s.learn, l != s.lang, e.3 > 0, learnLevel >= e.3 { return pick(e, l) }
        return pick(e, s.lang)
    }
    func tf(_ key: String, _ a: CVarArg...) -> String { String(format: t(key), arguments: a) }
    private func nameIn(_ ex: Ex, _ l: AppLang) -> String {
        guard let n = NAMES[ex.name] else { return ex.name }
        switch l { case .es: return ex.name; case .en: return n.0; case .pt: return n.1 }
    }
    func name(_ ex: Ex) -> String { nameIn(ex, data.settings.lang) }
    func hint(_ ex: Ex) -> String? {
        let s = data.settings
        guard let l = s.learn, l != s.lang else { return nil }
        return nameIn(ex, l)
    }
    var wordOfDay: (String, String)? {
        let s = data.settings
        guard let l = s.learn, l != s.lang else { return nil }
        let w = WORDS[(cal.ordinality(of: .day, in: .era, for: Date()) ?? 0) % WORDS.count]
        func g(_ x: AppLang) -> String { x == .es ? w.0 : x == .en ? w.1 : w.2 }
        return (g(l), g(s.lang))
    }

    // MARK: sesiones
    var nextDay: Int { data.sessions.last.map { ($0.day + 1) % 4 } ?? 0 }
    func finish(day: Int, done: Int, total: Int, date: Date = Date()) {
        data.sessions.append(Session(date: ymd(date), day: day, done: done, total: total))
        data.sessions.sort { $0.date < $1.date }
        data.selected = nextDay
        Notifier.reschedule(self)
    }
    func undoLast() { if !data.sessions.isEmpty { data.sessions.removeLast(); data.selected = nextDay; Notifier.reschedule(self) } }

    func isOff(_ s: String) -> Bool { data.offs.contains { s >= $0.from && s <= $0.to } }
    func offDays(_ w: Date) -> Int { (0..<7).filter { isOff(ymd(addDays(w, $0))) }.count }
    var upcomingOff: OffRange? { let t = ymd(Date()); return data.offs.filter { $0.to >= t }.sorted { $0.from < $1.from }.first }
    func addOff(_ a: Date, _ b: Date) { data.offs.append(OffRange(from: ymd(a), to: ymd(b))); Notifier.reschedule(self) }
    func endOff() {
        let t = ymd(Date())
        data.offs = data.offs.compactMap { r in
            if r.to < t { return r }
            if r.from < t { var x = r; x.to = ymd(addDays(Date(), -1)); return x }
            return nil
        }
        Notifier.reschedule(self)
    }

    func weekCounts() -> [String: Int] {
        var m: [String: Int] = [:]
        for s in data.sessions { m[ymd(weekStart(parse(s.date))), default: 0] += 1 }
        return m
    }
    var streak: Int {
        let g = data.settings.goal
        let m = weekCounts()
        var w = weekStart(Date()); var n = 0
        if (m[ymd(w)] ?? 0) < g { w = addDays(w, -7) }
        for _ in 0..<520 {
            let c = m[ymd(w)] ?? 0
            if c >= g { n += 1 } else if offDays(w) < 3 { break }
            w = addDays(w, -7)
        }
        return n
    }

    func last(_ name: String) -> WEntry? { data.weights[name]?.last }
    @discardableResult
    func saveWeight(_ name: String, _ kg: Double) -> Double? {
        let t = ymd(Date())
        var a = data.weights[name] ?? []
        let prev = a.last(where: { $0.date != t })
        if let i = a.firstIndex(where: { $0.date == t }) { a[i].kg = kg } else { a.append(WEntry(date: t, kg: kg)) }
        data.weights[name] = a
        if let p = prev, kg > p.kg { return kg - p.kg }
        return nil
    }
}
