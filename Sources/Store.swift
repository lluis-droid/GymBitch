import SwiftUI

struct Session: Codable, Identifiable { var id = UUID(); var date: String; var day: Int; var done: Int; var total: Int }
struct OffRange: Codable, Identifiable { var id = UUID(); var from: String; var to: String }
struct WEntry: Codable { var date: String; var kg: Double }
struct Saved: Codable {
    var sessions: [Session] = []
    var offs: [OffRange] = []
    var weights: [String: [WEntry]] = [:]
    var selected: Int = 0
}

let cal: Calendar = { var c = Calendar(identifier: .gregorian); c.firstWeekday = 2; return c }()
private let fmt: DateFormatter = { let f = DateFormatter(); f.dateFormat = "yyyy-MM-dd"; f.locale = Locale(identifier: "en_US_POSIX"); return f }()
func ymd(_ d: Date) -> String { fmt.string(from: d) }
func parse(_ s: String) -> Date { fmt.date(from: s) ?? Date() }
func weekStart(_ d: Date) -> Date { cal.dateInterval(of: .weekOfYear, for: d)?.start ?? d }
func addDays(_ d: Date, _ n: Int) -> Date { cal.date(byAdding: .day, value: n, to: d) ?? d }
func dm(_ s: String) -> String { let d = parse(s); return "\(cal.component(.day, from: d))/\(cal.component(.month, from: d))" }
func kgText(_ v: Double) -> String { v.truncatingRemainder(dividingBy: 1) == 0 ? String(Int(v)) : String(format: "%.1f", v) }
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

final class Store: ObservableObject {
    @Published var data: Saved { didSet { persist() } }
    private let key = "rutina_native_v1"

    init() {
        if let raw = UserDefaults.standard.data(forKey: key), let s = try? JSONDecoder().decode(Saved.self, from: raw) { data = s } else { data = Saved() }
        data.selected = nextDay
    }
    private func persist() { if let raw = try? JSONEncoder().encode(data) { UserDefaults.standard.set(raw, forKey: key) } }

    var nextDay: Int { data.sessions.last.map { ($0.day + 1) % 4 } ?? 0 }
    func finish(day: Int, done: Int, total: Int, date: Date = Date()) {
        data.sessions.append(Session(date: ymd(date), day: day, done: done, total: total))
        data.sessions.sort { $0.date < $1.date }
        data.selected = nextDay
    }
    func undoLast() { if !data.sessions.isEmpty { data.sessions.removeLast(); data.selected = nextDay } }

    func isOff(_ s: String) -> Bool { data.offs.contains { s >= $0.from && s <= $0.to } }
    func offDays(_ w: Date) -> Int { (0..<7).filter { isOff(ymd(addDays(w, $0))) }.count }
    var upcomingOff: OffRange? { let t = ymd(Date()); return data.offs.filter { $0.to >= t }.sorted { $0.from < $1.from }.first }
    func addOff(_ a: Date, _ b: Date) { data.offs.append(OffRange(from: ymd(a), to: ymd(b))) }
    func endOff() {
        let t = ymd(Date())
        data.offs = data.offs.compactMap { r in
            if r.to < t { return r }
            if r.from < t { var x = r; x.to = ymd(addDays(Date(), -1)); return x }
            return nil
        }
    }

    func weekCounts() -> [String: Int] {
        var m: [String: Int] = [:]
        for s in data.sessions { m[ymd(weekStart(parse(s.date))), default: 0] += 1 }
        return m
    }
    var streak: Int {
        let m = weekCounts()
        var w = weekStart(Date()); var n = 0
        if (m[ymd(w)] ?? 0) < 3 { w = addDays(w, -7) }
        for _ in 0..<520 {
            let c = m[ymd(w)] ?? 0
            if c >= 3 { n += 1 } else if offDays(w) < 3 { break }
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
