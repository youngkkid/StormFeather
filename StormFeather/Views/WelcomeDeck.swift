import SwiftUI

struct LaunchBeacon: View {
    @Environment(\.accessibilityReduceMotion) private var motion
    @State private var ready = false
    var body: some View {
        ZStack {
            Dusk.base.ignoresSafeArea()
            VStack(spacing: 12) {
                FlightSilhouette().frame(width: 150,height: 115).offset(y: ready ? 0 : 14).opacity(ready ? 1 : 0.1)
                Text("Storm Feather").font(.system(.largeTitle, design: .rounded, weight: .bold))
                SignalText(text: "Field station / offline")
            }.padding()
        }.onAppear { withAnimation(motion ? nil : .easeOut(duration: 0.65)) { ready = true } }
        .accessibilityElement(children: .combine)
    }
}
struct WelcomeDeck: View {
    @Environment(StormStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var motion
    @State private var page = 0
    @State private var invalid: String?
    let finish: () -> Void
    var body: some View {
        StationScroll {
            SignalText(text: "Field instruction / 0\(page+1)")
            FlightSilhouette().frame(height: 160).padding(.top, 10)
            if page == 0 {
                StationHeading(label: "01 / Observation", title: "Step into the field.", subtitle: "Start an outing by naming a place. Record the weather and wind you actually observe, then tally birds.")
                Label("No GPS or account required.", systemImage: "location.slash").foregroundStyle(Dusk.secondary).font(.subheadline)
                Button("Continue") { withAnimation(motion ? nil : .easeInOut) { page = 1 } }.buttonStyle(SignalButton()).accessibilityIdentifier("welcomeNext")
            } else {
                StationHeading(label: "02 / Evidence", title: "Read your wind compass.", subtitle: "Compare recorded birds by the wind direction of each outing, and follow your species totals over time. Your notes stay on this device.")
                Label("Recorded counts, never weather forecasts.", systemImage: "wind").foregroundStyle(Dusk.secondary).font(.subheadline)
                Button("Open field station", action: finish).buttonStyle(SignalButton()).accessibilityIdentifier("welcomeFinish")
                #if DEBUG
                if store.notebook.outings.isEmpty && store.notebook.catalog.isEmpty && !store.blocked {
                    Button("Explore sample outings") {
                        if let issue = store.loadExamples() { invalid = issue } else { finish() }
                    }.buttonStyle(SignalButton(filled:false))
                }
                #endif
                Button("Back") { withAnimation(motion ? nil : .easeInOut) { page = 0 } }.frame(minHeight:44)
            }
        }.alert("Cannot open sample", isPresented: Binding(get:{invalid != nil},set:{if !$0 {invalid=nil}})) { Button("OK") {invalid=nil} } message:{Text(invalid ?? "")}
    }
}
#Preview { LaunchBeacon() }
#Preview { WelcomeDeck(finish: {}).environment(StormStore(file: PreviewNotebook(book: Notebook()))) }
