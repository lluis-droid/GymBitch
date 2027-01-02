import Foundation

enum Prefs {
    static var d: UserDefaults { .standard }
    static var lang: String { d.string(forKey: "lang") ?? "es" }
    static var learning: Bool { d.bool(forKey: "learn") }
    static var level: Int {
        let manual = d.integer(forKey: "level")
        if manual > 0 { return manual }
        let start = d.object(forKey: "learnStart") as? Date ?? Date()
        return min(3, 1 + Int(Date().timeIntervalSince(start) / (21 * 86400)))
    }
    static var hard: Bool { d.object(forKey: "hard") as? Bool ?? true }
    static var reminders: Bool { d.object(forKey: "reminders") as? Bool ?? true }
    static var hour: Int { d.object(forKey: "hour") as? Int ?? 18 }
    static var rest: Int { d.object(forKey: "rest") as? Int ?? 60 }
    static var sound: String { d.string(forKey: "sound") ?? "" }
}

// Traduce; en modo aprendizaje muestra en portugués lo que corresponde al nivel
func T(_ key: String, _ args: String...) -> String {
    var s = key
    if let w = words[key] {
        if Prefs.lang == "pt" || (Prefs.learning && w.2 <= Prefs.level) { s = w.1 }
        else if Prefs.lang == "en" { s = w.0 }
    }
    for a in args {
        if let r = s.range(of: "%@") { s.replaceSubrange(r, with: a) }
    }
    return s
}

func L(_ es: String, _ en: String, _ pt: String) -> String { Prefs.lang == "en" ? en : Prefs.lang == "pt" ? pt : es }

private let words: [String: (String, String, Int)] = [
    "Serie %@ de %@": ("Set %@ of %@", "Série %@ de %@", 2),
    "Hoy": ("Today", "Hoje", 1),
    "Rutina": ("Routine", "Treino", 1),
    "Progreso": ("Progress", "Progresso", 1),
    "Ajustes": ("Settings", "Ajustes", 1),
    "Día": ("Day", "Dia", 1),
    "Día %@": ("Day %@", "Dia %@", 1),
    "de 4": ("of 4", "de 4", 3),
    "%@ de 4": ("%@ of 4", "%@ de 4", 3),
    "%@ de %@": ("%@ of %@", "%@ de %@", 3),
    "ejercicios": ("exercises", "exercícios", 2),
    "series": ("sets", "séries", 1),
    "cardio": ("cardio", "cardio", 1),
    "calentamiento": ("warm-up", "aquecimento", 2),
    "entrenamiento": ("workout", "treino", 1),
    "Calentamiento": ("Warm-up", "Aquecimento", 2),
    "Entrenamiento": ("Workout", "Treino", 1),
    "Cardio final": ("Final cardio", "Cardio final", 1),
    "Te toca hoy": ("Today's up", "É hoje", 2),
    "Tu elección": ("Your pick", "Sua escolha", 3),
    "Empezar": ("Start", "Começar", 2),
    "Lo de hoy": ("Today's moves", "O de hoje", 3),
    "Esta semana": ("This week", "Esta semana", 2),
    "esta semana": ("this week", "esta semana", 2),
    "semana de racha": ("week streak", "semana seguida", 3),
    "semanas de racha": ("week streak", "semanas seguidas", 3),
    "Descanso hasta el %@": ("Resting until %@", "Descanso até %@", 3),
    "Descanso del %@ al %@": ("Rest from %@ to %@", "Descanso de %@ a %@", 3),
    "Tu racha no se rompe.": ("Your streak is safe.", "Sua sequência continua.", 3),
    "Terminar": ("End", "Encerrar", 2),
    "Cancelar": ("Cancel", "Cancelar", 1),
    "Programar descanso": ("Schedule a break", "Programar descanso", 2),
    "Programar": ("Schedule", "Programar", 2),
    "Cómo se hace %@": ("How to do %@", "Como fazer %@", 3),
    "Cómo se hace": ("How to do it", "Como fazer", 2),
    "Descanso %@": ("Rest %@", "Descanso %@", 2),
    "Descanso": ("Rest", "Descanso", 1),
    "Saltar": ("Skip", "Pular", 2),
    "Terminar día": ("Finish day", "Terminar o dia", 2),
    "Siguiente ejercicio": ("Next exercise", "Próximo exercício", 2),
    "Terminar ya": ("Finish now", "Terminar já", 2),
    "Empezar tiempo": ("Start timer", "Começar o tempo", 2),
    "Terminé la serie %@ de %@": ("Done: set %@ of %@", "Fiz a série %@ de %@", 3),
    "Hecho": ("Done", "Feito", 1),
    "Saltar y terminar": ("Skip and finish", "Pular e terminar", 3),
    "Saltar ejercicio": ("Skip exercise", "Pular exercício", 2),
    "¡Subiste %@ kg!": ("Up %@ kg!", "Subiu %@ kg!", 3),
    "veces que has ido": ("visits", "idas à academia", 3),
    "Registrar un día que olvidé": ("Log a day I forgot", "Registrar um dia esquecido", 3),
    "Registrar un día": ("Log a day", "Registrar um dia", 3),
    "Borrar la última sesión": ("Delete last session", "Apagar o último treino", 3),
    "Últimas 8 semanas": ("Last 8 weeks", "Últimas 8 semanas", 2),
    "Historial": ("History", "Histórico", 1),
    "Aún no hay sesiones. Empieza desde Hoy.": ("No sessions yet. Start from Today.", "Ainda não há treinos. Comece em Hoje.", 3),
    "Tus pesos": ("Your weights", "Seus pesos", 2),
    "Para un entrenamiento que sí hiciste pero se te olvidó terminar.": ("For a workout you did but forgot to finish.", "Para um treino que você fez e esqueceu de fechar.", 3),
    "Fecha": ("Date", "Data", 1),
    "Día de la rutina": ("Routine day", "Dia do treino", 2),
    "Guardar": ("Save", "Salvar", 1),
    "Tu racha no se rompe las semanas de descanso.": ("Rest weeks keep your streak.", "Semanas de descanso não quebram a sequência.", 3),
    "Desde": ("From", "De", 1),
    "Hasta": ("To", "Até", 1),
    "Insúlteme (prueba en 3 s)": ("Roast me (3 s test)", "Me xingue (teste em 3 s)", 3),
    "Zzz… estás en descanso. Yo también.": ("Zzz… rest mode. Me too.", "Zzz… descanso. Eu também.", 3),
    "Descansar también es parte del plan.": ("Rest is part of the plan.", "Descansar faz parte.", 3),
    "¡Hoy sí cumpliste! Ronroneo de orgullo.": ("You showed up! Proud purring.", "Hoje você cumpriu! Ronrom de orgulho.", 3),
    "Listo por hoy. A tomar agüita.": ("Done for today. Drink water.", "Pronto por hoje. Beba água.", 3),
    "¿Y entonces, regordete? Las pesas no se levantan solas.": ("Well, chubby? Weights won't lift themselves.", "E aí, gordinho? Os pesos não se levantam sozinhos.", 3),
    "Párese de una, güevón.": ("Get up now, dummy.", "Levanta logo, mané.", 3),
    "No sea pendejo y dele Empezar.": ("Don't be an idiot, hit Start.", "Deixa de ser bobo e começa.", 3),
    "Míralo todo antes, sin afán.": ("Check it all first.", "Veja tudo antes, sem pressa.", 3),
    "Si no sabes uno, toca el botón de play.": ("Don't know one? Tap play.", "Não sabe um? Toque no play.", 3),
    "El calentamiento no se salta. Te estoy viendo.": ("Don't skip the warm-up. I see you.", "Não pule o aquecimento. Estou vendo.", 3),
    "¡Eso! Uno menos.": ("Yes! One less.", "Isso! Um a menos.", 3),
    "Buena. Respira y dale a la otra.": ("Nice. Breathe, next set.", "Boa. Respira e vai.", 3),
    "Cuida la postura, yo vigilo.": ("Watch your form, I'm watching.", "Cuide a postura, estou de olho.", 3),
    "Despacio y bien hecho.": ("Slow and clean.", "Devagar e bem feito.", 3),
    "¡Esa racha va linda! No me la dañes.": ("Nice streak! Don't ruin it.", "Que sequência! Não estrague.", 3),
    "Así me gusta, constancia.": ("That's it, consistency.", "Assim que eu gosto.", 3),
    "La racha empieza con un día. Uno.": ("A streak starts with one day.", "Começa com um dia. Um.", 3),
    "Cero por ahora. Tiene arreglo.": ("Zero for now. Fixable.", "Zero por enquanto. Tem jeito.", 3)
]
