import UserNotifications
import Foundation

enum Notifier {
    static func authorize(_ done: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { ok, _ in
            DispatchQueue.main.async { done(ok) }
        }
    }

    private static func pool(_ l: AppLang, cat: Bool, risk: Bool) -> [String] {
        switch (l, cat, risk) {
        case (.es, true, false): return [
            "Otro día en el sofá, campeón. Las mancuernas te extrañan más que tú a ellas.",
            "Tu racha está llorando en una esquina. Levántate ya.",
            "Dijiste 'mañana' ayer. Y antes de ayer. Qué disciplina.",
            "Las excusas no levantan peso. Muévete, perezoso.",
            "Hasta yo, que duermo 16 horas, entreno más que tú. Hoy toca {day}.",
            "¿Vas a ir al gym o solo vas a mirar la app?"]
        case (.es, false, false): return [
            "Dale, hazlo. Hoy toca {day}.", "Tú puedes con {day}. Ponte los tenis.",
            "Una hora de esfuerzo, el resto del día de orgullo. ¡Vamos!", "Constancia, no motivación. {day} te espera."]
        case (.es, true, true): return [
            "No dejes perder tu racha de {streak} semanas, flojo. Te faltan {left} días esta semana.",
            "Si pierdes la racha no me vuelvas a mirar. {left} días, ya."]
        case (.es, false, true): return ["Tu racha de {streak} semanas está en juego. Te faltan {left} días, ¡tú puedes!"]
        case (.en, true, false): return [
            "Another day on the couch, champ. The dumbbells miss you more than you miss them.",
            "Excuses don't lift weights. Move it, lazy. Today is {day}.", "Are you going to the gym or just staring at the app?"]
        case (.en, false, false): return ["Go on, do it. Today is {day}.", "You've got {day}. Put your sneakers on."]
        case (.en, true, true): return ["Don't lose your {streak}-week streak, slacker. {left} days left this week."]
        case (.en, false, true): return ["Your {streak}-week streak is on the line. {left} days to go, you can do it!"]
        case (.pt, true, false): return [
            "Mais um dia no sofá, campeão. Os halteres sentem mais a sua falta do que você deles.",
            "Desculpa não levanta peso. Mexa-se, preguiçoso. Hoje é {day}.", "Vai pra academia ou só vai olhar o app?"]
        case (.pt, false, false): return ["Vai, faz. Hoje é {day}.", "Você dá conta de {day}. Calce o tênis."]
        case (.pt, true, true): return ["Não perca sua sequência de {streak} semanas, molenga. Faltam {left} dias esta semana."]
        case (.pt, false, true): return ["Sua sequência de {streak} semanas está em jogo. Faltam {left} dias, você consegue!"]
        }
    }

    static func message(_ store: Store, risk: Bool, left: Int) -> String {
        let s = store.data.settings
        let cat = s.tone == .cat || (s.tone == .mix && Bool.random())
        let day = store.raw("day") + " \(store.nextDay + 1)"
        return (pool(s.lang, cat: cat, risk: risk).randomElement() ?? "")
            .replacingOccurrences(of: "{day}", with: day)
            .replacingOccurrences(of: "{streak}", with: "\(store.streak)")
            .replacingOccurrences(of: "{left}", with: "\(left)")
    }

    static func reschedule(_ store: Store) {
        let c = UNUserNotificationCenter.current()
        c.removeAllPendingNotificationRequests()
        let s = store.data.settings
        guard s.notifOn else { return }
        let now = Date()
        let thisWeek = ymd(weekStart(now))
        let count = store.weekCounts()[thisWeek] ?? 0
        let trainedToday = store.data.sessions.contains { $0.date == ymd(now) }
        for i in 0..<14 {
            let day = addDays(now, i)
            let k = ymd(day)
            if store.isOff(k) { continue }
            var comp = cal.dateComponents([.year, .month, .day], from: day)
            comp.hour = s.notifHour; comp.minute = s.notifMinute
            guard let fire = cal.date(from: comp), fire > now else { continue }
            if i == 0 && trainedToday { continue }
            let wd = cal.component(.weekday, from: day)
            let left = max(0, s.goal - count)
            let risk = ymd(weekStart(day)) == thisWeek && left > 0 && (wd == 6 || wd == 7 || wd == 1) && store.streak > 0
            let content = UNMutableNotificationContent()
            content.title = "Michi 😼"
            content.body = message(store, risk: risk, left: left)
            content.sound = .default
            c.add(UNNotificationRequest(identifier: "rem-\(k)", content: content, trigger: UNCalendarNotificationTrigger(dateMatching: comp, repeats: false)))
        }
    }

    static func test(_ store: Store) {
        let content = UNMutableNotificationContent()
        content.title = "Michi 😼"
        content.body = message(store, risk: false, left: 0)
        content.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: "test", content: content, trigger: UNTimeIntervalNotificationTrigger(timeInterval: 4, repeats: false)))
    }
}
