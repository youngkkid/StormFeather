import SwiftUI
import UIKit

@main
struct StormFeatherApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    @State private var store: StormStore
    @AppStorage("welcomeComplete") private var welcomed = false
    @Environment(\.accessibilityReduceMotion) private var motion
    @State private var beacon = true
    init() {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if args.contains("-sf-ui-test") {
            let url = URL.applicationSupportDirectory.appending(path: "StormFeather-ui-test/notebook.json")
            if args.contains("-sf-ui-reset") { try? FileManager.default.removeItem(at: url) }
            _store = State(initialValue: StormStore(file: DiskNotebook(url: url)))
            return
        }
        #endif
        _store = State(initialValue: StormStore())
    }
    var body: some Scene {
        WindowGroup {
            ZStack {
                if beacon { LaunchBeacon().transition(.opacity) }
                else if welcomed { StationTabs() }
                else { WelcomeDeck { withAnimation(motion ? nil : .easeInOut(duration: 0.2)) { welcomed = true } } }
            }.environment(store).environment(\.locale, Locale(identifier:"en_US"))
            .preferredColorScheme(.dark).tint(Dusk.teal)
            .task {
                guard beacon else { return }
                #if DEBUG
                if ProcessInfo.processInfo.arguments.contains("-sf-reset-welcome") { welcomed = false }
                #endif
                try? await Task.sleep(for: .milliseconds(motion ? 100 : 850))
                withAnimation(motion ? nil : .easeOut(duration:0.2)) { beacon = false }
            }
            .alert("Notebook storage", isPresented: Binding(get:{store.storageMessage != nil},set:{if !$0 {store.storageMessage=nil}})) {
                Button("OK") {store.storageMessage=nil}
            } message: {Text(store.storageMessage ?? "")}
        }
    }
}
