import UserNotifications

final class Notis: NSObject, UNUserNotificationCenterDelegate {
    static let shared = Notis()
    static var insults: [String] {
        if !Prefs.hard {
            return [L("Hoy toca entrenar. ¡Tú puedes!", "Workout day. You got this!", "Hoje tem treino. Você consegue!")]
        }
        switch Prefs.lang {
        case "en": return ["Move it, chubby! Weights won't lift themselves.", "On the couch again, dummy?", "Don't lose that streak, you lazy lump."]
        case "pt": return ["Bora, gordinho! Os pesos não se levantam sozinhos.", "De novo no sofá, mané?", "Não perca a sequência, preguiçoso."]
        default: return ["¡Hágale pues, regordete! Las pesas no se levantan solas.", "¿Otra vez echado, güevón? Párese ya.", "No sea pendejo, no deje perder la racha.", "El sofá ya tiene su forma. Levante ese culo.", "Qué flojera tan berraca la suya. Muévase.", "Mucho tilín y nada de gym, mijo.", "Atembado, hoy toca. No me haga ir por usted."]
        }
    }

    func setup() {
        let c = UNUserNotificationCenter.current()
        c.delegate = self
        c.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    // Recordatorio a las 6 p. m. los próximos 7 días, salvo descanso, día cumplido o meta semanal lista
    func plan(_ store: Store) {
        let c = UNUserNotificationCenter.current()
        c.removePendingNotificationRequests(withIdentifiers: (0..<7).map { "day\($0)" })
        Prefs.d.set(store.streak, forKey: "streak")
        guard Prefs.reminders else { return }
        let counts = store.weekCounts()
        for i in 0..<7 {
            let date = addDays(Date(), i), key = ymd(date)
            if store.isOff(key) || store.data.sessions.contains(where: { $0.date == key }) { continue }
            if (counts[ymd(weekStart(date))] ?? 0) >= 4 { continue }
            var when = Calendar.current.dateComponents([.year, .month, .day], from: date)
            when.hour = Prefs.hour
            send("day\(i)", Self.insults.randomElement()!, UNCalendarNotificationTrigger(dateMatching: when, repeats: false))
        }
    }

    func demo() { send("demo", Self.insults.randomElement()!, UNTimeIntervalNotificationTrigger(timeInterval: 3, repeats: false)) }

    private func send(_ id: String, _ body: String, _ trigger: UNNotificationTrigger) {
        let c = UNMutableNotificationContent()
        c.title = L("🐱 Su entrenador", "🐱 Your coach", "🐱 Seu treinador")
        c.body = body
        c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: c, trigger: trigger))
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent n: UNNotification, withCompletionHandler done: @escaping (UNNotificationPresentationOptions) -> Void) {
        done(n.request.identifier == "clock" ? [] : [.banner, .sound])
    }
}
