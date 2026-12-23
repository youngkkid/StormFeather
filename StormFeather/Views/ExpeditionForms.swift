import SwiftUI

struct OutingForm: View {
    @Environment(StormStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var draft: Outing
    @State private var issue: String?
    @State private var discard = false
    enum Focus {case locality,note}
    @FocusState private var focus:Focus?
    let existing:Outing?
    init(existing:Outing?) {
        self.existing=existing
        _draft=State(initialValue:existing ?? Outing(locality:"",started:.now))
    }
    var body:some View {
        NavigationStack {
            Form {
                Section("Expedition") {
                    TextField("Location label",text:$draft.locality).focused($focus,equals:.locality).accessibilityIdentifier("localityField")
                    DatePicker("Start",selection:$draft.started,in:...Date.now,displayedComponents:[.date,.hourAndMinute])
                    Picker("Observed weather",selection:$draft.weather){ForEach(Weather.allCases){Text($0.rawValue).tag($0)}}
                    Picker("Wind from",selection:$draft.wind){ForEach(Wind.allCases){Text($0.description).tag($0)}}
                }
                Section("Field conditions"){
                    TextField("What did you notice?",text:$draft.note,axis:.vertical).lineLimit(3...5).focused($focus,equals:.note)
                    Text("Use your own location label and observed conditions. No location permission is needed.").font(.footnote).foregroundStyle(Dusk.secondary)
                }
                Section{Button(existing == nil ? "Start outing" : "Save changes",action:submit).buttonStyle(SignalButton())}
            }.scrollContentBackground(.hidden).background(Dusk.base).scrollDismissesKeyboard(.interactively)
            .navigationTitle(existing == nil ? "New outing":"Edit outing").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction){Button("Cancel"){discard=true}}
                ToolbarItem(placement:.confirmationAction){Button("Save",action:submit).accessibilityIdentifier("saveOuting")}
                ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done"){focus=nil}}
            }
            .confirmationDialog("Discard this form?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep editing",role:.cancel){}}
            .interactiveDismissDisabled()
            .alert("Check your outing",isPresented:Binding(get:{issue != nil},set:{if !$0 {issue=nil}})){Button("OK"){issue=nil}} message:{Text(issue ?? "")}
        }
    }
    func submit(){focus=nil;if let problem=store.saveOuting(draft){issue=problem}else{dismiss()}}
}
struct TallyForm: View {
    @Environment(StormStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let outing:Outing
    let existing:Sighting?
    @State private var draft:Sighting
    @State private var name=""
    @State private var quantity:String
    @State private var issue:String?
    @State private var discard=false
    enum Focus{case name,count,note}
    @FocusState private var focus:Focus?
    init(outing:Outing,existing:Sighting?){
        self.outing=outing;self.existing=existing
        let row=existing ?? Sighting(speciesID:UUID(),count:1,time:outing.finished ?? .now)
        _draft=State(initialValue:row);_quantity=State(initialValue:String(row.count))
    }
    var suggestions:[Species]{
        store.catalog.filter{name.isEmpty || FieldRules.normal($0.name).contains(FieldRules.normal(name))}.prefix(6).map{$0}
    }
    var body:some View {
        NavigationStack {
            Form {
                Section("Identify a species"){
                    TextField("Species name",text:$name).focused($focus,equals:.name).submitLabel(.done).onSubmit{focus=nil}.accessibilityIdentifier("speciesField")
                    if !suggestions.isEmpty {
                        ForEach(suggestions){species in Button(species.name){name=species.name;focus=nil}.foregroundStyle(Dusk.teal)}
                    }
                    Text("Choose an existing species or type a new one.").font(.footnote).foregroundStyle(Dusk.secondary)
                }
                Section("Observed time"){
                    DatePicker("Seen at",selection:$draft.time,in:outing.started...(outing.finished ?? Date.now),displayedComponents:[.date,.hourAndMinute])
                }
                Section("Observation"){
                    TextField("Behavior or detail (optional)",text:$draft.note,axis:.vertical).lineLimit(2...5).focused($focus,equals:.note)
                    Button(existing == nil ? "Record sighting":"Save sighting",action:submit).buttonStyle(SignalButton())
                }
            }.scrollContentBackground(.hidden).background(Dusk.base).scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom, spacing: 0) { tallyDock }
            .navigationTitle(existing == nil ? "Rapid tally":"Edit sighting").navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement:.cancellationAction){Button("Cancel"){discard=true}}
                ToolbarItem(placement:.confirmationAction){Button("Save",action:submit).accessibilityIdentifier("saveSighting")}
                ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done"){focus=nil}}
            }.onAppear{if let existing {name=store.notebook.name(existing.speciesID)}}
            .confirmationDialog("Discard this sighting?",isPresented:$discard,titleVisibility:.visible){Button("Discard",role:.destructive){dismiss()};Button("Keep editing",role:.cancel){}}
            .interactiveDismissDisabled()
            .alert("Check your sighting",isPresented:Binding(get:{issue != nil},set:{if !$0 {issue=nil}})){Button("OK"){issue=nil}}message:{Text(issue ?? "")}
        }
    }
    var tallyDock: some View {
        VStack(alignment: .leading, spacing: 3) {
            SignalText(text: "Bird tally")
            HStack(spacing: 12) {
                Button { adjust(-1) } label: {
                    Image(systemName: "minus.circle.fill").font(.title2).frame(width: 48, height: 48)
                }.buttonStyle(.borderless).accessibilityLabel("Decrease count").accessibilityIdentifier("decreaseCount")
                TextField("Count", text: $quantity).keyboardType(.numberPad).multilineTextAlignment(.center)
                    .font(.system(.title, design: .monospaced, weight: .bold)).foregroundStyle(Dusk.sun)
                    .focused($focus, equals: .count).accessibilityIdentifier("countField")
                    .accessibilityLabel("Bird count")
                Button { adjust(1) } label: {
                    Image(systemName: "plus.circle.fill").font(.title2).frame(width: 48, height: 48)
                }.buttonStyle(.borderless).accessibilityLabel("Increase count").accessibilityIdentifier("increaseCount")
            }
        }.padding(.horizontal, 18).padding(.vertical, 7).background(Dusk.deck)
        .overlay(alignment: .top) { Rectangle().fill(Dusk.teal.opacity(0.35)).frame(height: 1).accessibilityHidden(true) }
    }
    func adjust(_ delta:Int){let n=(Int(quantity) ?? 1).clamped(to:1...999);quantity=String((n+delta).clamped(to:1...999))}
    func submit(){
        focus=nil
        guard let count=Int(FieldRules.trimmed(quantity)),(1...999).contains(count) else{issue="Enter a count from 1 to 999.";return}
        draft.count=count
        if let error=store.saveSighting(draft,speciesName:name,outingID:outing.id){issue=error}else{dismiss()}
    }
}
private extension Int {func clamped(to range:ClosedRange<Int>)->Int { Swift.max(range.lowerBound,Swift.min(self,range.upperBound)) }}
struct ExpeditionDetail:View {
    @Environment(StormStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @AppStorage("militaryTime") private var military=false
    let id:UUID
    @State private var edit=false
    @State private var add=false
    @State private var change:Sighting?
    @State private var removing:Sighting?
    @State private var delete=false
    @State private var finish=false
    @State private var problem:String?
    var body:some View {
        StationScroll {
            if let outing=store.outing(id){
                StationHeading(label:outing.finished == nil ? "Open expedition":"Completed expedition",title:outing.locality,subtitle:FieldRules.day(outing.started)+" • "+FieldRules.time(outing.started,military:military))
                if let end=outing.finished{Text("Closed "+FieldRules.day(end)+" at "+FieldRules.time(end,military:military)).font(.caption).foregroundStyle(Dusk.secondary)}
                HStack {Label(outing.weather.rawValue,systemImage:outing.weather.icon);Spacer();Label("Wind "+outing.wind.description,systemImage:"wind")}.font(.subheadline).foregroundStyle(Dusk.teal)
                HStack{Readout(value:"\(outing.total)",label:"BIRDS");Readout(value:"\(outing.unique)",label:"SPECIES")}
                if !outing.note.isEmpty {Text(outing.note).font(.subheadline).foregroundStyle(Dusk.secondary)}
                Button{add=true}label:{Label("Record sighting",systemImage:"plus")}.buttonStyle(SignalButton()).accessibilityIdentifier("newSighting")
                if outing.finished == nil {Button("Close expedition"){finish=true}.buttonStyle(SignalButton(filled:false)).accessibilityIdentifier("detailFinish")}
                SignalText(text:"Sighting timeline")
                if outing.sightings.isEmpty {BlankSignal(title:"Waiting for wings",detail:"Add the first observed species and its count.",icon:"eye")}
                else {ForEach(outing.sightings.sorted{$0.time>$1.time}){row in
                    VStack(alignment:.leading,spacing:8) {
                        HStack(alignment:.top){
                            Text(FieldRules.time(row.time,military:military)).font(.system(.caption,design:.monospaced)).padding(.top,3).foregroundStyle(Dusk.teal)
                            VStack(alignment:.leading,spacing:5){
                                Text(store.notebook.name(row.speciesID)).font(.headline)
                                Text(FieldRules.day(row.time)).font(.caption).foregroundStyle(Dusk.secondary)
                                if !row.note.isEmpty{Text(row.note).font(.subheadline)}
                            }
                            Spacer(minLength:4)
                            Text("×\(row.count)").font(.system(.title3,design:.monospaced,weight:.bold)).foregroundStyle(Dusk.sun)
                        }
                        HStack {
                            Button("Edit tally"){change=row}.accessibilityIdentifier("editSighting").frame(minHeight:44)
                            Spacer();Button("Remove",role:.destructive){removing=row}.accessibilityIdentifier("deleteSighting").frame(minHeight:44)
                        }.buttonStyle(.borderless)
                    }.padding(13).background(Dusk.deck.opacity(0.8),in:RoundedRectangle(cornerRadius:10))
                }}
                Button("Delete expedition",role:.destructive){delete=true}.frame(minHeight:44).foregroundStyle(Dusk.warning).accessibilityIdentifier("deleteOuting")
            } else{BlankSignal(title:"Outing unavailable",detail:"Return to your journal.",icon:"list.bullet.rectangle")}
        }.navigationTitle("Expedition").navigationBarTitleDisplayMode(.inline)
        .toolbar{if store.outing(id) != nil{ToolbarItem(placement:.primaryAction){Button("Edit"){edit=true}.accessibilityIdentifier("editOuting")}}}
        .sheet(isPresented:$edit){if let outing=store.outing(id){OutingForm(existing:outing)}}
        .sheet(isPresented:$add){if let outing=store.outing(id){TallyForm(outing:outing,existing:nil)}}
        .sheet(item:$change){row in if let outing=store.outing(id){TallyForm(outing:outing,existing:row)}}
        .confirmationDialog("Finish this outing now?",isPresented:$finish,titleVisibility:.visible){Button("Finish outing"){problem=store.finish(id)};Button("Cancel",role:.cancel){}}
        .confirmationDialog("Permanently delete the outing and its sightings?",isPresented:$delete,titleVisibility:.visible){Button("Delete outing",role:.destructive){if let issue=store.deleteOuting(id){problem=issue}else{dismiss()}};Button("Cancel",role:.cancel){}}
        .confirmationDialog("Remove this sighting?",isPresented:Binding(get:{removing != nil},set:{if !$0 {removing=nil}}),titleVisibility:.visible,presenting:removing){row in Button("Delete sighting",role:.destructive){problem=store.deleteSighting(row.id,outingID:id);removing=nil};Button("Cancel",role:.cancel){}}
        .alert("Unable to update",isPresented:Binding(get:{problem != nil},set:{if !$0{problem=nil}})){Button("OK"){problem=nil}}message:{Text(problem ?? "")}
    }
}
struct ChecklistScreen:View {
    @Environment(StormStore.self) private var store
    @State private var query=""
    @State private var adding=false
    @State private var editing:Species?
    @State private var deleting:Species?
    @State private var issue:String?
    var matches:[Species]{store.catalog.filter{query.isEmpty || FieldRules.normal($0.name).contains(FieldRules.normal(query))}}
    var body:some View {
        StationScroll {
            StationHeading(label:"Reference / local catalog",title:"Species checklist",subtitle:"Name the birds you identify yourself.")
            TextField("Search species",text:$query).textFieldStyle(.roundedBorder).accessibilityIdentifier("speciesSearch")
            Button{adding=true}label:{Label("Add species",systemImage:"plus")}.buttonStyle(SignalButton()).accessibilityIdentifier("addSpecies")
            if matches.isEmpty{BlankSignal(title:query.isEmpty ? "No species yet":"No matches",detail:query.isEmpty ? "Add a name from the field, or record a sighting.":"Try a different search.",icon:"checklist")}
            else {ForEach(matches){species in
                HStack{
                    VStack(alignment:.leading,spacing:4){
                        Text(species.name).font(.headline)
                        Text("\(store.notebook.sightings.filter{$0.speciesID==species.id}.reduce(0){$0+$1.count}) birds recorded").font(.caption).foregroundStyle(Dusk.secondary)
                    }
                    Spacer()
                    Button{editing=species}label:{Image(systemName:"pencil").frame(width:40,height:44)}.accessibilityLabel("Rename "+species.name)
                    Button{deleting=species}label:{Image(systemName:"trash").frame(width:40,height:44)}.foregroundStyle(Dusk.warning).accessibilityLabel("Delete "+species.name)
                }.padding(.vertical,5)
                Divider().overlay(Dusk.teal.opacity(0.15))
            }}
        }.navigationTitle("Checklist").navigationBarTitleDisplayMode(.inline).scrollDismissesKeyboard(.interactively)
        .sheet(isPresented:$adding){SpeciesForm(existing:nil)}
        .sheet(item:$editing){SpeciesForm(existing:$0)}
        .confirmationDialog("Delete species?",isPresented:Binding(get:{deleting != nil},set:{if !$0{deleting=nil}}),titleVisibility:.visible,presenting:deleting){ species in Button("Delete species",role:.destructive){issue=store.deleteSpecies(species.id);deleting=nil};Button("Cancel",role:.cancel){}}
        .alert("Cannot delete",isPresented:Binding(get:{issue != nil},set:{if !$0{issue=nil}})){Button("OK"){issue=nil}} message:{Text(issue ?? "")}
    }
}
struct SpeciesForm:View {
    @Environment(StormStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let existing:Species?
    @State private var name:String
    @State private var issue:String?
    @State private var discard=false
    @FocusState private var focused:Bool
    init(existing:Species?){self.existing=existing;_name=State(initialValue:existing?.name ?? "")}
    var body:some View {
        NavigationStack {
            Form{Section("Identity"){TextField("Species name",text:$name).focused($focused).accessibilityIdentifier("catalogSpeciesName");Text("Names must be unique; renaming also changes the display in recorded sightings.").font(.footnote)}}
            .scrollContentBackground(.hidden).background(Dusk.base)
            .navigationTitle(existing == nil ? "Add species":"Rename species").navigationBarTitleDisplayMode(.inline)
            .toolbar{
                ToolbarItem(placement:.cancellationAction){Button("Cancel"){if name != (existing?.name ?? "") {discard=true}else{dismiss()}}}
                ToolbarItem(placement:.confirmationAction){Button("Save"){save()}.accessibilityIdentifier("saveSpecies")}
                ToolbarItemGroup(placement:.keyboard){Spacer();Button("Done"){focused=false}}
            }
            .interactiveDismissDisabled()
            .confirmationDialog("Discard species changes?",isPresented:$discard,titleVisibility:.visible){
                Button("Discard",role:.destructive){dismiss()}
                Button("Keep editing"){}
            }
            .alert("Check species",isPresented:Binding(get:{issue != nil},set:{if !$0{issue=nil}})){Button("OK"){issue=nil}}message:{Text(issue ?? "")}
        }
    }
    func save(){var row=existing ?? Species(name:name);row.name=name;if let p=store.saveSpecies(row){issue=p}else{dismiss()}}
}
#Preview{OutingForm(existing:nil).environment(StormStore(file:PreviewNotebook(book:Notebook())))}
#Preview{TallyForm(outing:Outing(locality:"Estuary",started:.now),existing:nil).environment(StormStore(file:PreviewNotebook(book:Notebook())))}
#Preview{NavigationStack{ChecklistScreen()}.environment(StormStore(file:PreviewNotebook(book:Notebook())))}
#Preview{SpeciesForm(existing:nil).environment(StormStore(file:PreviewNotebook(book:Notebook())))}
#Preview{NavigationStack{ExpeditionDetail(id:UUID())}.environment(StormStore(file:PreviewNotebook(book:Notebook())))}
