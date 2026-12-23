import SwiftUI

struct DirectionRose: View {
    let summary: CompassSummary
    @Environment(\.dynamicTypeSize) private var type
    var body: some View {
        VStack(spacing:10){
            if !type.isAccessibilitySize {
                Canvas { context,size in
                    let center=CGPoint(x:size.width/2,y:size.height/2)
                    let radius=min(size.width,size.height)*0.36
                    for scale in [0.33,0.66,1.0] {
                        let r=radius*scale
                        let p=Path(ellipseIn:CGRect(x:center.x-r,y:center.y-r,width:2*r,height:2*r))
                        context.stroke(p,with:.color(Dusk.teal.opacity(0.24)),style:StrokeStyle(lineWidth:1,dash:[3,4]))
                    }
                    for (i,wind) in Wind.directions.enumerated() {
                        let angle=Double(i)*Double.pi/4-Double.pi/2
                        let end=CGPoint(x:center.x+cos(angle)*radius,y:center.y+sin(angle)*radius)
                        var ray=Path();ray.move(to:center);ray.addLine(to:end)
                        context.stroke(ray,with:.color(Dusk.teal.opacity(0.3)),lineWidth:1)
                        let fraction=summary.fraction(wind)
                        if fraction>0 {
                            let r=radius*fraction
                            let a=angle-0.16,b=angle+0.16
                            var wedge=Path();wedge.move(to:center)
                            wedge.addLine(to:CGPoint(x:center.x+cos(a)*r,y:center.y+sin(a)*r))
                            wedge.addLine(to:CGPoint(x:center.x+cos(b)*r,y:center.y+sin(b)*r));wedge.closeSubpath()
                            context.fill(wedge,with:.color(Dusk.sun.opacity(0.9)))
                        }
                        let lp=CGPoint(x:center.x+cos(angle)*(radius+22),y:center.y+sin(angle)*(radius+18))
                        context.draw(Text(wind.rawValue).font(.system(.caption,design:.monospaced,weight:.bold)).foregroundStyle(Dusk.frost),at:lp)
                    }
                    context.fill(Path(ellipseIn:CGRect(x:center.x-4,y:center.y-4,width:8,height:8)),with:.color(Dusk.teal))
                }.frame(height:230).accessibilityHidden(true)
            }
            Text("Direction values / birds counted").font(.caption.weight(.semibold)).foregroundStyle(Dusk.secondary)
            LazyVGrid(columns:[GridItem(.adaptive(minimum:100),spacing:12)],alignment:.leading,spacing:10){
                ForEach(Wind.directions){ direction in
                    HStack{Text(direction.rawValue).font(.system(.caption,design:.monospaced,weight:.bold)).foregroundStyle(Dusk.teal);Spacer();Text("\(summary.values[direction,default:0])").font(.system(.body,design:.monospaced,weight:.semibold))}
                        .accessibilityElement(children:.ignore).accessibilityLabel(direction.description+" wind, \(summary.values[direction,default:0]) birds")
                }
            }
        }.padding(15).background(Dusk.deck,in:RoundedRectangle(cornerRadius:20))
    }
}
struct WindStation:View {
    @Environment(StormStore.self) private var store
    @State private var focus:UUID?
    var summary:CompassSummary{FieldRules.summary(store.notebook,outingID:focus)}
    var body:some View {
        StationScroll {
            StationHeading(label:"Observation analysis / 03",title:"Wind compass",subtitle:"Recorded birds grouped by the wind observed during each expedition.")
            Picker("Compare scope",selection:$focus){
                Text("All outings").tag(UUID?.none)
                ForEach(store.outings){ outing in Text(outing.locality+" · "+FieldRules.day(outing.started)).tag(Optional(outing.id)) }
            }.pickerStyle(.menu).padding(12).background(Dusk.deck,in:RoundedRectangle(cornerRadius:10))
            HStack{Readout(value:"\(summary.total)",label:"BIRDS");Readout(value:"\(summary.species.count)",label:"SPECIES")}
            DirectionRose(summary:summary)
            HStack {
                Readout(value:"\(summary.values[.calm,default:0])",label:"CALM")
                Readout(value:"\(summary.values[.unknown,default:0])",label:"UNKNOWN")
            }
            Text("Bars scale to the most-recorded directional wind. Calm and unknown are separate. These are observations, not a weather forecast or evidence of causation.").font(.footnote).foregroundStyle(Dusk.secondary)
            SignalText(text:"Species tally")
            if summary.species.isEmpty{BlankSignal(title:"No sightings yet",detail:"Record birds in an outing to populate the compass.",icon:"chart.bar.xaxis")}
            else{ForEach(summary.species){row in
                HStack{Text(row.name).font(.headline);Spacer();Text("\(row.count)").font(.system(.title3,design:.monospaced,weight:.bold)).foregroundStyle(Dusk.sun)}
                ProgressView(value:Double(row.count),total:Double(max(summary.total,1))).tint(Dusk.teal).accessibilityLabel("Share of counted birds")
                Divider().overlay(Dusk.teal.opacity(0.2))
            }}
            SignalText(text:"Outing comparison")
            if store.outings.isEmpty{Text("No expeditions to compare.").foregroundStyle(Dusk.secondary)}
            else {ForEach(store.outings){outing in
                NavigationLink{ExpeditionDetail(id:outing.id)}label:{
                    HStack {
                        VStack(alignment:.leading,spacing:4){Text(outing.locality).font(.headline);Text(outing.wind.description+" / "+FieldRules.day(outing.started)).font(.caption).foregroundStyle(Dusk.secondary)}
                        Spacer(minLength:5);Text("\(outing.total) birds\n\(outing.unique) species").multilineTextAlignment(.trailing).font(.system(.caption,design:.monospaced,weight:.semibold)).foregroundStyle(Dusk.sun)
                    }.padding(.vertical,9)
                }.buttonStyle(.plain)
                Divider().overlay(Dusk.teal.opacity(0.2))
            }}
        }.toolbar(.hidden,for:.navigationBar)
        .onChange(of:store.outings.map(\.id)){ _,ids in if let focus,!ids.contains(focus){self.focus=nil} }
    }
}
struct BadgeStation:View {
    @Environment(StormStore.self) private var store
    var body:some View {
        StationScroll {
            StationHeading(label:"Expedition marks",title:"Achievements",subtitle:"\(store.notebook.earned.count) of \(Badge.allCases.count) earned. Marks stay earned.")
            ForEach(Badge.allCases){badge in
                let earned=store.notebook.earned.contains(badge)
                HStack(alignment:.top,spacing:14) {
                    Image(systemName:badge.symbol).font(.title2).frame(width:52,height:52).foregroundStyle(earned ? Dusk.base : Dusk.secondary).background(earned ? Dusk.sun : Dusk.deck,in:RoundedRectangle(cornerRadius:13)).accessibilityHidden(true)
                    VStack(alignment:.leading,spacing:6){
                        Text(badge.rawValue).font(.headline)
                        Text(badge.hint).font(.subheadline).foregroundStyle(Dusk.secondary)
                        let progress=earned ? badge.target : min(badge.target,badge.count(store.notebook))
                        ProgressView(value:Double(progress),total:Double(badge.target)).tint(earned ? Dusk.sun : Dusk.teal)
                        Text(earned ? "EARNED":"\(progress) / \(badge.target)").font(.system(.caption,design:.monospaced,weight:.bold)).foregroundStyle(earned ? Dusk.sun : Dusk.secondary)
                    }
                }.padding(.vertical,7).accessibilityElement(children:.combine)
                Divider().overlay(Dusk.teal.opacity(0.2))
            }
        }.navigationTitle("Achievements").navigationBarTitleDisplayMode(.inline)
    }
}
struct KitSettings:View {
    @Environment(StormStore.self) private var store
    @AppStorage("militaryTime") private var military=false
    @AppStorage("welcomeComplete") private var welcomed=true
    @State private var replay=false
    @State private var policy:PrivacyPolicyChoice?
    var body:some View {
        StationScroll {
            StationHeading(label:"Equipment / 04",title:"Field kit",subtitle:"Preferences and your local notebook.")
            NavigationLink{BadgeStation()}label:{
                HStack{Image(systemName:"rosette").font(.title2).foregroundStyle(Dusk.sun);VStack(alignment:.leading){Text("Achievements").font(.headline);Text("\(store.notebook.earned.count) earned").font(.caption).foregroundStyle(Dusk.secondary)};Spacer();Image(systemName:"chevron.right").foregroundStyle(Dusk.teal)}
                    .padding(16).background(Dusk.deck,in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(.plain).accessibilityIdentifier("achievementsLink")
            NavigationLink{ChecklistScreen()}label:{
                HStack{Image(systemName:"checklist").font(.title2).foregroundStyle(Dusk.teal);Text("Species checklist").font(.headline);Spacer();Image(systemName:"chevron.right").foregroundStyle(Dusk.teal)}
                    .padding(16).background(Dusk.deck,in:RoundedRectangle(cornerRadius:12))
            }.buttonStyle(.plain).accessibilityIdentifier("kitChecklist")
            SignalText(text:"Display")
            Toggle("24-hour time",isOn:$military).tint(Dusk.teal).accessibilityIdentifier("militaryTime")
            Text("Example: "+FieldRules.time(Calendar.current.date(bySettingHour:15,minute:5,second:0,of:.now) ?? .now,military:military)).font(.system(.subheadline,design:.monospaced)).foregroundStyle(Dusk.secondary)
            Divider().overlay(Dusk.teal.opacity(0.2))
            SignalText(text:"Local data")
            Text("\(store.outings.count) outings • \(store.notebook.sightings.count) sightings • \(store.catalog.count) checklist species").font(.subheadline)
            Text("All records remain on this device. No GPS, accounts or tracking. The optional online privacy policy is the only web resource. Delete individual records from expedition details. A damaged notebook is kept and editing disabled.").font(.subheadline).foregroundStyle(Dusk.secondary)
            if store.blocked {Text("Storage is read-only.").foregroundStyle(Dusk.warning)}
            VStack(alignment:.leading,spacing:10) {
                Button { policy = .online } label: {
                    HStack { Image(systemName:"hand.raised").font(.title2).foregroundStyle(Dusk.teal); Text("Privacy Policy").font(.headline); Spacer(); Image(systemName:"chevron.right").foregroundStyle(Dusk.teal) }.frame(minHeight:44).contentShape(Rectangle())
                }.buttonStyle(.plain).accessibilityIdentifier("privacyPolicyLink")
                Button { policy = .offline } label: { Text("Read offline").frame(minHeight:44,alignment:.leading).contentShape(Rectangle()) }.font(.subheadline).foregroundStyle(Dusk.teal).accessibilityIdentifier("privacyPolicyOffline")
                Text("The online policy opens only when selected. The bundled copy needs no connection.").font(.caption).foregroundStyle(Dusk.secondary)
            }.padding(16).background(Dusk.deck,in:RoundedRectangle(cornerRadius:12))
            Button("Replay welcome"){replay=true}.buttonStyle(SignalButton(filled:false))
            Text("Storm Feather · Offline field notebook · 1.0").font(.caption).foregroundStyle(Dusk.secondary)
        }.toolbar(.hidden,for:.navigationBar)
        .sheet(item:$policy){PrivacyPolicyScreen(startOnline:$0 == .online)}
        .confirmationDialog("Replay the welcome guide? Existing records are retained.",isPresented:$replay,titleVisibility:.visible){Button("Replay welcome"){welcomed=false};Button("Cancel",role:.cancel){}}
    }
}
#Preview { NavigationStack{WindStation()}.environment(StormStore(file:PreviewNotebook(book:Notebook()))) }
#Preview { NavigationStack{BadgeStation()}.environment(StormStore(file:PreviewNotebook(book:Notebook()))) }
#Preview { NavigationStack{KitSettings()}.environment(StormStore(file:PreviewNotebook(book:Notebook()))) }
