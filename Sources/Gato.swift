import SwiftUI

enum Mood { case serio, feliz, dormido }

// El entrenador: mismo dibujo que el icono de la app (rejilla de 100 x 100)
struct Gato: View {
    var mood: Mood = .serio
    var size: CGFloat = 72
    @AppStorage("streak") private var streak = 0

    var body: some View {
        Canvas { ctx, s in
            ctx.scaleBy(x: s.width / 100, y: s.height / 100)
            let dark = GraphicsContext.Shading.color(DS.bg)
            let white = GraphicsContext.Shading.color(.white)
            let blue = GraphicsContext.Shading.color(DS.accent)
            func path(_ pts: [(CGFloat, CGFloat)]) -> Path {
                var p = Path()
                p.addLines(pts.map { CGPoint(x: $0.0, y: $0.1) })
                return p
            }
            func oval(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
                Path(ellipseIn: CGRect(x: x, y: y, width: w, height: h))
            }
            func line(_ pts: [(CGFloat, CGFloat)], _ width: CGFloat) {
                ctx.stroke(path(pts), with: white, style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
            }
            ctx.fill(path([(19, 52), (21, 13), (49, 32)]), with: dark)
            ctx.fill(path([(81, 52), (79, 13), (51, 32)]), with: dark)
            ctx.fill(path([(25, 33), (26, 22), (36, 30)]), with: blue)
            ctx.fill(path([(75, 33), (74, 22), (64, 30)]), with: blue)
            ctx.fill(oval(16, 27, 68, 61), with: dark)
            ctx.fill(Path(CGRect(x: 20, y: 37, width: 60, height: 8)), with: white)
            for x in [CGFloat(36), 64] {
                switch mood {
                case .serio:
                    ctx.fill(oval(x - 7, 53, 14, 13), with: white)
                    ctx.fill(oval(x - 3, 56, 6, 8), with: dark)
                case .feliz: line([(x - 6, 61), (x, 55), (x + 6, 61)], 3.5)
                case .dormido: line([(x - 6, 59), (x + 6, 59)], 3.5)
                }
            }
            if mood == .serio { line([(28, 48), (43, 52)], 3.5); line([(72, 48), (57, 52)], 3.5) }
            ctx.fill(path([(46, 68), (54, 68), (50, 72)]), with: white)
            line([(43, 78), (50, 74), (57, 78)], 2.5)
            let gold = GraphicsContext.Shading.color(Color(red: 1, green: 0.8, blue: 0.2))
            if streak >= 2 {
                for x in [CGFloat(36), 64] { ctx.stroke(Path(roundedRect: CGRect(x: x - 11, y: 50, width: 22, height: 18), cornerRadius: 6), with: blue, lineWidth: 3) }
                ctx.stroke(path([(47, 57), (53, 57)]), with: blue, lineWidth: 3)
            }
            if streak >= 4 {
                ctx.stroke(path([(28, 81), (38, 90), (50, 94), (62, 90), (72, 81)]), with: gold, style: StrokeStyle(lineWidth: 4, lineCap: .round, dash: [1, 6]))
                ctx.fill(oval(45, 90, 10, 10), with: gold)
            }
            if streak >= 8 { ctx.fill(path([(36, 30), (34, 8), (43, 18), (50, 3), (57, 18), (66, 8), (64, 30)]), with: gold) }
            line([(8, 66), (27, 69)], 2); line([(9, 76), (27, 74)], 2)
            line([(92, 66), (73, 69)], 2); line([(91, 76), (73, 74)], 2)
        }
        .frame(width: size, height: size)
        .background(DS.accent, in: RoundedRectangle(cornerRadius: size * 0.24, style: .continuous))
        .accessibilityHidden(true)
    }
}

// Gato + globo de texto. Al tocarlo salta y cambia de frase.
struct Coach: View {
    var mood: Mood = .serio
    let lines: [String]
    var size: CGFloat = 72
    @State private var index = 0
    @State private var jump = false

    var body: some View {
        HStack(spacing: DS.s2) {
            Gato(mood: mood, size: size)
                .offset(y: jump ? -8 : 0)
                .rotationEffect(.degrees(jump ? -8 : 0))
            Text(lines[index % lines.count])
                .font(.subheadline.weight(.semibold))
                .fixedSize(horizontal: false, vertical: true)
                .card()
        }
        .contentShape(Rectangle())
        .onTapGesture {
            haptic(.success)
            withAnimation(.spring(response: 0.25, dampingFraction: 0.4)) { jump = true; index += 1 }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { withAnimation(.spring()) { jump = false } }
        }
    }
}
