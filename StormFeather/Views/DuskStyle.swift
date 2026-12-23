import SwiftUI

enum Dusk {
    static let base = Color(red: 16/255, green: 30/255, blue: 43/255)
    static let deck = Color(red: 32/255, green: 59/255, blue: 71/255)
    static let teal = Color(red: 103/255, green: 202/255, blue: 193/255)
    static let sun = Color(red: 245/255, green: 200/255, blue: 90/255)
    static let frost = Color(red: 241/255, green: 245/255, blue: 243/255)
    static let secondary = Color(red: 180/255, green: 207/255, blue: 210/255)
    static let warning = Color(red: 255/255, green: 170/255, blue: 149/255)
}
struct SignalText: View {
    var text: String
    var body: some View { Text(text.uppercased()).font(.system(.caption, design: .monospaced, weight: .semibold)).tracking(1.6).foregroundStyle(Dusk.teal) }
}
struct StationHeading: View {
    let label: String
    let title: String
    var subtitle: String? = nil
    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            SignalText(text: label)
            Text(title).font(.system(.largeTitle, design: .rounded, weight: .bold)).foregroundStyle(Dusk.frost).accessibilityAddTraits(.isHeader)
            if let subtitle { Text(subtitle).font(.subheadline).foregroundStyle(Dusk.secondary) }
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct StationScroll<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) { content }
                .padding(18).padding(.bottom, 24)
                .frame(maxWidth: 650).frame(maxWidth: .infinity)
        }.background(Dusk.base.ignoresSafeArea()).foregroundStyle(Dusk.frost)
    }
}
struct SignalButton: ButtonStyle {
    var filled = true
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.font(.body.weight(.semibold)).padding(.horizontal, 16).frame(maxWidth: .infinity, minHeight: 48)
            .foregroundStyle(filled ? Dusk.base : Dusk.teal)
            .background(filled ? Dusk.sun.opacity(configuration.isPressed ? 0.8 : 1) : Dusk.deck.opacity(configuration.isPressed ? 0.65 : 1), in: RoundedRectangle(cornerRadius: 10))
    }
}
struct Readout: View {
    let value: String
    let label: String
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value).font(.system(.title, design: .monospaced, weight: .bold)).foregroundStyle(Dusk.sun)
            Text(label).font(.caption.weight(.medium)).foregroundStyle(Dusk.secondary)
        }.accessibilityElement(children: .combine)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
struct BlankSignal: View {
    let title: String
    let detail: String
    let icon: String
    var body: some View {
        VStack(spacing: 10) {
            Image(systemName: icon).font(.largeTitle).foregroundStyle(Dusk.teal).accessibilityHidden(true)
            Text(title).font(.system(.title2, design: .rounded, weight: .bold)).multilineTextAlignment(.center)
            Text(detail).font(.subheadline).foregroundStyle(Dusk.secondary).multilineTextAlignment(.center)
        }.frame(maxWidth: .infinity).padding(24)
        .background(Dusk.deck.opacity(0.7), in: RoundedRectangle(cornerRadius: 18))
    }
}
struct FlightSilhouette: View {
    var body: some View {
        Canvas { context,size in
            let w=size.width, h=size.height
            var bird=Path()
            bird.move(to: CGPoint(x:w*0.48,y:h*0.52))
            bird.addQuadCurve(to: CGPoint(x:w*0.06,y:h*0.08), control: CGPoint(x:w*0.19,y:h*0.08))
            bird.addQuadCurve(to: CGPoint(x:w*0.42,y:h*0.73), control: CGPoint(x:w*0.14,y:h*0.59))
            bird.addLine(to: CGPoint(x:w*0.41,y:h*0.93))
            bird.addLine(to: CGPoint(x:w*0.52,y:h*0.77))
            bird.addLine(to: CGPoint(x:w*0.64,y:h*0.91))
            bird.addLine(to: CGPoint(x:w*0.58,y:h*0.65))
            bird.addQuadCurve(to: CGPoint(x:w*0.96,y:h*0.15), control: CGPoint(x:w*0.85,y:h*0.51))
            bird.addQuadCurve(to: CGPoint(x:w*0.57,y:h*0.48), control: CGPoint(x:w*0.75,y:h*0.17))
            bird.addQuadCurve(to: CGPoint(x:w*0.52,y:h*0.42), control: CGPoint(x:w*0.60,y:h*0.32))
            bird.closeSubpath()
            context.fill(bird, with: .color(Dusk.teal.opacity(0.85)))
            var trails = Path()
            trails.move(to: CGPoint(x:w*0.18,y:h*0.93));trails.addQuadCurve(to: CGPoint(x:w*0.84,y:h*0.93),control: CGPoint(x:w*0.53,y:h*0.73))
            context.stroke(trails, with: .color(Dusk.sun.opacity(0.55)), style: StrokeStyle(lineWidth: 1, dash:[5,8]))
        }.accessibilityHidden(true)
    }
}
struct OutingLine: View {
    var outing: Outing
    var body: some View {
        HStack(alignment: .top, spacing: 13) {
            VStack(spacing: 0) {
                Circle().fill(outing.finished == nil ? Dusk.sun : Dusk.teal).frame(width: 11,height: 11)
                Rectangle().fill(Dusk.teal.opacity(0.35)).frame(width: 1,height: 42)
            }.padding(.top, 5).accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 5) {
                Text(outing.locality).font(.headline)
                Text(FieldRules.day(outing.started) + "  ·  " + outing.weather.rawValue + "  ·  " + outing.wind.rawValue).font(.caption).foregroundStyle(Dusk.secondary)
                Text(outing.finished == nil ? "OPEN OUTING" : "CLOSED OUTING").font(.system(.caption2, design: .monospaced, weight: .semibold)).foregroundStyle(outing.finished == nil ? Dusk.sun : Dusk.teal)
            }
            Spacer(minLength: 4)
            VStack(alignment: .trailing,spacing: 4) {
                Text("\(outing.total)").font(.system(.title2, design: .monospaced, weight: .bold)).foregroundStyle(Dusk.sun)
                Text("birds").font(.caption2).foregroundStyle(Dusk.secondary)
            }
        }.padding(.vertical, 9).accessibilityElement(children: .combine)
    }
}
#Preview { StationScroll { StationHeading(label: "Field station", title: "Storm Feather"); FlightSilhouette().frame(height: 110); OutingLine(outing: Outing(locality: "Estuary", started: .now)) } }
