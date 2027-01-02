import SwiftUI

// Sistema visual: rejilla de 8 pt, fondo a sangre completa y minimalista: grafito, superficies planas, azul como único acento
enum DS {
    static let s1: CGFloat = 8, s2: CGFloat = 16, s3: CGFloat = 24, s4: CGFloat = 32
    static let radius: CGFloat = 16
    // nombre, acento, fondo, superficie
    static let themes: [(String, UInt, UInt, UInt)] = [
        ("Grafito", 0x0A84FF, 0x1C1C1E, 0x2C2C2E), ("Negro", 0x0A84FF, 0x000000, 0x1C1C1E),
        ("Bosque", 0x2E8B62, 0x141A17, 0x1F2823), ("Noche", 0x5E5CE6, 0x111723, 0x1C2433)]
    private static var theme: (String, UInt, UInt, UInt) { themes[min(max(Prefs.d.integer(forKey: "theme"), 0), themes.count - 1)] }
    private static func hex(_ v: UInt) -> Color { Color(red: Double(v >> 16 & 255) / 255, green: Double(v >> 8 & 255) / 255, blue: Double(v & 255) / 255) }
    static var accent: Color { hex(theme.1) }
    static var bg: Color { hex(theme.2) }
    static var surface: Color { hex(theme.3) }
    static let dayIcons = ["figure.strengthtraining.traditional", "figure.rower", "figure.strengthtraining.functional", "figure.core.training"]
}

extension Day {
    var displayTitle: String {
        let p = title.components(separatedBy: " · ")
        return p.count < 2 ? title : p.dropLast().joined(separator: ", ") + " y " + p[p.count - 1]
    }
}

extension Ex {
    var icon: String {
        func has(_ keys: [String]) -> Bool { keys.contains { name.localizedCaseInsensitiveContains($0) } }
        if has(["Caminadora"]) { return "figure.walk" }
        if has(["Plancha", "Crunch", "Dead bug", "rodillas"]) { return "figure.core.training" }
        if has(["Círculos", "Rotaciones", "Movilidad", "Balanceo", "Gato", "banda"]) { return "figure.flexibility" }
        if has(["Remo", "Jalón al", "Jalón agarre", "Jalón ligero", "Face"]) { return "figure.rower" }
        if has(["Sentadilla", "Peso muerto", "femoral", "piernas", "talones", "glúteos"]) { return "figure.strengthtraining.functional" }
        return "dumbbell.fill"
    }
}

extension View {
    @ViewBuilder func glass<S: Shape>(_ shape: S) -> some View {
        #if compiler(>=6.2)
        if #available(iOS 26.0, *) { glassEffect(.regular, in: shape) }
        else { background(.ultraThinMaterial, in: shape).overlay(shape.stroke(Color.white.opacity(0.14))) }
        #else
        background(.ultraThinMaterial, in: shape).overlay(shape.stroke(Color.white.opacity(0.14)))
        #endif
    }
    func card() -> some View {
        padding(DS.s2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.surface, in: RoundedRectangle(cornerRadius: DS.radius, style: .continuous))
    }
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

struct PrimaryLabel: View {
    let title: String
    let icon: String
    var tint: Color = DS.accent
    var text: Color = .white
    var body: some View {
        Label(title, systemImage: icon)
            .font(.headline).foregroundColor(text)
            .frame(maxWidth: .infinity, minHeight: 56)
            .background(tint, in: Capsule())
    }
}

struct IconTile: View {
    let icon: String
    var size: CGFloat = 40
    var body: some View {
        Image(systemName: icon)
            .font(.system(size: size * 0.46, weight: .semibold))
            .foregroundColor(DS.accent)
            .frame(width: size, height: size)
            .background(DS.accent.opacity(0.16), in: RoundedRectangle(cornerRadius: size * 0.3, style: .continuous))
    }
}

// Tarjeta principal: azul plano con el icono del día de fondo
struct Hero<Content: View>: View {
    let icon: String
    @ViewBuilder var content: Content
    var body: some View {
        VStack(alignment: .leading, spacing: DS.s1) { content }
            .foregroundColor(.white)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(DS.s3)
            .background(alignment: .topTrailing) {
                Image(systemName: icon).font(.system(size: 112, weight: .bold))
                    .foregroundColor(.white.opacity(0.16)).padding(DS.s2)
            }
            .background(DS.accent)
            .clipShape(RoundedRectangle(cornerRadius: 32, style: .continuous))
    }
}

struct Stat: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.system(size: 28, weight: .bold, design: .rounded)).monospacedDigit()
            Text(label).font(.caption).opacity(0.85)
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}

// Entrada escalonada de cada bloque
struct Appear: ViewModifier {
    let index: Int
    @State private var on = false
    func body(content: Content) -> some View {
        content
            .opacity(on ? 1 : 0)
            .offset(y: on ? 0 : 24)
            .onAppear { withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(Double(index) * 0.06)) { on = true } }
    }
}

extension View {
    func appear(_ index: Int) -> some View { modifier(Appear(index: index)) }
}
