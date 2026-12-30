import Foundation

enum Kind { case warm, main, cardio }

struct Ex: Identifiable, Hashable {
    let id: String
    let name: String
    let detail: String
    let reps: String
    let kind: Kind

    var sets: Int {
        guard kind == .main, reps.contains("×"), let c = reps.first, let n = Int(String(c)) else { return 1 }
        return n
    }
    var seconds: Int? {
        let text = reps.isEmpty ? name : reps
        guard let r = text.range(of: #"(\d+)\s*(min|s)\b"#, options: .regularExpression) else { return nil }
        let m = String(text[r])
        let n = Int(m.filter { $0.isNumber }) ?? 0
        return m.contains("min") ? n * 60 : n
    }
}

struct Day: Identifiable {
    let id: Int
    let title: String
    let subtitle: String
    let warm: [Ex]
    let main: [Ex]
    let cardio: [Ex]
    var all: [Ex] { warm + main + cardio }
}

private func mk(_ d: Int, _ k: Kind, _ items: [(String, String, String)]) -> [Ex] {
    items.enumerated().map { i, t in Ex(id: "\(d)-\(k)-\(i)", name: t.0, detail: t.1, reps: t.2, kind: k) }
}

private let walk = ("Caminadora suave", "4–5 km/h, inclinación 0–3%", "5 min")

let routine: [Day] = [
    Day(id: 0, title: "Pecho · hombros · tríceps", subtitle: "Pecho definido y hombros anchos.",
        warm: mk(0, .warm, [walk, ("Círculos de brazos", "grandes, adelante y atrás", "10 c/u"), ("Aperturas con banda o sin peso", "abre el pecho", "10"), ("Flexiones inclinadas", "manos en un banco", "8")]),
        main: mk(0, .main, [("Press de pecho con mancuernas", "banco plano, acostado", "3 × 8–12"), ("Press inclinado", "", "2 × 8–12"), ("Press de hombros con mancuernas", "sentado, espalda apoyada", "3 × 8–12"), ("Elevaciones laterales", "peso ligero, sin balanceo", "3 × 12–15"), ("Aperturas en polea o máquina", "siente el pecho abrir", "2 × 12–15"), ("Jalón de tríceps", "", "2 × 10–15"), ("Extensión de tríceps sobre la cabeza", "", "2 × 10–12")]),
        cardio: mk(0, .cardio, [("Caminadora 5 min", "ritmo cómodo para enfriar", "")])),
    Day(id: 1, title: "Espalda · bíceps", subtitle: "Espalda en V y brazos.",
        warm: mk(1, .warm, [walk, ("Gato–vaca", "movilidad de columna", "8"), ("Rotaciones de hombro", "con brazos estirados", "10"), ("Jalón ligero o colgarte de la barra", "activa la espalda", "10 / 20 s")]),
        main: mk(1, .main, [("Jalón al pecho", "", "3 × 8–12"), ("Remo sentado", "junta los omóplatos", "3 × 8–12"), ("Face pull o pájaros", "hombro posterior y postura", "2 × 12–15"), ("Curl de bíceps", "", "3 × 10–15"), ("Curl martillo", "", "2 × 10–15")]),
        cardio: mk(1, .cardio, [("Caminadora 8 min", "3 min suave, 2 min con inclinación 6–8%, 3 min suave", "")])),
    Day(id: 2, title: "Piernas · core", subtitle: "Base fuerte y cuerpo equilibrado. Sin prensa.",
        warm: mk(2, .warm, [walk, ("Sentadillas con peso corporal", "", "10"), ("Puente de glúteos", "", "10"), ("Balanceo de piernas", "adelante y atrás", "10 c/lado"), ("Movilidad de tobillo", "rodilla al frente", "8 c/lado")]),
        main: mk(2, .main, [("Sentadilla goblet", "mancuerna al pecho", "3 × 8–12"), ("Peso muerto rumano", "mancuernas, espalda recta", "3 × 10–12"), ("Curl femoral", "", "2 × 10–15"), ("Extensión de piernas", "", "2 × 10–15"), ("Elevación de talones", "de pie, sube lo más alto", "2 × 12–15"), ("Crunch en polea o máquina", "abdomen, sin jalar con el cuello", "3 × 12–15"), ("Plancha", "al final", "2 × 30–45 s")]),
        cardio: mk(2, .cardio, [("Caminadora 5 min suave", "para aflojar las piernas", "")])),
    Day(id: 3, title: "Tren superior · abdomen", subtitle: "Desarrollo parejo y abdomen fuerte.",
        warm: mk(3, .warm, [walk, ("Círculos de brazos", "", "10 c/u"), ("Rotaciones de tronco", "", "10 c/lado"), ("Dead bug sin peso", "", "6 c/lado")]),
        main: mk(3, .main, [("Press de pecho con mancuernas", "banco plano, acostado", "2 × 10–12"), ("Jalón agarre neutro", "", "2 × 10–12"), ("Remo sentado", "", "2 × 10–12"), ("Elevaciones laterales", "", "2 × 12–15"), ("Curl de bíceps", "", "2 × 10–15"), ("Jalón de tríceps", "", "2 × 10–15"), ("Elevación de rodillas", "colgado o en banco", "3 × 10–15"), ("Crunch en polea", "", "3 × 10–15"), ("Plancha lateral", "", "2 × 20–30 s/lado")]),
        cardio: mk(3, .cardio, [("Caminadora 8 min", "3 min suave, 2 min con inclinación 6–8%, 3 min suave", "")]))
]
