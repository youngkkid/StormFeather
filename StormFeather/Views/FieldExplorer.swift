import SwiftUI

struct StationTabs: View {
    @Environment(StormStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var motion
    @State private var dismissTask: Task<Void,Never>?
    var body: some View {
        TabView {
            NavigationStack { FieldDeck() }.tabItem { Label("Field", systemImage: "binoculars") }
            NavigationStack { OutingJournal() }.tabItem { Label("Journal", systemImage: "list.bullet.rectangle") }
            NavigationStack { WindStation() }.tabItem { Label("Compass", systemImage: "location.north.circle") }
            NavigationStack { KitSettings() }.tabItem { Label("Kit", systemImage: "gearshape") }
        }.tint(Dusk.sun)
        .overlay(alignment:.top) {
            if let earned = store.lastEarned {
                HStack {
                    Image(systemName:"rosette")
                    Text("Badge earned: " + earned.rawValue).font(.subheadline.weight(.semibold))
                    Spacer()
                    Button {store.lastEarned=nil} label:{Image(systemName:"xmark").padding(8)}.accessibilityLabel("Dismiss badge")
                }.foregroundStyle(Dusk.base).padding(12).background(Dusk.sun,in:RoundedRectangle(cornerRadius:12)).padding()
                    .transition(.opacity)
            }
        }.animation(motion ? nil : .easeInOut(duration:0.2), value: store.lastEarned)
        .onChange(of:store.lastEarned) { _, award in
            dismissTask?.cancel()
            if award != nil { dismissTask=Task { @MainActor in
                try? await Task.sleep(for:.seconds(3))
                if !Task.isCancelled { store.lastEarned=nil }
            } }
        }
    }
}
struct FieldDeck: View {
    @Environment(StormStore.self) private var store
    @AppStorage("militaryTime") private var military = false
    @State private var creating = false
    @State private var tally: Outing?
    @State private var finishing: Outing?
    @State private var problem: String?
    var body: some View {
        StationScroll {
            StationHeading(label:"Field station  /  01",title:"Storm Feather",subtitle:"Record what takes flight.")
            VStack(alignment:.leading,spacing:14) {
                HStack(alignment:.top) {
                    VStack(alignment:.leading,spacing:8) {
                        SignalText(text: store.active == nil ? "Not in the field" : "Outing is live")
                        Text(store.active?.locality ?? "Ready to watch").font(.system(.title2,design:.rounded,weight:.bold))
                        if let a=store.active { Label(a.weather.rawValue + "  /  " + a.wind.rawValue,systemImage:a.weather.icon).font(.subheadline).foregroundStyle(Dusk.secondary) }
                    }
                    Spacer(minLength:0)
                    FlightSilhouette().frame(width:100,height:83)
                }
                if let a=store.active {
                    Divider().overlay(Dusk.teal.opacity(0.2))
                    ViewThatFits(in:.horizontal) {
                        HStack { Readout(value:"\(a.total)",label:"BIRDS"); Readout(value:"\(a.unique)",label:"SPECIES"); Readout(value:"\(a.sightings.count)",label:"LOGS") }
                        VStack(alignment:.leading){ Readout(value:"\(a.total)",label:"BIRDS");Readout(value:"\(a.unique)",label:"SPECIES");Readout(value:"\(a.sightings.count)",label:"LOGS") }
                    }
                    Button {tally=a} label:{Label("Quick tally",systemImage:"plus")}.buttonStyle(SignalButton()).accessibilityIdentifier("quickTally")
                    NavigationLink { ExpeditionDetail(id:a.id) } label:{Label("Open expedition",systemImage:"arrow.up.right")}.buttonStyle(SignalButton(filled:false)).accessibilityIdentifier("activeDetail")
                    Button("Finish outing"){finishing=a}.frame(minHeight:44).foregroundStyle(Dusk.teal)
                } else {
                    Button {creating=true} label:{Label("Start an outing",systemImage:"location.north.circle")}.buttonStyle(SignalButton()).accessibilityIdentifier("startOuting").disabled(store.blocked)
                }
            }.padding(19).background(Dusk.deck,in:RoundedRectangle(cornerRadius:22))
            if store.blocked { Text("Storage is read-only. Your original file was preserved.").foregroundStyle(Dusk.warning).font(.subheadline) }
            HStack {
                SignalText(text:"Field inventory")
                Spacer()
                NavigationLink { ChecklistScreen() } label:{Label("Checklist",systemImage:"checklist").font(.subheadline.weight(.semibold)).frame(minHeight:44)}.accessibilityIdentifier("checklist")
            }
            ViewThatFits(in:.horizontal) {
                HStack {Readout(value:"\(store.outings.count)",label:"OUTINGS");Readout(value:"\(store.notebook.sightings.reduce(0){$0+$1.count})",label:"BIRDS");Readout(value:"\(store.catalog.count)",label:"CHECKLIST")}
                VStack(alignment:.leading){Readout(value:"\(store.outings.count)",label:"OUTINGS");Readout(value:"\(store.notebook.sightings.reduce(0){$0+$1.count})",label:"BIRDS");Readout(value:"\(store.catalog.count)",label:"CHECKLIST")}
            }.padding(.leading,5)
            SignalText(text:"Last expeditions")
            if store.outings.isEmpty { BlankSignal(title:"The horizon is open",detail:"Start an outing to create your first birdwatching record.",icon:"binoculars") }
            else {
                ForEach(store.outings.prefix(3)) { outing in
                    NavigationLink {ExpeditionDetail(id: outing.id)} label:{OutingLine(outing: outing)}.buttonStyle(.plain)
                    Divider().overlay(Dusk.teal.opacity(0.15))
                }
            }
        }.toolbar(.hidden,for:.navigationBar)
        .sheet(isPresented:$creating){OutingForm(existing:nil)}
        .sheet(item:$tally){outing in TallyForm(outing:outing,existing:nil)}
        .confirmationDialog("Finish this outing now?",isPresented:Binding(get:{finishing != nil},set:{if !$0 {finishing=nil}}),titleVisibility:.visible,presenting:finishing){ a in
            Button("Finish outing"){problem=store.finish(a.id);finishing=nil};Button("Cancel",role:.cancel){}
        }
        .alert("Unable to update",isPresented:Binding(get:{problem != nil},set:{if !$0 {problem=nil}})){Button("OK"){problem=nil}} message:{Text(problem ?? "")}
    }
}
enum JournalFilter: String, CaseIterable { case all="All", open="Open", closed="Finished" }
struct OutingJournal: View {
    @Environment(StormStore.self) private var store
    @State private var filter=JournalFilter.all
    var matches:[Outing] {store.outings.filter{filter == .all || (filter == .open ? $0.finished == nil : $0.finished != nil)}}
    var body: some View {
        StationScroll {
            StationHeading(label:"Expedition index / 02",title:"Journal",subtitle:"Return to any outing and refine the record.")
            Picker("Outing status",selection:$filter){
                ForEach(JournalFilter.allCases,id:\.self){Text($0.rawValue).tag($0)}
            }.pickerStyle(.segmented)
            if matches.isEmpty { BlankSignal(title:"Nothing in this sector",detail:"Start an outing from the Field tab or switch your filter.",icon:"list.bullet.rectangle") }
            else {ForEach(matches){ outing in
                NavigationLink{ExpeditionDetail(id:outing.id)}label:{OutingLine(outing:outing)}.buttonStyle(.plain)
                Divider().overlay(Dusk.teal.opacity(0.15))
            }}
        }.toolbar(.hidden,for:.navigationBar)
    }
}
#Preview { NavigationStack{FieldDeck()}.environment(StormStore(file:PreviewNotebook(book:Notebook()))) }
#Preview { NavigationStack{OutingJournal()}.environment(StormStore(file:PreviewNotebook(book:Notebook()))) }
