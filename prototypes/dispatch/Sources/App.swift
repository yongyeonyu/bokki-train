import UIKit
import StoreKit
import AVFAudio

enum GameCue:String,CaseIterable {
    case item="ItemCue", chase="ChaseCue", cuffs="CuffCue"
}

// Audio I/O stays off the display link. The ambient category respects Silent Mode.
private final class GameAudio {
    static let shared=GameAudio()
    private let queue=DispatchQueue(label:"dispatch.cues",qos:.userInitiated)
    private var players=[GameCue:AVAudioPlayer]()
    private init(){
        queue.async {
            do { try AVAudioSession.sharedInstance().setCategory(.ambient) }
            catch { return }
            for cue in GameCue.allCases {
                guard let data=NSDataAsset(name:cue.rawValue)?.data,
                      let player=try? AVAudioPlayer(data:data) else {continue}
                player.prepareToPlay()
                self.players[cue]=player
            }
        }
    }
    func play(_ cue:GameCue){
        queue.async {
            guard let player=self.players[cue] else{return}
            if cue == .cuffs {self.players[.chase]?.stop()}
            player.currentTime=0
            player.play()
        }
    }
}

@main
class App: UIResponder, UIApplicationDelegate {
    func application(_ application:UIApplication, configurationForConnecting session:UISceneSession, options:UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config=UISceneConfiguration(name:"Dispatch",sessionRole:session.role)
        config.delegateClass=DispatchScene.self
        return config
    }
}
enum TrainManagerRoute {
    static func opensSettings(_ url:URL)->Bool {
        url.absoluteString == "bokki-byoa-train://connect"
    }
}
final class DispatchScene:UIResponder,UIWindowSceneDelegate {
    var window:UIWindow?
    func scene(_ scene:UIScene,willConnectTo session:UISceneSession,options connectionOptions:UIScene.ConnectionOptions){
        guard let scene=scene as? UIWindowScene else{return}
        #if DEBUG && !targetEnvironment(simulator)
        QPair.prepareDevice()
        #endif
        let w=UIWindow(windowScene:scene)
        w.rootViewController=BoardController()
        window=w
        w.makeKeyAndVisible()
        openSettingsIfRequested(connectionOptions.urlContexts)
    }
    func scene(_ scene:UIScene,openURLContexts URLContexts:Set<UIOpenURLContext>){
        openSettingsIfRequested(URLContexts)
    }
    private func openSettingsIfRequested(_ contexts:Set<UIOpenURLContext>){
        guard contexts.contains(where:{TrainManagerRoute.opensSettings($0.url)}) else{return}
        DispatchQueue.main.async { [weak self] in
            (self?.window?.rootViewController?.view as? Board)?.presentPracticeHub()
        }
    }
}
final class BoardController:UIViewController {
    override func loadView(){view=Board()}
    override var prefersStatusBarHidden:Bool {true}
    override var supportedInterfaceOrientations:UIInterfaceOrientationMask {.landscape}
}
private let blue=UIColor.systemBlue, red=UIColor.systemRed, gold=UIColor.systemYellow
private let paper=UIColor(white:0.94,alpha:1), ink=UIColor(white:0.1,alpha:1)
private let muted=UIColor(white:0.65,alpha:1)
private let colors:[UIColor]=[.systemGray,.systemGreen,.systemOrange,.systemCyan,.systemBrown,.systemIndigo,.systemPink]
enum Hit:Equatable {case districtGuide,guidePin(Int),sweepBrake,gateMenu,gate(Int,Int),checkTaxi,bookTaxi(Int,Int),cancelTaxi,feint(Int,Int),pursuitAction,rideMenu,chooseRide(Ride),practiceHub,chatMode,askVoice,actor(Int),dismissFacility,facility(Int),facilityGo,facilityUse,bookPage(Int),bookRole,bookPick(Int),bookFlip,home,free,story(Bool),nextScene,playChapter,rename,chapterHelp,chapterRecords,chapterChoice(Int),casePlan(Int),leave,qOpen,qAsk,qSpend,qApply,qOther,sprint,insight,reserve,buy,redeem,tactic,postMode,police,thief,level(Int),count(Int),start,back,node(Int),unit(Int),action(Int),hire,retry,records,page(Int),choice(Int),rate,tile(Int),hours(Int),bed(Int),vehicle,rest,shift,clockStart,bag(Int),skill(Int),qRoute(Int),actions,distract,passage,requestOfficer,disguisedTurn,reverse,review(Int),scrub,difficulty,rank(Int),kit,equip(Int),challenge,phone,discard,ask(Int)}
final class Board:UIView {
    private lazy var voiceQ=VoiceQ()
    private var showDistrict=false
    private var guidePin:Int?
    private var pickingRide=false
    private var facilityIndex:Int?
    private(set) var districtLabelFrames=[Int:CGRect]()
    private var guideLabel:(node:Int,title:String,color:UIColor)?
    private var bagPage:Int?
    private static let facilityIcons=["cart.fill","cup.and.saucer.fill","fork.knife","banknote.fill","cross.case.fill","shield.fill","bed.double.fill","drop.fill","desktopcomputer","fuelpump.fill","tram.fill","basket.fill","bag.fill"]
    private var showGates=false
    private var actionAnchor:CGPoint?
    private var storyTime=0.0,storyText=""
    private func speechBox(_ p:CGPoint,_ width:CGFloat,_ height:CGFloat)->CGRect {
        let w=min(map.width-8,width*scale),h=height*scale
        let x=min(map.maxX-w-4,max(map.minX+4,p.x-w/2))
        let up=p.y-map.minY>h+24*scale
        let y=up ? p.y-h-20*scale:min(map.maxY-h,p.y+20*scale)
        let r=CGRect(x:x,y:y,width:w,height:h)
        let c=UIColor(red:0.99,green:0.95,blue:0.82,alpha:1)
        box(r,c)
        let tail=UIBezierPath()
        let edge=up ? r.maxY:r.minY
        let mid=min(r.maxX-12,max(r.minX+12,p.x))
        tail.move(to:CGPoint(x:mid-8*scale,y:edge))
        tail.addLine(to:CGPoint(x:p.x,y:edge+(up ? 10:-10)*scale))
        tail.addLine(to:CGPoint(x:mid+8*scale,y:edge))
        c.setFill();tail.fill()
        return r
    }
    private func mapMenu(_ g:Chase,_ p:CGPoint,_ title:String,_ actions:[(String,String,Hit)]){
        let r=speechBox(p,238,30+CGFloat(actions.count)*39)
        hits.append((r,.dismissFacility))
        label(title,CGRect(x:r.minX,y:r.minY,width:r.width-36*scale,height:29*scale),13,ink,true)
        button("×",CGRect(x:r.maxX-35*scale,y:r.minY,width:34*scale,height:29*scale),.dismissFacility,.darkGray,17)
        for (i,entry) in actions.enumerated() {
            let slot=CGRect(x:r.minX+3*scale,y:r.minY+(28+CGFloat(i)*39)*scale,width:r.width-6*scale,height:39*scale)
            let tint:[UIColor]=[.systemIndigo,.systemTeal,.systemBlue,.systemPurple,.darkGray]
            box(slot.insetBy(dx:1,dy:1),tint[i%tint.count])
            hits.append((slot,entry.2))
            let icon=UIImage(systemName:entry.0) ?? UIImage(systemName:"star.fill")
            let side=21*scale
            if let icon {
                let k=side/max(icon.size.width,icon.size.height)
                let size=CGSize(width:icon.size.width*k,height:icon.size.height*k)
                icon.withTintColor(.white,renderingMode:.alwaysOriginal).draw(in:CGRect(x:slot.minX+18*scale-size.width/2,y:slot.midY-size.height/2,width:size.width,height:size.height))
            }
            label(entry.1,CGRect(x:slot.minX+32*scale,y:slot.minY,width:slot.width-37*scale,height:slot.height),13,.white,true)
        }
    }
    private func mapActions(_ g:Chase){
        if pickingRide {drawRides(g);return}
        if let i=facilityIndex {drawFacilityBubble(g,i);return}
        if let p=actionAnchor {
            var items=[(String,String,Hit)]()
            if let page=bagPage,!g.readyFacilities.isEmpty {
                let ready=g.readyFacilities
                let pages=(ready.count+3)/4
                let start=(page%pages)*4
                for n in ready[start..<min(start+4,ready.count)] {
                    let f=Facility.all[n-7]
                    items.append((Self.facilityIcons[n-7],f.offer(g).name+" · "+f.info(g).1,.skill(n-7)))
                }
                if pages>1 {items.append(("arrow.right.circle.fill","다음 목록",.bag((page+1)%pages)))}
                mapMenu(g,p,"가방 · 각 1회 사용",items)
                return
            }
            if police {
                items=[("magnifyingglass","현장 수색",.action(0)),("hand.raised.fill","승차 차단 · "+preciseWon(g.cost(3)),.action(2))]
                items.append(("road.lanes","검문소 · "+preciseWon(g.cost(Chase.postFee)),.postMode))
                if g.focus.progress==0 && !g.exitsAt(g.focus.at).isEmpty {items.append(("nosign","방향 차단 · 무료",.gateMenu))}
                if g.canRequestOfficer {items.append(("person.badge.plus","지원 형사 요청",.requestOfficer))}
            } else {
                let mask=g.hidden>g.time ? "변장 중":g.cooling ? "변장 대기 · "+String(g.maskWait)+"분":"변장 · "+preciseWon(g.cost(2))
                items=[("theatermasks.fill",mask,.action(0)),("bolt.fill",g.boost>g.time ? "가속 중":"가속 · "+preciseWon(g.cost(3)),.action(1))]
                if !g.trickUsed {items.append(("megaphone.fill","가짜 제보 · 추격 교란",.distract))}
                if let exit=g.passageExit {items.append(("door.left.hand.open","비밀 통로 → "+sites[exit].name,.passage))}
                if g.focus.canReverse {items.append(("arrow.uturn.backward","변장 유턴 · "+(g.turnFee==0 ? "무료":preciseWon(g.turnFee)),.disguisedTurn))}
            }
            if g.focus.canReverse {items.append(("arrow.turn.up.left","일반 유턴",.reverse))}
            if !g.readyFacilities.isEmpty {items.append(("bag.fill","가방 · 기능 "+String(g.readyFacilities.count)+"개",.bag(0)))}
            wheel(p,items)
            return
        }
        let p=pos(g.focus)
        if storyTime>0 && !g.pursuing {
            let r=speechBox(CGPoint(x:p.x,y:p.y-31*scale),230,46)
            let lines=storyText.components(separatedBy:"\n")
            label(lines.first ?? "",r.divided(atDistance:r.height/2,from:.minYEdge).slice,12,ink,true)
            label(lines.last ?? "",r.divided(atDistance:r.height/2,from:.minYEdge).remainder,12,.systemIndigo,true)
            hits.append((r,.actions))
        }
    }
    private var facilityStatus=""
    private var visits=[Int:Int]()
    private var qTarget:Int?
    func checkArrival(_ g:Chase) {
        guard g.chapter,g.alley==nil,g.outcome==nil,!chapterHelp,!pickingRide,!g.pursuing,facilityIndex==nil else{return}
        for actor in visits.keys.sorted() {
            guard let i=visits[actor] else{continue}
            let u=g.police ? g.cops[actor]:g.thief
            if u.goal != Facility.all[i].node {visits[actor]=nil;continue}
            if u.progress==0 && u.route.isEmpty {
                visits[actor]=nil
                if g.police {g.selected=actor}
                facilityIndex=i;facilityStatus=g.visited.contains(u.at) ? "이미 사용했습니다":"지금 또는 나중에 가방에서 사용하세요."
                return
            }
        }
    }
    private var home=true,chapterRecords=false,chapterHelp=false,leaving=false
    private var sceneIndex:Int?
    private var book:Casebook?
    private var videoShown=false
    private var chapterMap:Bool {replay.first.map{$0.chapter==true} ?? (game?.chapter==true)}
    private var sites:[Place] {chapterMap ? JungGu.sites:city}
    private var paths:[Road] {chapterMap ? JungGu.paths:roads}
    private var playerName:String {UserDefaults.standard.string(forKey:"junggu.name") ?? "한태수"}
    private(set) var itemNotice=""
    private var noticeLeft=0.0,noticeOK=false
    private func itemFeedback(_ result:String,_ paid:Int,_ ok:Bool){
        if ok {playCue(.item)}
        feedback(result,paid,ok)
    }
    private func feedback(_ result:String,_ paid:Int,_ ok:Bool){
        noticeOK=ok
        noticeLeft=2.6
        itemNotice=(ok ? "✓  ":"미사용  ·  ")+result+(paid>0 ? "  −"+preciseWon(paid):ok ? "":"  ·  차감 없음")
    }
    private func drawFeedback(_ g:Chase,_ header:CGRect){
        if noticeLeft>0 {
            let area=header.insetBy(dx:3*scale,dy:2*scale)
            box(area,noticeOK ? UIColor(red:0.02,green:0.39,blue:0.31,alpha:1):UIColor(red:0.53,green:0.25,blue:0.04,alpha:1))
            label(itemNotice,area.insetBy(dx:6*scale,dy:0),16,.white,true)
        }
        if chapterMap && cityFrame.minY-map.minY>18*scale {
            let bar=CGRect(x:map.minX,y:map.minY,width:map.width,height:cityFrame.minY-map.minY)
            let hint=g.focus.route.isEmpty ? "목적지를 눌러 이동" : "→ "+sites[g.focus.goal].name
            label(hint,bar.divided(atDistance:150*scale,from:.minXEdge).slice,11,ivory,true)
            let fareText:String
            if police {fareText="경찰 차량 · 무료"}
            else if g.thief.progress>0,let fare=g.thief.legFare {
                fareText=g.thief.displayedRide(false).rawValue+(fare==0 ? " · 교통권 사용":"  −"+preciseWon(fare))
            } else {fareText=g.focus.choice(false) == .subway ? "노선 밖은 버스 환승":"구간마다 출발 시 결제"}
            label(fareText,bar.divided(atDistance:145*scale,from:.maxXEdge).slice,11,honey,true)
        }
        let effects=g.itemEffects
        let inStrip=chapterMap && cityFrame.minY-map.minY>18*scale
        if inStrip && effects.isEmpty {
            let travel=g.focus.displayedRide(police)
            let info=g.focus.progress>0 ? travel.rawValue+" · "+travel.detail : "시계 옆 차량 버튼으로 이동 수단 변경"
            let due=g.remainingFare(g.focus.choice(false))
            let detail=due>0 ? "남은 경로 "+preciseWon(due)+(due>g.balance ? " · 잔액 부족":" · 도착 후 "+preciseWon(g.balance-due)):info
            label(detail,CGRect(x:map.minX+152*scale,y:map.minY,width:map.width-304*scale,height:cityFrame.minY-map.minY),11,.systemMint,true)
        }
        for start in stride(from:0,to:effects.count,by:3) {
            let text=effects[start..<min(start+3,effects.count)].joined(separator:"   ·   ")
            let w=min(map.width-(inStrip && start==0 ? 304:8)*scale,CGFloat(text.count*13+26)*scale)
            let area=CGRect(x:map.midX-w/2,y:map.minY+(4+CGFloat(start/3)*25)*scale,width:w,height:23*scale)
            box(area,ink.withAlphaComponent(0.9))
            label(text,area,13,.systemMint,true)
        }
    }
    private(set) var game:Chase?
    private(set) var agentGuide:TrainGuideContract.Offer?
    private var pendingAgentGuide:TrainGuideContract.Offer?
    func previewAgentGuide()->TrainGuideContract.Offer? {
        guard let game else{return nil}
        let offer=TrainGuideContract.offer(game)
        pendingAgentGuide=offer
        return offer
    }
    @discardableResult func applyAgentGuide(_ offer:TrainGuideContract.Offer,approved:Bool)->Bool {
        defer{pendingAgentGuide=nil}
        guard approved,pendingAgentGuide==offer,let game,
              TrainQSettings.enabled(TrainQSettings.guidance),
              TrainGuideContract.current(offer,in:game) else{return false}
        agentGuide=offer
        setNeedsDisplay()
        return true
    }
    private var police=true, level=7, count=3, picking=false, start=19
    private var touches=[ObjectIdentifier:Hit]()
    private(set) var hits=[(CGRect,Hit)]()
    private var overlayStart:Int?
    var playCue:(GameCue)->Void = GameAudio.shared.play
    private var lastSceneCue:GameCue?
    func updateSceneAudio(){
        guard let g=game,replay.isEmpty else{return}
        let cue:GameCue? = g.outcome != nil ? (g.captured ? .cuffs:nil) : (g.alley == nil && !g.pursuing ? nil:.chase)
        guard cue != lastSceneCue else{return}
        lastSceneCue=cue
        if let cue {playCue(cue)}
    }
    private var captureBegan:Double?
    private var placing=false,postStart:Int?
    private var zoom=0.0
    private lazy var cityArt=UIImage(named:"FacilityMap")
    private lazy var wideArt=UIImage(named:"FacilityWide")
    private var now=0.0, scale=CGFloat(1), map=CGRect.zero, preview:Int?
    private var startSlot=0, shifts=2
    private let times=[1180,1420,340,700]
    private var stage=3,choosingStage=false
    private var archive=false
    private var stageTitle:String {"\(stage)단계 · "+Chase.ranks[stage-1]}
    private let wallet=ReserveStore.shared
    private var qOpen=false,qConfirm=false,qError=false
    private var shopping=false,armed=false
    private var tactic=Chase.Plan.mobility
    private var history=false, page=0
    override init(frame:CGRect){
        super.init(frame:frame);backgroundColor=ink;isMultipleTouchEnabled=true
        wallet.changed={ [weak self] in self?.setNeedsDisplay() }
        wallet.listen()
        let clock=CADisplayLink(target:self,selector:#selector(frameTick(_:)))
        clock.preferredFramesPerSecond=30;clock.add(to:.main,forMode:.common)
        NotificationCenter.default.addObserver(self,selector:#selector(resetTouch),name:UIApplication.didBecomeActiveNotification,object:nil)
    }
    required init?(coder:NSCoder){fatalError()}
    @objc private func resetTouch(){routeFinger=nil;draftNode=nil;touches.removeAll();now=0;setNeedsDisplay()}
    @objc private func frameTick(_ clock:CADisplayLink){
        defer{now=clock.timestamp}
        if !replay.isEmpty {
            if playing && touches.isEmpty && now>0 {
                cursor=min(Double(replay.count-1),cursor+min(0.12,clock.timestamp-now)*18*Double(replaySpeed))
                if cursor>=Double(replay.count-1){playing=false}
                setNeedsDisplay()
            }
            return
        }
        defer {updateSceneAudio();if let g=game,g.chapter {voiceQ.refresh(g)}}
        if let g=game,g.chapter,g.outcome != nil,g.captured {
            if captureBegan==nil {captureBegan=clock.timestamp}
            if clock.timestamp-(captureBegan ?? 0)<1.4 {setNeedsDisplay()}
            return
        }
        guard let g=game,g.outcome==nil,g.liveRoads || (!shopping && !placing && !qOpen && !g.kitOpen && !g.phoneOpen && g.card==nil),now>0,UIApplication.shared.applicationState == .active else{return}
        let delta=min(0.15,clock.timestamp-now)
        if zoom>0 {
            zoom=max(0,zoom-delta)
        } else {
            noticeLeft=max(0,noticeLeft-delta)
            let entering=g.alley==nil
            let wasPursuing=g.pursuing
            g.advanceWallTime(delta)
            if !wasPursuing && g.pursuing {
                actionAnchor=nil;facilityIndex=nil;chapterHelp=false;pickingRide=false;storyTime=0
            }
            if entering && g.alley != nil {zoom=0.65}
            if g.outcome != nil {placing=false;postStart=nil}
            if g.alley != nil || g.outcome != nil {
                pickingRide=false;actionAnchor=nil;facilityIndex=nil;chapterHelp=false;leaving=false;storyTime=0
            } else {
                storyTime=max(0,storyTime-delta)
                if storyTime==0 && !g.storyLines.isEmpty && facilityIndex==nil && actionAnchor==nil {
                    storyText=g.storyLines.removeFirst();storyTime=3
                }
            }
            if g.chapter && g.videoDelivered && !videoShown && g.alley==nil && g.outcome==nil {
                videoShown=true;feedback("Q · 블랙박스 도착 · 작전을 선택하세요",0,true)
            }
            if !g.stopNotice.isEmpty {
                feedback(g.stopNotice,0,true)
                g.stopNotice=""
            }
            checkArrival(g)
            if !g.rideWarning.isEmpty {feedback(g.rideWarning,0,false);g.rideWarning=""}
        }
        if g.outcome != nil {
            Score(g).save(key:g.chapter ? JungGu.recordKey:Score.key)
            do {try ReplayFrame.save(g.film);replayFailed=false} catch {replayFailed=true}
        }
        setNeedsDisplay()
    }
    private func label(_ text:String,_ r:CGRect,_ size:CGFloat=13,_ color:UIColor=paper,_ bold:Bool=false){
        let l=UILabel(frame:r);l.text=text;l.font = .systemFont(ofSize:size*scale,weight:bold ? .bold:.medium)
        l.textAlignment = .center;l.textColor=color;l.adjustsFontSizeToFitWidth=true;l.minimumScaleFactor=0.45
        l.drawText(in:r)
    }
    private func box(_ r:CGRect,_ color:UIColor){color.setFill();UIBezierPath(roundedRect:r,cornerRadius:7*scale).fill()}
    private func button(_ t:String,_ r:CGRect,_ hit:Hit,_ color:UIColor=UIColor(white:0.23,alpha:1),_ size:CGFloat=14){
        hits.append((r,hit));box(r.insetBy(dx:2,dy:2),color);label(t,r.insetBy(dx:5,dy:0),size,.white,true)
    }
    func point(_ n:Int)->CGPoint{
        if chapterMap {return screen(JungGu.district.nodes[n])}
        let p=sites[n];return CGPoint(x:map.minX+map.width*p.x/100,y:map.minY+map.height*p.y/100)
    }
    private func pos(_ u:Unit)->CGPoint {
        if chapterMap,let end=u.route.first {return streetPoint(u.at,end,u.progress)}
        let a=point(u.at),b=point(u.route.first ?? u.at)
        return CGPoint(x:a.x+(b.x-a.x)*u.progress,y:a.y+(b.y-a.y)*u.progress)
    }
    private func line(_ a:CGPoint,_ b:CGPoint,_ color:UIColor,_ width:CGFloat){
        let p=UIBezierPath();p.move(to:a);p.addLine(to:b);p.lineWidth=width*scale;color.setStroke();p.stroke()
    }
    private func dot(_ p:CGPoint,_ color:UIColor,_ r:CGFloat){
        let d=r*scale;color.setFill();UIBezierPath(ovalIn:CGRect(x:p.x-d,y:p.y-d,width:2*d,height:2*d)).fill()
    }
    private func scores(_ r:CGRect){
        func row(_ y:Double,_ h:Double,_ i:Int=0,_ n:Int=1)->CGRect{
            let w=r.width/CGFloat(n)
            return CGRect(x:r.minX+CGFloat(i)*w,y:r.minY+r.height*y,width:w,height:r.height*h)
        }
        button("경찰 기록",row(0,0.12,0,3),.police,police ? blue:.darkGray)
        button("도둑 기록",row(0,0.12,1,3),.thief,police ? .darkGray:red)
        button("돌아가기",row(0,0.12,2,3),.back)
        let list=Score.list().filter{$0.police==police && (archive ? $0.archived:(!$0.archived && $0.stage==stage))}
        let wins=list.filter{$0.wonRound && $0.minuteClock==true && $0.funded != true}
        let best=police ? wins.map{$0.minutes}.min().map(elapsedText) : wins.map{$0.netKRW}.max().map(KRW.format)
        let title=police ? "일반 최단 검거  ":"일반 최고 탈출액  "
        button(archive ? "이전 기록":stageTitle,row(0.13,0.10,0,4),.difficulty,.systemIndigo,13)
        label(title+(best ?? "—")+"    |    "+String(wins.count)+"승 / "+String(list.filter{$0.minuteClock==true && $0.funded != true}.count)+"판",row(0.13,0.10,1,4).union(row(0.13,0.10,3,4)),15,gold,true)
        if list.isEmpty {label("한 판을 마치면 여기에 기록이 남습니다",row(0.4,0.15),16)}
        for (i,s) in list.dropFirst(page*6).prefix(6).enumerated(){
            let y=0.24+Double(i)*0.10
            label((s.funded==true ? "[비상금] ":s.minuteClock==true ? "":"[이전] ")+s.place+" · "+s.file,row(y,0.09,0,3),13)
            label(s.result,row(y,0.09,1,3).union(row(y,0.09,2,3)),15,s.wonRound ? gold:muted)
        }
        if page>0 {button("이전",row(0.85,0.14,0,3),.page(-1))}
        label(String(page+1)+" / "+String(max(1,(list.count+5)/6)),row(0.85,0.14,1,3))
        if list.count>(page+1)*6 {button("다음",row(0.85,0.14,2,3),.page(1))}
    }
    private func showdown(_ g:Chase,_ rect:CGRect) {
        let r=rect.insetBy(dx:rect.width*0.05,dy:rect.height*0.025)
        let battle=g.rivals.match
        let tint=police ? blue:red
        func row(_ y:CGFloat,_ h:CGFloat)->CGRect {
            CGRect(x:r.minX,y:r.minY+r.height*y,width:r.width,height:r.height*h)
        }
        box(bounds,ink)
        label("심리전   \(g.rivals.round+1) / 3     ·     시간 정지     ·     "+(police ? "수사비 \(preciseWon(g.budget))":preciseWon(g.balance)),row(0,0.085),14,gold,true)
        label(battle.title,row(0.09,0.13),23,paper,true)
        let rule=police ? "도둑과 같은 곳을 고르면 경찰 승리":"경찰과 다른 곳을 고르면 도둑 승리"
        label(rule+"  ·  이긴 쪽만 효과 획득",row(0.225,0.085),14,paper)
        let tip=g.rivals.scanned ? "확인 완료 · 상대는 "+battle.lanes[g.rivals.opponent]:"상대 예상  "+battle.lanes[g.rivals.hint]+"  60%   /   "+battle.lanes[1-g.rivals.hint]+"  40%"
        label(tip,row(0.31,0.075),16,.systemMint,true)
        label("Q · "+g.ruling(.duel),row(0.385,0.06),12,gold)
        for i in 0...1 {
            let area=row(0.45,0.355)
            let card=CGRect(x:area.minX+CGFloat(i)*area.width/2,y:area.minY,width:area.width/2,height:area.height).insetBy(dx:4,dy:0)
            box(card,UIColor(white:0.16,alpha:1))
            hits.append((card,.choice(i)))
            let top=card.height*0.38
            let header=CGRect(x:card.minX,y:card.minY,width:card.width,height:top)
            box(header,tint)
            label(battle.lanes[i]+(g.recommendedLane==i ? "  ★":""),header,18,.white,true)
            let line=CGRect(x:card.minX+5,y:card.minY+top,width:card.width-10,height:card.height*0.3)
            label("성공   "+battle.reward(police,i),line,12,.systemMint,true)
            label("실패   "+battle.reward(!police,police ? 1-i:i),line.offsetBy(dx:0,dy:line.height),12,.systemOrange)
        }
        let fee=g.quote(police ? 1:2)
        let text=g.rivals.scanned ? "정보 확인 완료 · 위에서 선택":g.rivals.scoutUsed ? "정보원 사용 완료":g.canScout ? "정보원에게 상대 선택 확인 · 한 판 1회 · "+fee:"정보원 비용 부족 · "+fee
        if g.canScout {button(text,row(0.84,0.15),.insight,.systemIndigo,15)}
        else {label(text,row(0.84,0.15),14,muted)}
    }
    private func prize(_ n:Int){
        let p=point(n)
        ring(p,17,gold,3)
        let badge=CGRect(x:p.x-13*scale,y:p.y-28*scale,width:26*scale,height:16*scale)
        box(badge,gold);label("가방",badge,11,ink,true)
    }
    private func incident(_ g:Chase,_ card:Incident,_ r:CGRect){
        if card == .duel {showdown(g,r);return}
        let a=r.insetBy(dx:r.width*0.08,dy:r.height*0.07)
        func row(_ y:Double,_ h:Double)->CGRect{
            CGRect(x:a.minX,y:a.minY+y*a.height,width:a.width,height:a.height*h)
        }
        label("시간 정지   ·   "+elapsedText(g.minutes)+"   ·   "+(police ? "수사비 "+preciseWon(g.budget):"현금 "+preciseWon(g.balance)),row(0,0.13),15,gold)
        label(card == .phone ? "픽업 · "+g.quoteSource:card.title,row(0.125,0.115),19,paper,true)
        label("Q · "+g.ruling(card),row(0.24,0.09),14,.systemMint,true)
        let height=0.64/Double(g.options(card).count)
        for (i,item) in g.options(card).enumerated(){
            let enabled=g.affordable(item.1,police,broker:card == .phone)
            let fee=item.1==0 ? "" : "    −"+g.quote(item.1,broker:card == .phone)
            let line=row(0.34+Double(i)*height,height-0.012)
            if enabled {button(item.0+fee,line,.choice(i),police ? blue:.systemIndigo,15)}
            else {label(item.0+fee+" · 잔액 부족",line,14,muted)}
        }
    }
    private func phone(_ g:Chase,_ r:CGRect){
        let a=r.insetBy(dx:r.width*0.07,dy:r.height*0.025)
        func row(_ y:Double,_ h:Double)->CGRect{
            CGRect(x:a.minX,y:a.minY+y*a.height,width:a.width,height:h*a.height)
        }
        if g.confirmDiscard {
            label("휴대폰을 버릴까요?",row(0.07,0.18),21,paper,true)
            label("이 판에서는 재구매 불가 · 수신 불가 · ☎ 공중전화에서만 발신",row(0.28,0.16),15,gold,true)
            button("버리고 추적 끊기",row(0.49,0.20),.discard,red)
            button("휴대폰 유지",row(0.74,0.19),.phone)
            return
        }
        let mode=g.atBooth ? "☎ 공중전화":g.hasPhone ? "휴대폰":"휴대폰 없음"
        label(mode+" · 브로커 "+Market.percent(g.market.broker)+"   |   "+preciseWon(g.balance),row(0,0.11),20,paper,true)
        let notice=g.hasPhone ? (g.atBooth ? "☎ 통화 지점 비공개 · 휴대폰 지역 추적은 계속됩니다":"소지 중 지역 추적 · 휴대폰 통화 시 정확한 위치 공개"):"휴대폰 폐기 완료 · ☎ 지점에 도착하면 위치 공개 없이 발신"
        label(notice,row(0.11,0.10),14,gold,true)
        for (i,help) in Chase.help.enumerated(){
            let line=row(0.225+Double(i)*0.15,0.145)
            let name=i==0 && g.callMade ? "픽업 앞당기기":help.0
            let fee=i==0 ? "가격 확인":g.quote(Chase.fees[i],broker:true)
            if g.available(i) {
                button(name+" · "+fee+"   |   "+help.1,line,.ask(i),.systemIndigo,14)
            } else {
                let reason = !g.atBooth && !g.hasPhone ? "☎까지 이동하세요":!g.affordable(Chase.fees[i],false,broker:true) ? "잔액 부족":g.call != nil ? "추가 지원 사용 완료":i==0 ? "도착 6분 전까지만 가능":"체력이 가득 찼습니다"
                label(name+" · "+reason,line,14,muted)
            }
        }
        if g.hasPhone && !g.broke {button("휴대폰 버리기 · 재구매 불가",row(0.69,0.14),.discard,red,14)}
        else {label(g.broke ? "도주비 소진":"지역 추적 종료 · 브로커 수신 불가",row(0.69,0.14),14,gold)}
        button("돌아가기",row(0.85,0.14),.phone)
    }
    // Work backwards so a duplicate sighting never covers the newest point.
    static func echoDots(_ points:[CGPoint],scale:CGFloat,ages:[Double]=[])->[(point:CGPoint,radius:CGFloat,opacity:CGFloat)] {
        var kept=[Int]()
        for i in points.indices.reversed() {
            if let j=kept.last,hypot(points[i].x-points[j].x,points[i].y-points[j].y)<8*scale {continue}
            kept.append(i)
        }
        return kept.reversed().enumerated().map { rank,index in
            let strength=kept.count==1 ? 1 : CGFloat(rank)/CGFloat(kept.count-1)
            let age=ages.indices.contains(index) ? max(0,ages[index]):0
            let fade:CGFloat = index==points.count-1 ? 1 : max(0,1-CGFloat(age)/12)
            return (points[index],(3+6.5*strength)*fade,(0.32+0.68*strength)*fade)
        }
    }
    private func afterimages(_ steps:[Chase.Echo],minute:Double,lifetime:Double?=nil){
        guard let newest=steps.last else{return}
        let fade=lifetime.map{min(1,max(0,($0-(minute-(newest.sampledAt ?? minute)))/($0*0.35)))} ?? 1
        let ctx=UIGraphicsGetCurrentContext()
        ctx?.saveGState();ctx?.setAlpha(CGFloat(fade))
        defer {ctx?.restoreGState()}
        let points=steps.map { step -> CGPoint in
            if chapterMap {return streetPoint(step.a,step.b,step.progress)}
            let a=point(step.a),b=point(step.b)
            return CGPoint(x:a.x+(b.x-a.x)*step.progress,y:a.y+(b.y-a.y)*step.progress)
        }
        let dots=Self.echoDots(points,scale:scale,ages:steps.map{minute-($0.sampledAt ?? minute)})
        for (i,mark) in dots.enumerated(){
            let latest=i==dots.count-1
            dot(mark.point,ink.withAlphaComponent(0.85*mark.opacity),mark.radius+1.5)
            dot(mark.point,UIColor.systemPink.withAlphaComponent(mark.opacity),mark.radius)
            if latest {ring(mark.point,mark.radius+0.5,.white,1.4)}
        }
    }
    private func signalMarker(_ call:Chase.Call,_ t:Double){
        let p=pos(call.point), color=UIColor.systemOrange
        ring(p,15,color,2.5)
        dot(p,color,4)
        let width=82*scale
        let x=max(map.minX,min(map.maxX-width,p.x-width/2))
        let y=p.y+(p.y>map.midY ? -32:18)*scale
        let tag=CGRect(x:x,y:y,width:width,height:15*scale)
        box(tag,color)
        label((call.option == -2 ? "CCTV · ":"통화 · ")+String(Int(max(0,t-call.minute)))+"분 전",tag,11,ink,true)
    }
    private func lodgings(_ g:Chase,_ r:CGRect){
        func row(_ y:Double,_ h:Double,_ i:Int=0,_ n:Int=1)->CGRect {
            let w=r.width/CGFloat(n)
            return CGRect(x:r.minX+w*CGFloat(i),y:r.minY+r.height*y,width:w,height:r.height*h)
        }
        label((g.compulsory ? "체력 소진 · 휴식 필수":"쉴 곳 선택")+"    |    "+g.stamp+"    |    "+preciseWon(g.balance),row(0,0.12),18,gold,true)
        for (i,h) in [2,4,8].enumerated(){
            let pct=min(100,Int(g.energy+g.recoveryGain(g.time,g.time+Double(h*60))))
            button("\(h)시간 → 체력 \(pct)%",row(0.13,0.13,i,3),.hours(h),g.sleepLength==h ? blue:.darkGray)
        }
        for (i,b) in Chase.beds.enumerated(){
            let t=row(0.28+Double(i/2)*0.14,0.14,i%2,2)
            let cost=b.cost==0 ? "무료":preciseWon(b.cost)
            if i==5 && !g.plate {label("차박 · 차량 필요",t,14,muted);continue}
            if b.cost>=g.balance {label(b.name+" · 잔액 부족",t,14,muted);continue}
            button(b.name+"   "+cost+"   ·   신고 "+String(g.risk(i))+"%",t,.bed(i))
        }
        label(g.plate ? "차량 보유 중 · 번호판 제보로 수면이 중단될 수 있습니다":"숙소를 누르면 수면 시작 · 실제 1초에 1시간 회복",row(0.70,0.12),14,gold)
        button(g.hidden>g.time ? "변장 중 · 신고 위험 감소":"변장 −"+preciseWon(g.cost(2)),row(0.83,0.15,0,3),.action(0))
        button(g.plate ? "차량 버리기":g.vehicleTaken ? "차량 없음":g.prepared ? "준비 차량 탑승":"차량 절도 +12%",row(0.83,0.15,1,3),.vehicle)
        if !g.compulsory {button("돌아가기",row(0.83,0.15,2,3),.rest)}
    }
    private func kitView(_ g:Chase,_ r:CGRect) {
        let a=r.insetBy(dx:r.width*0.07,dy:r.height*0.05)
        func row(_ y:Double,_ h:Double)->CGRect{
            CGRect(x:a.minX,y:a.minY+y*a.height,width:a.width,height:h*a.height)
        }
        let money=police ? "수사비 "+preciseWon(g.budget):"현금 "+preciseWon(g.balance)
        label("장비 "+Market.percent(g.market.gear)+" · 각 1회    |    "+money,row(0,0.11),18,gold,true)
        let status=g.eventBanner.isEmpty ? "진행 중인 도시 사건 없음":g.eventBanner
        label(status+"    ·    시간 정지",row(0.11,0.11),14,.systemCyan)
        for i in 0...2 {
            let id=i+(police ? 0:3)
            let item=Chase.kit[id]
            let text=item.0+"  −"+g.quote(item.1)+"    ·    "+item.2
            let line=row(0.24+Double(i)*0.18,0.16)
            if g.spent.contains(id) {label(item.0+" · 사용 완료",line,14,muted)}
            else {button(text,line,.equip(id),.systemIndigo,14)}
        }
        button("지도로 돌아가기",row(0.81,0.17),.kit)
    }
    private func qPanel(_ g:Chase,_ r:CGRect){
        let a=r.insetBy(dx:r.width*0.09,dy:r.height*0.025)
        func row(_ y:CGFloat,_ h:CGFloat)->CGRect {
            CGRect(x:a.minX,y:a.minY+y*a.height,width:a.width,height:h*a.height)
        }
        let q=g.coach
        let trend=g.bias>0 ? "지원 기회 증가":g.bias<0 ? "난관 증가":"기본 확률"
        label("중재자 Q   ·   시간 정지   ·   "+trend,row(0,0.075),17,gold,true)
        label(g.marketSummary,row(0.075,0.07),13,.systemMint,true)
        label("무료 \(q.remaining)회 남음   ·   추가 \(q.paid)/3회 사용   ·   비상금 \(won(wallet.credits))",row(0.145,0.065),13,muted)
        if let tip=q.tip,tip.time==g.time {
            let subject=g.police ? "도둑":"형사 1명 이상"
            label("10분 뒤 "+subject+" 예상 위치   ·   "+tip.outlook,row(0.21,0.085),15,gold,true)
            label("256회 예측  ·  접촉은 10분 내 같은 지점에 가까워진 비율입니다.",row(0.295,0.07),13,muted)
            for (index,plan) in [tip.first,tip.second].enumerated() {
                let line=(index==0 ? "추천  ":"대안  ")+plan.name+"   ·   접촉 "+String(plan.contact)+"%   ·   "+plan.directions
                let warning=plan.warning.isEmpty ? "":"   ⚠ "+plan.warning
                button(line+warning,row(index==0 ? 0.37:0.505,0.13),index==0 ? .qApply:.qOther,index==0 ? .systemTeal:.systemIndigo,15)
            }
            label(g.explainQ(tip),row(0.64,0.08),14,gold,true)
            label("작전을 누르면 즉시 적용됩니다. 돌아가면 기존 명령을 유지합니다.",row(0.72,0.075),13,muted)
        } else {
            label(g.briefingQ,row(0.23,0.12),17,paper,true)
            if q.used>=Mediator.limit {
                label("이번 판의 작전 추천을 모두 사용했습니다.",row(0.42,0.12),16)
            } else if g.candidateQ()==nil {
                label("지금은 새 작전이 없습니다. 이동하거나 새 단서를 기다려 주세요.",row(0.42,0.12),15)
            } else {
                let paid=q.remaining==0
                label(qError ? "잔액을 확인해 주세요. 비상금 메뉴에서 충전할 수 있습니다." :
                    paid ? "열람 시 \(won(ReserveLedger.hintPrice)) 차감 · 미적용도 사용 처리 · 시간 재개 시 만료 · 일반 기록 제외" :
                    g.police ? "공개된 단서와 도착 시간을 비교해 형사를 배치합니다.":"검문과 경찰 도착 시간을 비교해 다음 경로를 추천합니다.",row(0.38,0.13),15,gold)
                if paid && qConfirm {
                    button("비상금 \(won(ReserveLedger.hintPrice)) 사용 확정",row(0.56,0.16),.qSpend,.systemTeal,17)
                } else {
                    button(paid ? "추가 추천 구매 · 비상금 \(won(ReserveLedger.hintPrice))":"무료 작전 추천 받기",row(0.58,0.16),.qAsk,.systemIndigo,17)
                }
            }
        }
        button("지도로 돌아가기",row(0.81,0.16),.qOpen,.darkGray,16)
    }
    private func reserveShop(_ r:CGRect){
        let a=r.insetBy(dx:r.width*0.10,dy:r.height*0.02)
        func row(_ y:CGFloat,_ h:CGFloat)->CGRect {
            CGRect(x:a.minX,y:a.minY+y*a.height,width:a.width,height:h*a.height)
        }
        label("비상금  \(won(wallet.credits))   ·   \(wallet.credits/ReserveLedger.draw)판분",row(0,0.12),21,gold,true)
        label("한 판 지원 · 비상금에서 \(won(ReserveLedger.draw))을 수사비 또는 도주비로 전환",row(0.12,0.09),15,paper,true)
        label(sceneIndex != nil ? "중구 · 수사비 또는 도주비에 비상금을 더합니다.":"기동과 골목 작전 동시 강화 · 추가 출구는 브로커에게 별도 요청",row(0.21,0.08),14)
        label("한 판에 한 번 · 사용 후 중도 종료해도 차감 · 승리 보장 없음",row(0.29,0.08),13,muted)
        let active=game?.funded==true
        if active || game?.broke==true {
            label(active ? "이번 판 지원 적용 중":"도주비 소진 후에는 사용 불가",row(0.39,0.14),16,gold)
        } else if wallet.credits>=ReserveLedger.draw {
            let use=game != nil ? "이번 판에 비상금 \(won(ReserveLedger.draw)) 사용":armed ? "다음 판 지원 예약 취소":"다음 한 판에 \(won(ReserveLedger.draw)) 사용 · 시작할 때 차감"
            button(use,row(0.39,0.14),.redeem,.systemTeal,16)
        } else {label("잔액이 \(won(ReserveLedger.draw)) 이상이면 사용할 수 있습니다",row(0.39,0.14),14,muted)}
        if wallet.busy {label(wallet.status,row(0.55,0.14),15)}
        else if let product=wallet.product {
            button("비상금 \(won(ReserveLedger.pack)) · 한 판 지원 10회분 구매   "+product.displayPrice,row(0.55,0.14),.buy,.systemIndigo,16)
        } else {button("상품 다시 불러오기",row(0.55,0.14),.buy,.darkGray,14)}
        label(wallet.busy ? "":wallet.status,row(0.69,0.07),13,gold)
        label("Q 추가 추천은 회당 \(won(ReserveLedger.hintPrice)) · 기기 전용 · 사용 시 일반 최고 기록 제외",row(0.76,0.08),13,muted)
        button("돌아가기",row(0.85,0.14),.reserve,.darkGray,15)
    }
    private func stageMenu(_ r:CGRect){
        let a=r.insetBy(dx:r.width*0.16,dy:r.height*0.03)
        func line(_ y:CGFloat,_ h:CGFloat)->CGRect {
            CGRect(x:a.minX,y:a.minY+a.height*y,width:a.width,height:a.height*h)
        }
        label(history ? "기록 조회":"난이도 선택",line(0,0.11),20,gold,true)
        label(sceneIndex != nil ? "상대의 추격 속도와 지원팀 합류 시간이 달라집니다.":"최근 20판에 따라 시세가 최대 ±30% 변하고 보급 순서가 바뀝니다. 실제 결제액은 고정됩니다.",line(0.11,0.08),14)
        for i in 0..<5 {
            let text="\(i+1)단계   "+Chase.ranks[i]+"    ·    상대 판단 간격 "+String(Chase.reviewIntervals[i])+"분"
            button(sceneIndex != nil ? String(i+1)+"단계   "+Chase.ranks[i]:text,line(0.20+CGFloat(i)*0.123,0.12),.rank(i+1),stage==i+1 ? .systemTeal:.darkGray,15)
        }
        if history {button("이전 버전 기록",line(0.83,0.14),.rank(0),.systemIndigo)}
        else {button("돌아가기",line(0.83,0.14),.difficulty,.systemIndigo)}
    }
    private func setup(_ r:CGRect){
        let a=r.insetBy(dx:r.width*0.12,dy:0)
        func row(_ y:Double,_ h:Double,_ i:Int=0,_ n:Int=1)->CGRect{
            let w=a.width/CGFloat(n)
            return CGRect(x:a.minX+w*CGFloat(i),y:a.minY+a.height*y,width:w,height:a.height*h)
        }
        button("‹  가가 가가?",row(0,0.14,1,5),.home,.darkGray,14)
        button(armed ? "비상금 예약 ✓":"비상금 \(won(wallet.credits))",row(0,0.14,2,5),.reserve,.systemTeal,13)
        button(stageTitle+" ▾",row(0,0.14,3,5),.difficulty,.systemIndigo,13)
        if FileManager.default.fileExists(atPath:ReplayFrame.url.path) {
            button("최근 복기",row(0,0.14,0,5),.review(0),.systemIndigo,13)
        }
        button("내 기록",row(0,0.14,4,5),.records)
        button("경찰 · 검거",row(0.15,0.14,0,2),.police,police ? blue:.darkGray)
        button("도둑 · 탈출",row(0.15,0.14,1,2),.thief,police ? .darkGray:red)
        let bonus=armed ? "기동 + 골목 강화":tactic == .mobility ? "기동 · 이동과 발견":"골목 · 추격과 회피"
        let funds=Chase.allowance(count)-(shifts==3 ? 1:0)
        button("작전  ↻  "+bonus,row(0.29,0.09,0,2),.tactic,.darkGray,12)
        label((level<4 ? "도둑 3구간 무료":"상대는 두 작전 사용")+" · 수사비 "+won(funds),row(0.29,0.09,1,2),12,muted)
        for i in 0..<3 {button("\(i+2)명",row(0.38,0.13,i,3),.count(i+2),count==i+2 ? blue:.darkGray)}
        let f=cases[level]
        button("‹",row(0.53,0.14,0,6),.level(-1),.darkGray,24)
        label("\(level+1) / 10   \(f.name)  ·  \(f.mode)",row(0.53,0.14).insetBy(dx:a.width/6,dy:0),16)
        button("›",row(0.53,0.14,5,6),.level(1),.darkGray,24)
        let start=times[startSlot]
        button(String(format:"시작 %02d:%02d  ↻",start/60,start%60),row(0.68,0.13,0,2),.clockStart,.systemIndigo)
        button("\(shifts)교대 · \(24/shifts)시간 근무  ↻",row(0.68,0.13,1,2),.shift,.systemIndigo)
        let mainAction=police ? "신고 접수  →  출동" : "지도에서 범행 장소 선택"
        button(mainAction,row(0.82,0.16,0,2),.start,police ? blue:red,16)
        button("북구청 도전 · 4명 · 23:40",row(0.82,0.16,1,2),.challenge,.systemIndigo,14)

    }
    private func ring(_ p:CGPoint,_ radius:CGFloat,_ color:UIColor,_ width:CGFloat){
        let d=radius*scale
        let circle=UIBezierPath(ovalIn:CGRect(x:p.x-d,y:p.y-d,width:2*d,height:2*d))
        color.setStroke();circle.lineWidth=width*scale;circle.stroke()
    }
    private func arrow(_ p:CGPoint,_ q:CGPoint,_ color:UIColor){
        let a=atan2(q.y-p.y,q.x-p.x)
        let tip=CGPoint(x:p.x+(q.x-p.x)*0.65,y:p.y+(q.y-p.y)*0.65)
        for angle in [a-0.55,a+0.55] {
            line(tip,CGPoint(x:tip.x-9*scale*cos(angle),y:tip.y-9*scale*sin(angle)),color,2.6)
        }
    }
    private func drawRoads(_ g:Chase?,_ guide:(node:Int,route:[Int])?){
        if chapterMap {drawDistrict(g,guide);return}
        let junction=g?.junction
        for active in [false,true] {
            for e in paths {
                let near=junction.map{e.next($0) != nil} ?? false
                guard active==near else{continue}
                let a=point(e.a),b=point(e.b)
                let c=colors[g?.transport(e,at:g?.time ?? 0) ?? e.kind].withAlphaComponent(g==nil ? 0.75 : near ? 1:0.27)
                line(a,b,c,near ? 5:2)
            }
        }
        guard let g else{return}
        let u=g.focus
        var prev=pos(u)
        for n in u.waypoints {
            line(prev,point(n),paper,2.6)
            arrow(prev,point(n),paper)
            prev=point(n)
        }
        if let guide, u.goal != guide.node {
            let color=police ? UIColor.systemPink:gold
            var p=pos(u)
            for n in guide.route {
                let q=point(n)
                let path=UIBezierPath()
                path.move(to:p);path.addLine(to:q);path.lineWidth=2*scale
                path.setLineDash([5*scale,4*scale],count:2,phase:0)
                color.setStroke();path.stroke()
                arrow(p,q,color);p=q
            }
        }
        for e in paths where e.next(g.junction) != nil {
            guard g.fastest(e.a,e.b,police).kind==e.kind else{continue}
            let a=point(e.a),b=point(e.b)
            let jam=g.congested(e,at:g.time) && (police || g.seconds(e,false)>g.seconds(e,false,at:g.time+12))
            let t=String(format:"%.1f분",g.seconds(e,police))
            let w:CGFloat=(jam ? 52:34)*scale
            let marked = !g.chapter && Chase.cameras.contains(e.corridor) || g.posts[e.corridor] != nil
            let badge=CGRect(x:(a.x+b.x)/2-w/2,y:(a.y+b.y)/2-(marked ? 22:7)*scale,width:w,height:14*scale)
            box(badge,jam ? .systemRed:ink)
            label((jam ? "정체 ":"")+t,badge,10,jam ? .white:colors[g.transport(e,at:g.time)],true)
        }
    }
    private func roadBadges(_ posts:[Corridor:Double],_ t:Double){
        guard !chapterMap else{return}
        for edge in Chase.cameras.union(posts.keys) {
            let a=point(edge.a),b=point(edge.b)
            let mid=CGPoint(x:(a.x+b.x)/2,y:(a.y+b.y)/2)
            let remaining=posts[edge].map{Int(ceil($0-t))}
            if remaining != nil {line(a,b,red.withAlphaComponent(0.78),4)}
            let camera=Chase.cameras.contains(edge)
            let title=(camera ? "C":"")+(remaining.map{"검"+String($0)} ?? "")
            let w=CGFloat(remaining==nil ? 14:camera ? 38:31)*scale
            let badge=CGRect(x:mid.x-w/2,y:mid.y-7*scale,width:w,height:14*scale)
            box(badge,remaining==nil ? gold:red)
            label(title,badge,10,remaining==nil ? ink:paper,true)
        }
    }
    private func markGuide(_ g:Chase,_ n:Int){
        let p=point(n), tint=police ? UIColor.systemPink:gold
        let wave=CGFloat((sin(g.time*4)+1)/2)
        dot(p,tint.withAlphaComponent(0.19),20+wave*6)
        ring(p,15,tint,2.6)
        ring(p,20+wave*6,tint.withAlphaComponent(0.75-wave*0.45),2)
        let title=police ? (g.liveRoads && g.seesRunner ? "실시간":g.echoNode != nil ? "잔상":g.reportLabel=="범행 신고" ? "신고":"목격") : "합류"
        let caption=title+" · "+(chapterMap ? mapTitle(n):sites[n].name)
        let w=chapterMap ? mapWidth(caption):84*scale
        let shift:CGFloat = chapterMap && g.liveRoads && n==3 && wideCity ? -46*scale:0
        let x=min(map.maxX-w+8*scale,max(map.minX-8*scale,p.x-w/2+shift))
        let below = chapterMap ? JungGu.stations.contains(n) || (n==2 && cityFrame.width>cityFrame.height*2) || p.y<map.minY+36*scale : p.y<map.minY+36*scale
        let y=min(map.maxY-22*scale,p.y+(below ? 14:-38)*scale)
        let banner=CGRect(x:x,y:y,width:w,height:20*scale)
        if chapterMap && g.liveRoads {
            guideLabel=(n,caption,tint);return
        } else {
            box(banner,tint)
            label(caption,banner.insetBy(dx:3,dy:0),12,police ? .white:ink,true)
        }
        hits.append((banner,.node(n)))
    }
    private func drawAlley(_ a:Alley,_ g:Chase,_ r:CGRect){
        let side=r.width*0.245
        let cols=CGFloat(a.cols),rows=CGFloat(a.rows)
        let cell=min((r.width-side-14)/cols,(r.height-12)/rows)
        let grid=CGRect(x:r.minX+(r.width-side-cols*cell)/2,y:r.midY-cell*rows/2,width:cols*cell,height:rows*cell)
        func tile(_ n:Int)->CGRect {
            CGRect(x:grid.minX+CGFloat(n%a.cols)*cell,y:grid.minY+CGFloat(n/a.cols)*cell,width:cell,height:cell)
        }
        func center(_ n:Int)->CGPoint {let t=tile(n);return CGPoint(x:t.midX,y:t.midY)}
        func row(_ y:CGFloat,_ h:CGFloat)->CGRect {
            CGRect(x:r.maxX-side,y:r.minY+r.height*y,width:side,height:h*r.height)
        }
        box(grid,UIColor(white:0.31,alpha:1))
        for n in 0..<(a.cols*a.rows) {
            let t=tile(n)
            if a.walls.contains(n) {
                box(t.insetBy(dx:1,dy:1),UIColor(white:0.065,alpha:1))
                continue
            }
            hits.append((t,.tile(n)))
            dot(center(n),muted,1.7)
            if a.gates.contains(n){
                let closed=a.closedGate==n
                let warn=a.shutter==n && a.elapsed<1.4
                box(t.insetBy(dx:3,dy:3),closed ? red:warn ? .systemOrange:gold)
                label(closed ? "폐쇄":warn ? "곧 닫힘":"출구",t,13,closed ? .white:ink,true)
            }
        }
        var p=center(a.player)
        for n in a.planned {
            line(p,center(n),paper,2);p=center(n)
        }
        if let target=a.planned.last {ring(center(target),cell*0.38/scale,paper,2)}
        func piece(_ n:Int,_ color:UIColor,_ title:String,_ selected:Bool){
            let radius=cell*0.34/scale
            if selected {dot(center(n),paper,radius+3)}
            if g.chapter {
                figure(CGPoint(x:center(n).x,y:center(n).y+cell*0.42),cell*0.87,cop:color != red,mask:color==red && g.hidden>g.time,moving:a.phase != .surround,fast:true,sweat:color==red)
                return
            }
            dot(center(n),color,radius)
            label(title,tile(n).insetBy(dx:cell*0.22,dy:0),13,.white,true)
        }
        if a.activeBackup {piece(a.partner,.systemIndigo,"지원",false)}
        piece(a.officer,blue,police ? "나":"형사",police)
        piece(a.runner,red,police ? "도둑":"나",!police)
        if a.slipping {ring(center(a.runner),cell*0.43/scale,.systemMint,3)}
        let pinned=a.phase == .surround
        let title=pinned ? "포위 · 체포 중":g.openingCrowd ? "새벽 인파 · 출구 추가":g.reportLabel.hasPrefix("검문") ? "검문 적발":"골목 추격"
        label(sites[g.thief.at].name+" · "+title,row(0,0.13),16,gold,true)
        let left=pinned ? 0.75-a.held:a.deadline-a.elapsed
        let remaining=String(format:"%.1f초",max(0,left)*Chase.secondsPerMinute)
        let timer=a.immobile && !pinned ? "도주비 소진" : (pinned ? "체포까지 ":"놓치기까지 ")+remaining
        label(timer,row(0.14,0.10),15,paper,true)
        let track=row(0.25,0.02)
        box(track,.darkGray)
        var fill=track
        fill.size.width*=CGFloat(pinned ? a.held/0.75 : max(0,1-a.elapsed/a.deadline))
        box(fill,pinned ? blue:gold)
        label(police ? "도둑 터치 · 자동 추격":"노란 출구를 터치하세요",row(0.31,0.09),14,paper,true)
        let advice=pinned ? "Q · 포위 유지 시 체포":a.closedGate != nil ? "Q · 닫힌 출구 확인":police ? "Q · 길 터치로 길목 선점":"Q · 길 터치로 방향 전환"
        if police {
            label(advice,row(0.41,0.09),14,gold,true)
            label(a.activeBackup ? "지원 형사 합류":"지원 형사 출동 중",row(0.54,0.09),13,.systemCyan)
        } else {
            let ready=a.retreatTile != nil
            let hint=a.slipping ? "변장 성공 · 지금 이동하세요":ready ? "Q · 변장하면 형사를 지나칠 수 있어요":advice
            label(hint,row(0.41,0.085),13,gold,true)
            if a.slipped {
                label(a.slipping ? itemNotice:"변장 유턴 사용 완료",row(0.50,0.13),13,.systemMint,true)
            } else if g.cooling {
                label("변장 대기 · \(g.maskWait)분",row(0.50,0.13),13,gold)
            } else if ready && g.balance>g.turnFee {
                button("변장 유턴 · "+(g.turnFee==0 ? "무료":preciseWon(g.turnFee))+" · 1회",row(0.50,0.13),.disguisedTurn,.systemTeal,14)
            } else {
                label(g.balance<=g.turnFee ? "변장 유턴 · 도주비 부족":"이동 후 변장 유턴 가능",row(0.50,0.13),13,paper)
            }
        }
        if a.canSprint {button("전력 질주 · 1회",row(0.635,0.13),.sprint,.systemTeal,14)}
        else {label(a.sprinting ? "질주 중":"질주 종료",row(0.635,0.13),13,gold)}
        if g.chapter && !police && !g.trickUsed && !g.broke {
            button("연막 · 1.5초 정지",row(0.77,0.13),.distract,.systemIndigo,14)
        } else if a.smokeLeft>0 {
            label(String(format:"연막 %.1f초 · 이동하세요",a.smokeLeft),row(0.77,0.13),15,.systemMint,true)
        }
        label("골목 ×1 고정 · 지도 ×"+String(g.rate),row(0.90,0.09),13,gold,true)
    }
    private var replay=[ReplayFrame](), cursor=0.0, playing=false, replaySpeed=1
    private var replayFailed=false
    private func replayAction(_ action:Int){
        if action==0 {
            replay=game?.film ?? ReplayFrame.load()
            cursor=0;playing=true;replaySpeed=1
            return
        }
        guard !replay.isEmpty else{return}
        let index=Int(cursor)
        switch action {
        case 1:
            if index==replay.count-1 {cursor=0;playing=true}
            else {playing.toggle()}
        case 2: replaySpeed=replaySpeed==4 ? 1:replaySpeed*2
        case 3:
            cursor=Double(replay.indices.last{$0<index && !replay[$0].event.isEmpty} ?? 0)
            playing=false
        case 4:
            cursor=Double(replay.indices.first{$0>index && !replay[$0].event.isEmpty} ?? replay.count-1)
            playing=false
        default: replay=[];playing=false
        }
    }
    private func drawReplay(_ r:CGRect){
        let idx=Int(cursor),f=replay[idx]
        let width=r.width*0.26
        func row(_ y:CGFloat,_ h:CGFloat,_ i:Int=0,_ n:Int=1)->CGRect{
            let w=width/CGFloat(n)
            return CGRect(x:r.maxX-width+CGFloat(i)*w,y:r.minY+y*r.height,width:w,height:h*r.height)
        }
        let field=CGRect(x:r.minX,y:r.minY,width:r.width-width-8,height:r.height*0.86)
        box(field,f.night ? UIColor(red:0.035,green:0.075,blue:0.17,alpha:1):UIColor(red:0.14,green:0.26,blue:0.29,alpha:1))
        map=field.insetBy(dx:14*scale,dy:10*scale)
        if let a=f.alley {
            let maps=f.alleyColumns==11 ? Alley.cityLayouts:Alley.layouts
            let layout=maps[a[3]%maps.count],cols=layout[0].count
            let cells=Array(layout.joined())
            let size=min(field.width/CGFloat(cols),field.height/CGFloat(layout.count))
            for n in cells.indices {
                let x=field.midX+CGFloat(n%cols-cols/2)*size,y=field.midY+CGFloat(n/cols-layout.count/2)*size
                let cell=CGRect(x:x-size/2,y:y-size/2,width:size,height:size)
                if cells[n]=="#" {box(cell,ink)}
                else if n==f.closedGate {box(cell,red);label("폐쇄",cell,13,paper)}
                else if n==0 || n==cells.count-1 || (f.shortcut==true && n==cols/2) || (f.sideDoor==true && n==cols-1) {label("출구",cell,13,gold)}
                for i in 0...2 where a[i]==n {
                    dot(CGPoint(x:x,y:y),[blue,red,.systemIndigo][i],size*0.38/scale)
                    label(["형사","도둑","지원"][i],cell,12,paper,true)
                }
            }
        } else {
            drawRoads(nil,nil)
            var previous=pos(replay[0].thief)
            for j in 0...idx {
                let p=pos(replay[j].thief)
                if previous != p {line(previous,p,red,3)}
                previous=p
            }
            for (i,p) in sites.enumerated() where !chapterMap || i<7 {
                let v=point(i)
                dot(v,paper,3)
                let t=CGRect(x:v.x-26*scale,y:v.y+6*scale,width:52*scale,height:14*scale)
                box(t,ink);label(p.name,t,11)
            }
            if let n=f.prize {prize(n)}
            if let posts=f.posts {roadBadges(posts,f.minute)}
            if let trail=f.echoes {afterimages(trail,minute:f.minute)}
            if let camera=f.camera {signalMarker(camera,f.minute)}
            if let fix=f.signal {signalMarker(fix,f.minute)}
            ring(point(f.clue),14,.systemPink,2)
            for (i,u) in f.cops.enumerated(){
                let p=pos(u);dot(p,blue,10)
                label(String(i+1),CGRect(x:p.x-8*scale,y:p.y-8*scale,width:16*scale,height:16*scale),12,paper,true)
            }
            if let car=f.car {ring(pos(car),12,gold,4)}
            dot(pos(f.thief),paper,8);dot(pos(f.thief),red,6)
        }
        label("다시보기 · "+f.stamp,row(0,0.10),15,gold,true)
        label(f.alley != nil ? "골목 추격" : "도둑 · "+sites[f.thief.at].name,row(0.1,0.09),15,paper,true)
        let events=replay[...idx].reversed().lazy.filter{!$0.event.isEmpty}.prefix(4)
        for (i,event) in events.enumerated(){
            label(event.event,row(0.20+CGFloat(i)*0.077,0.076),13,i==0 ? gold:muted,i==0)
        }
        button("‹ 이전 사건",row(0.53,0.13,0,2),.review(3),.darkGray,12)
        button("다음 사건 ›",row(0.53,0.13,1,2),.review(4),.darkGray,12)
        let toggle=idx==replay.count-1 ? "처음부터":playing ? "일시정지":"재생"
        button(toggle,row(0.67,0.14,0,2),.review(1),blue,13)
        button("×"+String(replaySpeed),row(0.67,0.14,1,2),.review(2))
        button("닫기",row(0.83,0.15),.review(5))
        let bar=CGRect(x:field.minX,y:field.maxY,width:field.width,height:r.height*0.14)
        hits.append((bar,.scrub))
        let start=bar.minX+10*scale,end=bar.maxX-10*scale
        let head=start+(end-start)*CGFloat(idx)/CGFloat(max(1,replay.count-1))
        let a=CGPoint(x:start,y:bar.midY),b=CGPoint(x:head,y:bar.midY)
        line(a,CGPoint(x:end,y:bar.midY),muted,3);line(a,b,gold,4);dot(b,gold,7)
    }
    private func seek(_ p:CGPoint){
        guard !replay.isEmpty,let r=hits.first(where:{$0.1 == .scrub})?.0 else{return}
        let t=(p.x-r.minX-10*scale)/(r.width-20*scale)
        cursor=Double(max(0,min(1,t)))*Double(replay.count-1)
        playing=false;setNeedsDisplay()
    }
    override func draw(_ rect:CGRect){
        districtLabelFrames.removeAll(keepingCapacity:true);guideLabel=nil
        hits.removeAll();overlayStart=nil;qTarget=nil
        let r=bounds.inset(by:safeAreaInsets).insetBy(dx:5,dy:3)
        scale=min(r.width/720,r.height/335,1.6)
        if !replay.isEmpty {drawReplay(r);return}
        if home {chapterHome(r);return}
        if let index=sceneIndex {
            if choosingStage {stageMenu(r)}
            else if shopping {reserveShop(r)}
            else {chapterIntro(index,r)}
            return
        }
        if let g=game,g.chapter {
            if leaving || chapterHelp {chapterPause(g,r);return}
            if g.outcome != nil {chapterEnd(g,r);return}
        }
        if choosingStage {stageMenu(r);return}
        if qOpen,let g=game {qPanel(g,r);return}
        if shopping {reserveShop(r);return}
        if let g=game {
            let base=UIColor(red:0.035,green:0.075,blue:0.17,alpha:1)
            let daytime=UIColor(red:0.14,green:0.26,blue:0.29,alpha:1)
            (g.night ? base:daytime).setFill()
            UIRectFill(bounds)
            if g.phoneOpen {phone(g,r);return}
            if g.kitOpen {kitView(g,r);return}
            if g.restMenu {lodgings(g,r);return}
        }
        if history {scores(r);return}
        if let g=game,let card=g.card {incident(g,card,r);return}
        if let g=game,let a=g.alley,zoom<=0 {drawAlley(a,g,r);return}
        guard game != nil || picking else{setup(r);return}
        let side=r.width*0.265, left=chapterMap ? r.width:r.width-side-6
        func panel(_ y:Double,_ h:Double,_ i:Int=0,_ n:Int=1)->CGRect{
            let w=side/CGFloat(n)
            return CGRect(x:r.maxX-side+CGFloat(i)*w,y:r.minY+r.height*y,width:w,height:r.height*h)
        }
        func bar(_ y:Double,_ h:Double)->CGRect{CGRect(x:r.minX,y:r.minY+y*r.height,width:left,height:h*r.height)}
        let header=max(44,32*scale),footer=max(44,34*scale)
        map=chapterMap ? CGRect(x:r.minX,y:r.minY+header,width:r.width,height:r.height-header-footer):bar(0.13,0.72).insetBy(dx:12*scale,dy:0)
        if zoom>0,let g=game,let ctx=UIGraphicsGetCurrentContext() {
            let progress=CGFloat(1-zoom/0.65)
            let origin=pos(g.thief)
            let factor=1+progress*progress*4
            ctx.saveGState()
            ctx.translateBy(x:origin.x+(r.midX-origin.x)*progress,y:origin.y+(r.midY-origin.y)*progress)
            ctx.scaleBy(x:factor,y:factor)
            ctx.translateBy(x:-origin.x,y:-origin.y)
        }
        let live=game?.outcome==nil ? game:nil
        let guide=live?.guidance()
        drawRoads(live,guide)
        if let live {roadBadges(live.posts,live.time)}
        if placing,let start=postStart {
            for e in live?.roadLinks ?? Chase.streets where e.touches(start) {
                line(point(e.a),point(e.b),.systemCyan,3)
            }
        }
        if let g=game,g.outcome != nil {
            for (a,b) in zip(g.path,g.path.dropFirst()){line(point(a),point(b),red,4)}
        }
        let neighbors=Set(paths.compactMap{$0.next(live?.junction ?? -1)})
        for (i,p) in sites.enumerated() where !chapterMap || i<7 {
            let pt=point(i),gate=exits.contains(i)
            let bright=live==nil || neighbors.contains(i) || i==live?.junction || i==guide?.node || i==live?.focus.goal
            let c:UIColor=bright ? (i==0 ? .systemCyan : gate && picking ? muted:paper) : paper.withAlphaComponent(chapterMap ? 0.72:0.48)
            let spot=CGRect(x:pt.x-22*scale,y:pt.y-16*scale,width:44*scale,height:44*scale)
            hits.append((spot,.node(i)))
            if let g=live,police,i != g.last,let until=g.recent[i],until>g.time {
                ring(pt,10,UIColor.systemPink.withAlphaComponent((until-g.time)/14),3)
            }
            if placing,let start=postStart {
                if start==i {ring(pt,12,gold,3)}
                else if live?.roadLinks.contains(Corridor(start,i))==true {ring(pt,10,.systemCyan,3)}
            }
            if i==preview {dot(pt,red,11)}
            if !chapterMap {
                if neighbors.contains(i) {ring(pt,8,paper,1.5)}
                dot(pt,c,5)
            }
            if chapterMap && live?.liveRoads==true {continue}
            let span:CGFloat=chapterMap ? (i==0 ? 76:54):54
            let shift:CGFloat = chapterMap && i==0 ? -58:0
            let area=CGRect(x:pt.x+(shift-span/2)*scale,y:pt.y+(chapterMap ? (i==0 ? -16:12):7)*scale,width:span*scale,height:(chapterMap ? 21:15)*scale)
            if chapterMap && guide?.node==i && game?.blocked[i]==nil {continue}
            if chapterMap {hits.append((area,.node(i)))}
            let title=game?.blocked[i].map{"통제 \(Int(ceil($0-(game?.time ?? 0))))"} ?? p.name
            box(area,ink.withAlphaComponent(0.88))
            label(title,area,chapterMap ? 14:11,c,true)
            if !chapterMap && Chase.booths.contains(i) {
                let badge=CGRect(x:pt.x+7*scale,y:pt.y-14*scale,width:15*scale,height:15*scale)
                box(badge,.systemMint)
                label("☎",badge,13,ink,true)
            }
        }
        if placing,let g=live {
            if g.chapter {drawTraffic(g);postPicker(g,r);return}
            let title=postStart.map{sites[$0].name+"에서 연결된 하늘색 지점을 선택"} ?? "검문할 도로의 첫 지점을 선택"
            label("시간 정지 · "+title,bar(0,0.12),17,gold,true)
            label("노란 C는 CCTV · 빨간 선은 검문 중 · 지하철 제외",bar(0.88,0.10),14)
            label("도로 검문  \(g.posts.count)/3",panel(0,0.12),18,paper,true)
            label("수사비 \(preciseWon(g.budget)) · 설치 −\(preciseWon(g.cost(Chase.postFee))) · 18분",panel(0.12,0.11),14,gold)
            for (i,item) in g.posts.sorted(by:{$0.value<$1.value}).enumerated(){
                label(item.key.name+" · "+String(Int(ceil(item.value-g.time)))+"분",panel(0.25+Double(i)*0.1,0.1),13)
            }
            label(g.message,panel(0.56,0.12),13,gold)
            button("다시 선택",panel(0.70,0.13),.node(-2),.systemIndigo)
            button("취소",panel(0.84,0.15),.postMode,.darkGray)
            return
        }
        for i in labels.indices where !chapterMap {
            var a=bar(0.92,0.08);if let live,live.focus.progress>0 {a.size.width*=0.73};a.size.width/=7;a.origin.x+=CGFloat(i)*a.width
            let dark=live?.night==true
            let carFactor:Double = !police && live?.plate==true && i != 2 ? 0.85:1
            let duration=Chase.segmentTimes[i]*carFactor*(dark && i != 1 && i != 2 ? 0.78:1)
            let title=(live?.closed==true && (i==1 || i==2)) ? labels[i]+" 종료" : labels[i]+String(format:" %.1f분",duration)
            label(title,a,10,colors[i],true)
        }
        guard let g=game else{
            label("경찰청 위치를 보고 범행할 흰 점을 선택",bar(0,0.11),16)
            label("첫 범행 최대 \(won(Chase.firstCap))",panel(0.05,0.12),13,gold)
            label(sites[start].name,panel(0.22,0.13),21)
            label("범행액 "+won(Chase.reward(start,cases[level])),panel(0.37,0.1),16)
            label("☎ 공중전화 · 위치 비공개로 픽업 예약",panel(0.49,0.12),14)
            button("범행 시작",panel(0.64,0.17),.start,red)
            button("설정",panel(0.83,0.15),.back);return
        }
        if g.outcome==nil && !(g.chapter && g.liveRoads) {afterimages(g.echoes,minute:g.time)}
        if g.chapter {
            for n in g.networks.keys {ring(point(n),22,.systemOrange,2)}
        }
        if police,g.chapter,let fix=g.radar,g.outcome==nil {
            let e=fix.point
            let p=e.a==e.b ? point(e.a):streetPoint(e.a,e.b,e.progress)
            let radius:CGFloat=fix.coarse ? 38:15
            dot(p,.systemPurple.withAlphaComponent(0.18),radius)
            ring(p,radius,.systemPurple,2.5)
            if !fix.coarse {dot(p,.systemPurple,5)}
            let badge=CGRect(x:p.x-41*scale,y:p.y-38*scale,width:82*scale,height:19*scale)
            box(badge,.systemPurple)
            label((fix.coarse ? "일대 ":"추적 ")+String(Int(g.time-fix.minute))+"분 전",badge,11,.white,true)
        }
        for (i,u) in g.cops.enumerated() where !g.chapter || zoom>0 {
            var p=pos(u)
            let same=g.cops.indices.filter{pos(g.cops[$0])==p}
            p.x+=(CGFloat(same.firstIndex(of:i)!) - CGFloat(same.count-1)/2)*17*scale
            if police && i==g.selected{dot(p,paper,11)}
            dot(p,blue,9)
            label("\(i+1)",CGRect(x:p.x-8*scale,y:p.y-8*scale,width:16*scale,height:16*scale),12,.white,true)
        }
        if zoom>0 {
            ring(pos(g.thief),16,gold,3)
            UIGraphicsGetCurrentContext()?.restoreGState()
            hits.removeAll()
            let header=bar(0,0.12)
            box(header,ink)
            label("용의자 발견  ·  "+sites[g.thief.at].name+" 골목 추격",header,20,gold,true)
            return
        }
        if !police {
            if g.hidden>g.time {ring(pos(g.thief),13,.systemMint,3)}
            if g.boost>g.time {ring(pos(g.thief),18+CGFloat(sin(g.time*7))*2,.systemOrange,3)}
        }
        if g.contact>0 && (!police || g.seesRunner || (!g.liveRoads && !g.pursuing)) {ring(pos(g.thief),14+CGFloat(g.contact)*6,gold,3)}
        if !g.chapter || zoom>0, !police || g.outcome != nil {dot(pos(g.thief),paper,9);dot(pos(g.thief),red,7)}
        if g.outcome != nil {
            label(stageTitle+"  ·  "+(g.captured ? "검거":"탈출")+" · "+sites[g.thief.at].name,bar(0,0.06),16,gold,true)
            let result="심리전 \(g.rivals.wins)승 / \(g.rivals.round)회"+(g.rivals.tokenWinner.map{$0 ? " · 경찰 가방 획득":" · 도둑 가방 획득"} ?? "")
            label(Score(g).result+"     |     "+result,bar(0.06,0.06),15,paper,true)
            label("Q 복기   ·   골목 \(g.encounters)회   ·   CCTV \(g.cameraHits)회   ·   검문 \(g.postHits)회   ·   추천 \(g.coach.used)회",bar(0.86,0.06),13,gold,true)
            label(g.debrief,bar(0.92,0.075),14,.systemMint,true)
            label("도주 경로 · \(Int(g.time))분",panel(0,0.12),16)
            button(replayFailed ? "다시보기 · 저장 실패":"다시보기",panel(0.40,0.14),.review(0),.systemIndigo)
            button("내 기록",panel(0.54,0.13),.records)
            for (i,n) in g.path.suffix(3).enumerated(){label(sites[n].name,panel(0.13+Double(i)*0.073,0.07),13)}
            button("다시 한 판",panel(0.68,0.15),.retry,blue)
            button("역할 바꾸기",panel(0.84,0.15),.back);return
        }
        let state=g.stamp+(g.closed ? "  심야 · 택시":g.night ? "  야간":"  주간")
        var alert=g.news
        if let car=g.car, !police || g.carKnown {
            let p=pos(car)
            ring(p,11,gold,2)
            let q=point(car.route[0])
            if g.chapter {drawSteps(car,car.waypoints,gold,false)}
            else {line(p,q,gold.withAlphaComponent(0.55),2);arrow(p,q,gold)}
            if !g.chapter {box(CGRect(x:p.x-13*scale,y:p.y-19*scale,width:26*scale,height:12*scale),gold)
            label("차",CGRect(x:p.x-13*scale,y:p.y-19*scale,width:26*scale,height:12*scale),10,ink,true)}
            let sec=Int(ceil(7-(g.time-g.arrival).truncatingRemainder(dividingBy:11)))
            alert=(police ? "의심 차량 ":"브로커 ")+sites[car.at].name+(sec>0 ? " 정차 "+String(sec)+"분":" 이동 중")+" → "+sites[car.route[0]].name
        } else if !police && !g.callMade {alert="픽업 예약 필요 · ☎ 공중전화는 위치 비공개"} else if !police {alert="브로커 도착까지 "+String(Int(ceil(g.arrival-g.time)))+"분 · 위치 미정"}
        if !g.pursuing,let guide,!(police && g.signal?.nearest==guide.node && g.reportLabel=="통화 위치") {markGuide(g,guide.node)}
        if let camera=g.cameraFix {
            signalMarker(camera,g.time)
            if police {alert="차량 CCTV · "+camera.place(in:g.sites)}
        }
        if let fix=g.signal {
            signalMarker(fix,g.time)
            if police {alert=(fix.option<0 ? "브로커 → 도둑   ":"도둑 → 브로커   ")+fix.place(in:g.sites)+"   "+String(Int(g.time-fix.minute))+"분 전"}
        }
        if let n=g.rivals.token {
            prize(n)
            let pt=point(n)
            hits.append((CGRect(x:pt.x-15*scale,y:pt.y-30*scale,width:30*scale,height:18*scale),.node(n)))
        }
        if g.boarding>0 {alert="승차 중 · "+String(g.boardingTime)+"분간 대기"}
        if g.contact>0 {alert="용의자 확인 중  "+String(Int(g.contact*100))+"%"}
        if g.broke {alert="현금 소진 · 도주 중단"}
        if !police,let camera=g.cameraFix,g.time-camera.minute<2 {alert="CCTV · 번호판 포착"}
        if g.sleeping {alert=police ? "잠복 수사 · 현장 수색 가능":"수면 중 · "+String(Int(ceil(g.sleepLeft)))+"분 남음"}
        if !g.eventBanner.isEmpty {alert=g.eventBanner+"  ·  "+alert}
        if g.chapter {
            if let offer=agentGuide,TrainGuideContract.current(offer,in:g),
               TrainQSettings.enabled(TrainQSettings.guidance) {
                let p=point(offer.target)
                let steps=g.send(g.focus,offer.target,g.police).waypoints
                drawSteps(g.focus,steps,.systemMint,true)
                ring(p,26+CGFloat(sin(now*5))*4,.systemMint,4)
                let badge=CGRect(x:p.x-46*scale,y:max(map.minY+12*scale,p.y-35*scale)-11*scale,
                                 width:92*scale,height:22*scale)
                box(badge,navy);label("AI · "+sites[offer.target].name,badge,13,.systemMint,true)
            }
            let advice:(Int?,String)
            if let line=voiceQ.subtitle {
                advice=(nil,line)
                if let n=voiceQ.answer?.node, TrainQSettings.enabled(TrainQSettings.guidance) {
                    let p=point(n)
                    let steps=g.send(g.focus,n,g.police).waypoints
                    drawSteps(g.focus,steps,honey,true)
                    ring(p,24+CGFloat(sin(now*5))*4,honey,4)
                    let y=max(map.minY+12*scale,p.y-35*scale)
                    let badge=CGRect(x:p.x-44*scale,y:y-11*scale,width:88*scale,height:22*scale)
                    box(badge,navy);label("Q · "+sites[n].name,badge,13,honey,true)
                }
            } else if let tip=g.suggestion,facilityIndex==nil {
                let p=point(tip.node)
                ring(p,20+CGFloat(sin(g.time*6))*4,gold,4)
                ring(p,25,ink,1)
                let badge=CGRect(x:p.x-16*scale,y:p.y-40*scale,width:32*scale,height:20*scale)
                box(badge,ink);label("Q ↓",badge,13,gold,true)
                advice=(nil,"→ "+sites[tip.node].name+" · "+tip.reason+"  › 이동")
            } else {advice=g.streetAdvice()}
            if facilityIndex==nil {qTarget=advice.0}
            for (i,f) in Facility.all.enumerated() {
                let area=f.target(cityFrame)
                if g.readyFacilities.contains(f.node) {
                    let tag=CGPoint(x:area.minX,y:area.minY)
                    dot(tag,.systemTeal,10)
                    UIImage(systemName:Self.facilityIcons[i])?.withTintColor(.white,renderingMode:.alwaysOriginal).draw(in:CGRect(x:tag.x-7*scale,y:tag.y-7*scale,width:14*scale,height:14*scale))
                }
                hits.append((area,.facility(i)))
                if !JungGu.stations.contains(f.node) {
                    hits.append((CGRect(x:point(f.node).x-10*scale,y:point(f.node).y-10*scale,width:20*scale,height:20*scale),.facility(i)))
                }
                if i==facilityIndex || i==qTarget {
                    let border=UIBezierPath(roundedRect:area,cornerRadius:9)
                    border.lineWidth=2.5*scale
                    (facilityIndex==nil ? UIColor.systemOrange:UIColor.systemMint).setStroke();border.stroke()
                    if facilityIndex==nil {
                        let q=CGPoint(x:area.maxX-3*scale,y:area.minY+4*scale)
                        dot(q,ink,10);label("Q",CGRect(x:q.x-9*scale,y:q.y-9*scale,width:18*scale,height:18*scale),13,gold,true)
                    }
                }
            }
            renderAim(g)
            districtPlaces(g)
            stationEntrances(g)
            overlayStart=hits.count
            drawTraffic(g)
            if g.liveRoads {afterimages(g.visibleTrail,minute:g.time,lifetime:g.trailLifetime)}
            mapCast(g)
            chapterControls(g,r,bar(0,header/r.height),bar(1-footer/r.height,footer/r.height),alert,advice.1)
            mapActions(g)
            let tacticalStart=hits.count
            tacticalStrip(g)
            if g.liveRoads && !pickingRide && actionAnchor==nil && facilityIndex==nil && !showGates {
                if showDistrict {districtGuide()}
                else {
                    let tab=CGRect(x:map.maxX-137*scale,y:cityFrame.minY+3*scale,width:90*scale,height:33*scale)
                    if !hits.dropFirst(tacticalStart).contains(where:{$0.0.intersects(tab)}) {
                        button("중구 · 노선도",tab,.districtGuide,lagoon,13)
                    }
                }
            }
            return
        }
        var top=bar(0,0.062),sub=bar(0.063,0.055)
        let width=left*0.17
        top.size.width-=width;sub.size.width-=width
        let moment=g.momentQ
        let tag=moment.isEmpty ? "Q 조언":"Q "+moment
        let qTitle=g.coach.remaining>0 ? tag+" · 무료 \(g.coach.remaining)":tag
        button(qTitle,CGRect(x:top.maxX,y:r.minY,width:width,height:r.height*0.12),.qOpen,moment.isEmpty ? .systemIndigo:.systemTeal,14)
        label("\(stage)단계  ·  "+state+"    |    "+alert,top,15,gold,true)
        drawFeedback(g,top)
        let track=g.phoneZone.map{"휴대폰 추적 · "+sites[$0].name+" 일대"}
        let report=g.reportLabel+" · "+sites[g.last].name+" "+String(Int(g.time-g.reportTime))+"분 전"
        let routeHint=guide.map{(g.callMade ? "합류 추천 · ":"☎ 추천 · ")+sites[$0.node].name}
        let trail=g.echoNode.map{_ in String(format:"작은 원 → 큰 원 · 잔상 %.1f구간 남음",g.echoLeft)}
        let reportHint=g.lostSight ? "변장 · 잔상 소실":report
        let hint=police ? trail ?? track ?? reportHint : trail ?? routeHint ?? track ?? "휴대폰 없음"
        if police,let zone=g.phoneZone {ring(point(zone),16,.systemOrange,2)}
        let showPrices=g.market.window>0 && (g.time-2).truncatingRemainder(dividingBy:12)<3
        let current=showPrices ? g.marketSummary:g.rivalStatus
        let coachText=stage<=2 && !moment.isEmpty && !g.sleeping ? "Q · "+g.briefingQ:g.message
        label(hint+"    |    "+(current.isEmpty ? coachText:current),sub,13,police ? .systemPink:gold,true)
        let idTitle=police ? "몽타주":"노출도"
        let team="\(g.shifts)교대 · \(g.shiftIndex)조 체력 \(Int(g.teamEnergy(g.time)))% · 교대까지 \(g.untilChange)분"
        let details=police ? team : (g.plate ? "차량 · C는 CCTV":"체력 "+String(Int(g.energy))+"%")+" · "+preciseWon(g.balance)
        var info=bar(0.866,0.059)
        if g.focus.progress>0 && (police || !g.sleeping) {
            let w=info.width*(police ? 0.27:0.42)
            let turn=CGRect(x:info.maxX-w,y:info.minY-2*scale,width:w,height:r.height*0.115)
            info.size.width-=w
            if g.focus.canReverse {turnButtons(g,turn)}
            else {
                box(turn,.darkGray);label(g.focus.turnHint,turn,13,gold,true)
                let next=point(g.junction)
                ring(next,13,gold,2)
            }
        }
        label(idTitle+" "+String(g.identity)+"%   "+g.profile+"     |     "+details,info,12,.systemCyan,true)
        button("설정",panel(0,0.12,0,4),.back,.darkGray,12)
        button(g.funded ? "지원 중":"비상금 \(won(wallet.credits))",panel(0,0.12,1,4),.reserve,.systemTeal,11)
        let money=police ? "수사비 \(preciseWon(g.budget))" : preciseWon(g.balance)
        if g.expert && !g.sleeping {
            button("장비 · "+preciseWon(police ? g.budget:g.balance),panel(0,0.12,2,4),.kit,.systemTeal,12)
        } else {label(money,panel(0,0.12,2,4),13,gold,true)}
        button("×"+String(g.rate)+" ↻",panel(0,0.12,3,4),.rate,.systemIndigo,15)
        if police {
            for (i,u) in g.cops.enumerated(){
                button("\(i+1)   "+(u.route.isEmpty ? "대기  ":"→  ")+sites[u.goal].name,panel(0.12+Double(i)*0.094,0.094),.unit(i),i==g.selected ? blue:.darkGray)
            }
            button("다음 달 "+String(g.nextCount)+"명 · 순증 +"+won(Chase.allowance(g.nextCount)-g.salary)+"  ↻",panel(0.495,0.096),.hire,.systemIndigo,12)
            for (i,t) in ["수색 +"+preciseWon(g.grantValue(1)),"검문 \(g.posts.count)/3 −\(preciseWon(g.cost(Chase.postFee)))","목적지 승차 차단 −\(preciseWon(g.cost(3)))","전단 −\(preciseWon(g.cost(1)))","전광판 −\(preciseWon(g.cost(2)))"].enumerated(){
                let a=i==2 ? panel(0.72,0.13):panel(i<2 ? 0.59:0.85,0.13,i<2 ? i:i-3,2)
                button(t,a,i==1 ? .postMode:.action(i),i==1 ? .systemIndigo:.darkGray,12)
            }
        } else {
            if g.sleeping {
                label(Chase.beds[g.bed ?? 0].name+" · 체력 "+String(Int(g.energy))+"%",panel(0.16,0.15),16,gold)
                label("수면 중 · 1초에 1시간",panel(0.32,0.12),13)
                button(g.compulsory && g.energy<25 ? "25%까지 회복 필요":"일어나기",panel(0.55,0.18),.rest)
                return
            }
            let status=g.therapyUntil>g.time ? "회복 ×2":g.adUntil>g.time ? "전광판 수배":g.plate ? "차량 −15%":"이동"
            label(g.broke ? "이동 불가":status+" · "+sites[g.thief.goal].name+" · 체력 "+String(Int(g.energy))+"%",panel(0.13,0.10),14,gold)
            button("숙소 · 휴식",panel(0.24,0.19,0,2),.rest,.systemIndigo,13)
            button(g.plate ? "차량 버리기":g.vehicleTaken ? "차량 없음":g.prepared ? "준비 차량 탑승":"차량 절도 +12%",panel(0.24,0.19,1,2),.vehicle,.darkGray,13)
            let phoneTitle=g.atBooth ? (g.hasPhone ? "☎ 공중전화 · 지역 추적 중":"☎ 공중전화 · 비공개"):(g.hasPhone ? "휴대폰 · 추적 중 / 버리기":"휴대폰 없음 · ☎로 이동")
            if !g.broke {button(phoneTitle,panel(0.435,0.12),.phone,g.hasPhone ? .systemIndigo:.darkGray,13)}
            for (i,t) in ["변장 60분  −\(preciseWon(g.cost(2)))","가속 10분  −\(preciseWon(g.cost(3)))","직전 흔적 지우기  −\(preciseWon(g.cost(1)))"].enumerated(){
                if i==1 && !g.canBoost {label("가속 장비 처분 완료",panel(0.70,0.14),12,muted);continue}
                let remaining=[g.hidden,g.boost,0][i]-g.time
                button(remaining>0 ? "\(Int(ceil(remaining)))분 남음" : t,panel(0.56+Double(i)*0.145,0.14),.action(i))
            }
        }
    }
    func hit(_ p:CGPoint)->Hit?{
        if let start=overlayStart,let h=hits.dropFirst(start).reversed().first(where:{$0.0.contains(p)}) {return h.1}
        if chapterMap,overlayStart != nil,game?.liveRoads==true,!showDistrict {
            if let n=districtLabelFrames.first(where:{$0.value.contains(p)})?.key {return (7..<20).contains(n) ? .facility(n-7):.node(n)}
            for n in JungGu.stations {
                let (origin,u,pole)=stationLayout(n)
                if abs(p.x-origin.x-pole*u)<11*u && (14*u...52*u).contains(origin.y-p.y) {return .node(n)}
            }
        }
        if let last=hits.last,last.0.contains(p),case .node=last.1,last.0.width>70*scale{return last.1}
        let choices=hits.filter{$0.0.contains(p)}
        return choices.min{hypot($0.0.midX-p.x,$0.0.midY-p.y)<hypot($1.0.midX-p.x,$1.0.midY-p.y)}?.1
    }
    private func begin(){
        lastSceneCue=nil
        agentGuide=nil;pendingAgentGuide=nil
        noticeLeft=0
        qOpen=false
        game=Chase(police:police,level:level,count:count,start:start,startMinute:times[startSlot],shifts:shifts)
        game?.setStage(stage)
        game?.useHistory(Score.list())
        game?.startOperation(tactic)
        if armed,let g=game {
            armed=false
            if !wallet.apply(to:g) {g.message="비상금 사용 실패 · 일반 작전으로 시작"}
        }
        placing=false;postStart=nil; picking=false;preview=nil;now=0;zoom=0
    }
    private func turnButtons(_ g:Chase,_ rect:CGRect){
        if police {button("↶ 즉시 유턴",rect,.reverse,.systemIndigo,13);return}
        let (plain,masked)=rect.divided(atDistance:rect.width*0.34,from:.minXEdge)
        button("↶ 유턴",plain,.reverse,.systemIndigo,13)
        if g.cooling {box(masked,.darkGray);label("변장 대기 \(g.maskWait)분",masked,13,gold)}
        else {button("변장 유턴 · "+(g.turnFee==0 ? "무료":preciseWon(g.turnFee)),masked,.disguisedTurn,.systemTeal,13)}
    }
    func activate(_ h:Hit){
        switch h {
        case .districtGuide:showDistrict.toggle();guidePin=nil;setNeedsDisplay();return
        case .guidePin(let i):guidePin=i;setNeedsDisplay();return
        default:showDistrict=false;guidePin=nil
        }
        if h != .rideMenu {pickingRide=false}
        showGates=false
        switch h {
        case .home,.playChapter,.leave,.chapterHelp,.node,.unit,.actor,.facilityGo,.review:
            if game?.chapter==true {voiceQ.cancel()}
        default:break
        }
        if h != .actions {actionAnchor=nil}
        bagPage=nil
        switch h {
        case .districtGuide,.guidePin:return
        case .bag(let page):
            guard let g=game,g.alley==nil else{return}
            facilityIndex=nil;actionAnchor=pos(g.focus);bagPage=page
        case .skill(let i):
            guard let g=game,Facility.all.indices.contains(i),g.readyFacilities.contains(i+7) else{return}
            let f=Facility.all[i]
            facilityIndex=nil
            if let reason=f.unavailable(g){itemFeedback(reason,0,false);return}
            let fee=g.cost(f.offer(g).fee)
            g.visit(f)
            itemFeedback(g.message,fee,true)
        case .qRoute(let n):
            guard let g=game,g.suggestion?.node==n else{return}
            g.clearSuggestion()
            if let i=Facility.all.firstIndex(where:{$0.node==n}) {facilityIndex=i;activate(.facilityGo)}
            else {g.order(n)}
        case .actions:
            guard let g=game,g.chapter,g.alley==nil else{return}
            facilityIndex=nil;actionAnchor=pos(g.focus)
        case .dismissFacility:
            facilityIndex=nil;facilityStatus=""
        case .facility(let i):
            guard let g=game,g.chapter,g.outcome==nil,g.alley==nil,Facility.all.indices.contains(i) else{return}
            facilityIndex=i;facilityStatus=""
        case .facilityGo,.facilityUse:
            guard let i=facilityIndex,let g=game,g.outcome==nil else{return}
            let f=Facility.all[i]
            if h == .facilityGo {
                if g.focus.at==f.node && g.focus.route.isEmpty {activate(.dismissFacility);return}
                g.order(f.node)
                routeAccepted(g,f.node)
                if g.focus.goal==f.node {visits[police ? g.selected:0]=i;activate(.dismissFacility)}
                else {facilityStatus="지금은 이동할 수 없습니다"}
            } else if let reason=f.unavailable(g) {
                facilityStatus=reason
            } else {
                let fee=g.cost(f.offer(g).fee)
                g.visit(f)
                itemFeedback(g.message,fee,true)
                facilityStatus=itemNotice
            }
        case .home:
            facilityIndex=nil
            agentGuide=nil;pendingAgentGuide=nil
            game=nil;home=true;armed=false;chapterRecords=false;sceneIndex=nil;chapterHelp=false;leaving=false
            placing=false;postStart=nil;preview=nil;picking=false;history=false;zoom=0
        case .free:home=false
        case .story(let cop):police=cop;home=false;sceneIndex=0;armed=false;history=false
        case .rename:renamePlayer()
        case .bookPage(let i):
            book=Casebook.files.indices.contains(i) ? Casebook(index:i,police:book?.police ?? true):nil
        case .bookRole:book?.police.toggle();book?.pick=nil
        case .bookFlip:book?.variant ^= 1;book?.pick=nil
        case .bookPick(let i):if book?.pick==nil {book?.pick=i}
        case .chapterRecords:chapterRecords.toggle()
        case .nextScene:if let i=sceneIndex {sceneIndex=i+1}
        case .playChapter:
            voiceQ.newMatch()
            agentGuide=nil;pendingAgentGuide=nil
            lastSceneCue=nil
            captureBegan=nil
            storyTime=0
            noticeLeft=0
            visits.removeAll();facilityIndex=nil;facilityStatus="";qTarget=nil
            sceneIndex=nil;now=0;zoom=0;chapterHelp=false;leaving=false;videoShown=false
            let chapter=JungGu.game(police:police)
            chapter.liveRoads=true
            chapter.setStage(stage)
            if armed {
                armed=false
                if !wallet.apply(to:chapter) {chapter.message="비상금 사용 실패 · 일반 작전으로 시작"}
            }
            game=chapter
        case .casePlan(let n):
            guard let g=game,chapterHelp,g.caseOpen else{return}
            g.chooseCase(n)
            chapterHelp=false;now=0
        case .chapterChoice(let node):
            guard let g=game,g.chapter,chapterHelp,g.sites.indices.contains(node) else{return}
            g.order(node)
            g.record("Q · "+g.message)
            chapterHelp=false;now=0
        case .rideMenu:
            facilityIndex=nil;pickingRide.toggle()
        case .chooseRide(let mode):
            guard let g=game,g.chapter,g.rideChoices.contains(mode) else{return}
            if !police && g.balance<mode.fare && g.rivals.freeLegs==0 {
                feedback("도주비 부족 · "+preciseWon(mode.fare)+" 필요",0,false);return
            }
            g.chooseRide(mode)
        case .practiceHub:presentPracticeHub()
        case .chatMode:
            guard let g=game,g.chapter,g.alley==nil,g.outcome==nil else{return}
            facilityIndex=nil
            voiceQ.configure(g,presenter:window?.rootViewController)
        case .askVoice:
            guard let g=game,g.chapter,g.alley==nil,g.outcome==nil else{return}
            facilityIndex=nil
            voiceQ.tap(g,presenter:window?.rootViewController)
        case .chapterHelp:chapterHelp.toggle()
        case .leave:leaving.toggle()
        case .sprint:
            guard let g=game,g.alley?.canSprint==true else{return}
            g.sprint();playCue(.item)
        case .qOpen:
            qOpen.toggle();qConfirm=false;qError=false;now=0
            if qOpen {wallet.refresh()}
        case .qAsk:
            guard qOpen,let g=game else{return}
            if g.coach.remaining==0 {qConfirm=true;return}
            qError = !wallet.requestHint(g)
        case .qSpend:
            guard qOpen,qConfirm,let g=game,g.coach.remaining==0 else{return}
            qError = !wallet.requestHint(g);qConfirm=false
        case .qApply,.qOther:
            if qOpen,game?.applyQ(second:h == .qOther)==true {qOpen=false;now=0}
        case .insight:game?.scout()
        case .reserve:
            shopping.toggle();now=0
            if shopping {
                wallet.refresh()
                if wallet.product==nil {Task {await wallet.load()}}
            }
        case .tactic:if !armed {tactic=tactic == .mobility ? .alley:.mobility}
        case .buy:
            guard shopping,!wallet.busy else{return}
            Task {if wallet.product==nil {await wallet.load()} else {await wallet.buy()}}
        case .redeem:
            guard shopping,wallet.credits>=ReserveLedger.draw else{return}
            if let g=game {guard wallet.apply(to:g) else{return}}
            else {armed.toggle()}
            shopping=false;now=0
        case .postMode:
            placing.toggle();postStart=nil
            if placing {game?.message="두 지점을 누르면 즉시 설치"}
        case .phone:
            if let g=game {
                if g.confirmDiscard {g.confirmDiscard=false}
                else {g.phoneOpen.toggle()}
            }
        case .discard:
            if let g=game,g.phoneOpen {
                if g.confirmDiscard {g.discardPhone()} else {g.confirmDiscard=true}
            }
        case .ask(let i):game?.askAlly(i)
        case .challenge:
            level=7;start=3;count=4;startSlot=1;shifts=2
            begin()
        case .difficulty:choosingStage.toggle()
        case .rank(let n):
            archive=n==0
            if n>0 {stage=n}
            choosingStage=false;page=0
        case .kit:game?.kitOpen.toggle()
        case .equip(let id):
            guard let g=game,Chase.kit.indices.contains(id) else{return}
            let used=g.spent.contains(id)
            g.equip(id,side:police)
            g.kitOpen=false
            let item=Chase.kit[id]
            if !used && g.spent.contains(id) {
                itemFeedback(item.0+" · "+item.2,g.cost(item.1),true)
            } else {itemFeedback(used ? "이미 사용한 장비입니다":g.sleeping ? "수면 중입니다":g.message,0,false)}
        case .requestOfficer:
            guard let g=game,g.canRequestOfficer else{return}
            g.requestOfficer()
            itemFeedback("지원 요청 · 3분 후 중부경찰서 합류",0,true)
        case .passage:
            guard let g=game,g.passageExit != nil else{return}
            g.takePassage()
            activate(.dismissFacility)
            itemFeedback(g.message,0,true)
        case .distract:
            guard let g=game,!g.trickUsed else{return}
            g.distract()
            if g.trickUsed {
                playCue(.item)
                if g.alley==nil {feedback(g.message,0,true)}
            }
        case .disguisedTurn:
            guard let g=game else{return}
            let before=g.balance
            let success=g.disguisedTurn()
            itemFeedback(g.message,before-g.balance,success)
        case .reverse:game?.reverse()
        case .review(let action):replayAction(action)
        case .scrub:break
        case .shift:shifts=shifts==2 ? 3:2
        case .clockStart:startSlot=(startSlot+1)%times.count
        case .hours(let h):game?.sleepLength=h
        case .bed(let i):if let g=game {g.rest(i,hours:g.sleepLength)}
        case .vehicle:game?.vehicle()
        case .rest:
            guard let g=game,!g.broke else{return}
            if g.sleeping {g.wake()}
            else if g.thief.progress>0 {g.message="다음 지점 도착 후 휴식 가능";g.thief.route=Array(g.thief.route.prefix(1))}
            else if !g.compulsory {g.restMenu.toggle()}
        case .sweepBrake:game?.toggleBrake()
        case .gateMenu:showGates=true
        case .gate(let n,let to):
            if let g=game,g.focus.at==n {g.setGate(g.selected,to)}
        case .bookTaxi(let n,let to):
            if let g=game,g.targetStop==n {g.reserveTaxi(to)}
        case .cancelTaxi:game?.dropTaxi()
        case .feint(let n,let to):
            if let g=game,g.targetStop==n {g.dropTaxi(to)}
        case .checkTaxi:game?.verifyTaxi()
        case .pursuitAction:game?.pursuitAction()
        case .rate:if game?.tacticalClock != true {game?.cycleRate()}
        case .tile(let n):game?.alley?.order(n)
        case .records:history=true;archive=false;page=0;game=nil
        case .choice(let i):game?.choose(i)
        case .page(let d):page=max(0,page+d)
        case .police: police=true;page=0
        case .thief: police=false;page=0
        case .level(let d): level=(level+d+cases.count)%cases.count
        case .count(let n):count=n
        case .start:
            if !police && !picking {picking=true;preview=start}
            else {if police {start=city.indices.filter{$0 != 0 && !exits.contains($0)}.randomElement()!};begin()}
        case .back:history=false;game=nil;picking=false;preview=nil
        case .node(let n):
            if !placing,let g=game,g.chapter,g.focus.at==n,g.focus.progress==0 && g.focus.route.isEmpty {activate(.actions);return}
            if facilityIndex != nil {activate(.dismissFacility)}
            if placing,let g=game {
                if n == -2 {postStart=nil;return}
                guard g.sites.indices.contains(n) else{return}
                if n==postStart {postStart=nil;return}
                guard let start=postStart else{postStart=n;return}
                let road=Corridor(start,n)
                guard g.roadLinks.contains(road) else {g.message="직접 연결된 도로를 선택하세요";return}
                if g.placePost(road) {playCue(.item);placing=false;postStart=nil} else {postStart=nil}
                return
            }
            if picking {if n != 0 && !exits.contains(n){start=n;preview=n}}
            else if let g=game,g.outcome==nil {g.order(n);routeAccepted(g,n)}
        case .actor(let i):
            game?.selected=i;activate(.actions)
        case .unit(let i):game?.selected=i
        case .action(let i):
            guard let g=game else{return}
            let funds=police ? g.budget:g.balance
            g.use(i)
            let paid=funds-(police ? g.budget:g.balance)
            itemFeedback(g.message,paid,paid>0 || (police && i==0 && g.focus.progress==0))
        case .hire: if let g=game {g.nextCount=g.nextCount==4 ? 2:g.nextCount+1}
        case .retry:if game?.chapter==true {activate(.playChapter)} else {begin()}
        }
    }
    // Only the live map owns this gesture. A draft never mutates a unit or pays a fare.
    private var routeFinger:ObjectIdentifier?
    private var startPoint=CGPoint.zero
    private var dragged=false
    private var draftOfficer=0
    private(set) var draftNode:Int?
    private let tickFeedback=UISelectionFeedbackGenerator()
    private let commitFeedback=UIImpactFeedbackGenerator(style:.light)
    private var confirmation:(node:Int,start:Double)?
    private var canAim:Bool {
        guard let g=game else{return false}
        return g.chapter && g.liveRoads && g.outcome==nil && g.alley==nil && zoom<=0 &&
            !home && !showDistrict && !chapterHelp && !leaving && !placing && !pickingRide &&
            !showGates && !qOpen && !shopping && actionAnchor==nil && facilityIndex==nil &&
            replay.isEmpty && g.card==nil && !g.phoneOpen && !g.kitOpen && !g.restMenu
    }
    private func destination(_ h:Hit?)->Int? {
        switch h {
        case .node(let n) where sites.indices.contains(n):return n
        case .facility(let i) where Facility.all.indices.contains(i):return Facility.all[i].node
        default:return nil
        }
    }
    func startRoute(_ p:CGPoint,_ h:Hit)->Bool {
        guard canAim,let g=game else{return false}
        switch h {
        case .actor(let i),.unit(let i):draftOfficer=i
        case .actions where map.contains(p):draftOfficer=g.selected
        case .node,.facility:
            guard map.contains(p) else{return false}
            draftOfficer=g.selected
        default:return false
        }
        startPoint=p;dragged=false;draftNode=destination(h)
        tickFeedback.prepare();commitFeedback.prepare()
        return true
    }
    func aimRoute(_ p:CGPoint){
        guard canAim else{draftNode=nil;return}
        if hypot(p.x-startPoint.x,p.y-startPoint.y)>8 {dragged=true}
        guard dragged else{return}
        let next=map.contains(p) ? destination(hit(p)):nil
        if next != draftNode, next != nil {tickFeedback.selectionChanged();tickFeedback.prepare()}
        draftNode=next
    }
    @discardableResult func finishRoute(_ p:CGPoint)->Bool {
        defer {draftNode=nil;dragged=false;routeFinger=nil}
        guard canAim,let g=game else{return true}
        aimRoute(p)
        guard dragged else{return false}
        guard let n=draftNode else{return true}
        if police {
            guard g.cops.indices.contains(draftOfficer) else{return true}
            g.selected=draftOfficer
        }
        if (7..<20).contains(n) {activate(.facility(n-7));activate(.facilityGo)}
        else {activate(.node(n))}
        return true
    }
    private func routeAccepted(_ g:Chase,_ n:Int){
        guard g.liveRoads,g.focus.goal==n,!g.focus.route.isEmpty else{return}
        confirmation=(n,CACurrentMediaTime())
        commitFeedback.impactOccurred(intensity:0.75)
    }
    private var draftCaption:String?
    private func renderAim(_ g:Chase){
        draftCaption=nil
        guard canAim else{return}
        let clock=CACurrentMediaTime()
        if let c=confirmation {
            let t=(clock-c.start)/0.46
            if t>=1 {confirmation=nil}
            else {ring(point(c.node),CGFloat(9+21*t),UIColor.systemMint.withAlphaComponent(1-t),3)}
        }
        guard let n=draftNode, g.cops.indices.contains(draftOfficer) || !police else{return}
        let actor=police ? g.cops[draftOfficer]:g.focus
        let u=g.send(actor,n,police)
        let steps=u.waypoints
        let fee=g.routeFare(u,ride:u.choice(police))
        let color=(!police && fee>g.availableCash) ? UIColor.systemOrange:UIColor.systemMint
        let target=point(n)
        let path=UIBezierPath()
        path.move(to:pos(actor))
        var a=actor.at
        for (j,b) in steps.enumerated(){
            let points:[CGPoint]
            if j==0,let end=actor.route.first,actor.progress>0 {
                points=b==actor.at ? remainder(end,actor.at,1-actor.progress):remainder(actor.at,end,actor.progress)
            } else {points=JungGu.street(a,b)}
            for v in points.dropFirst(){path.addLine(to:screen(v))}
            a=b
        }
        path.lineJoinStyle = .round;path.lineCapStyle = .round
        path.lineWidth=7*scale;navy.setStroke();path.stroke()
        path.lineWidth=4*scale;color.setStroke();path.stroke()
        path.lineWidth=2.3*scale;path.setLineDash([2*scale,9*scale],count:2,phase:-CGFloat(clock.truncatingRemainder(dividingBy:1))*44*scale)
        UIColor.white.setStroke();path.stroke()
        ring(target,15+2*CGFloat(sin(clock*9)),navy,4)
        ring(target,15+2*CGFloat(sin(clock*9)),color,2.5)
        let fare=police ? "무료":fee==0 ? "추가 비용 없음":preciseWon(fee)+(fee>g.availableCash ? " · 잔액 부족":"")
        draftCaption=mapTitle(n)+"   ·   "+String(steps.count)+"구간   ·   "+fare
    }
    override func touchesBegan(_ set:Set<UITouch>,with event:UIEvent?){
        for t in set where t.type == .direct {
            let h=hit(t.location(in:self)) ?? .node(-1)
            if routeFinger==nil,startRoute(t.location(in:self),h) {routeFinger=ObjectIdentifier(t)}
            touches[ObjectIdentifier(t)]=h
            if h == .scrub {seek(t.location(in:self))}
            if case .unit(let i)=h {game?.selected=i}
        }
        setNeedsDisplay()
    }
    override func touchesMoved(_ set:Set<UITouch>,with event:UIEvent?){
        for t in set where routeFinger==ObjectIdentifier(t) {aimRoute(t.location(in:self));setNeedsDisplay()}
        for t in set where touches[ObjectIdentifier(t)] == .scrub {seek(t.location(in:self))}
    }
    override func touchesEnded(_ set:Set<UITouch>,with event:UIEvent?){
        for t in set {
            guard let h=touches.removeValue(forKey:ObjectIdentifier(t)) else{continue}
            if routeFinger==ObjectIdentifier(t),finishRoute(t.location(in:self)){continue}
            guard let end=hit(t.location(in:self)) else{continue}
            if case .unit(let i)=h,case .node=end {game?.selected=i;activate(end)}
            else if case .actor(let i)=h,case .node=end {game?.selected=i;activate(end)}
            else if h==end {activate(h)}
        }
        setNeedsDisplay()
    }
    override func touchesCancelled(_ set:Set<UITouch>,with event:UIEvent?){
        for t in set {if routeFinger==ObjectIdentifier(t){draftNode=nil;routeFinger=nil};touches.removeValue(forKey:ObjectIdentifier(t))}
        setNeedsDisplay()
    }
}

private extension Board {
    // Story scenes are modal. Time only advances on the playable board.
    func renamePlayer() {
        let alert=UIAlertController(title:"신임 순경 이름",message:"이야기에 표시할 이름을 입력하세요. 최대 8자",preferredStyle:.alert)
        alert.addTextField { field in
            field.text=self.playerName
            field.clearButtonMode = .always
            field.autocorrectionType = .no
        }
        alert.addAction(UIAlertAction(title:"취소",style:.cancel))
        alert.addAction(UIAlertAction(title:"저장",style:.default){ [weak self, weak alert] _ in
            let name=(alert?.textFields?.first?.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines)
            UserDefaults.standard.set(name.isEmpty ? "한태수":String(name.prefix(8)),forKey:"junggu.name")
            self?.setNeedsDisplay()
        })
        window?.rootViewController?.present(alert,animated:true)
    }
    func chapterHome(_ r:CGRect){
        UIColor(red:0.035,green:0.071,blue:0.135,alpha:1).setFill();UIRectFill(bounds)
        let w=r.width,h=r.height
        func cell(_ x:CGFloat,_ y:CGFloat,_ dx:CGFloat,_ dy:CGFloat)->CGRect{
            CGRect(x:r.minX+w*x,y:r.minY+h*y,width:w*dx,height:h*dy)
        }
        let list=Score.list(key:JungGu.recordKey)
        let wins=list.filter(\.wonRound)
        if let b=book {
            button("‹  첫 화면",cell(0.04,0.035,0.17,0.13),.bookPage(-1),.darkGray)
            label("Q의 사건 수첩   /   추리 연습   "+String(b.index+1)+"  /  10",cell(0.22,0.035,0.55,0.13),16,.systemMint,true)
            button(b.police ? "도둑으로 전환":"경찰로 전환",cell(0.78,0.035,0.18,0.13),.bookRole,.systemIndigo)
            label(b.file.name,cell(0.04,0.18,0.92,0.105),22,gold,true)
            label(b.file.leads[b.variant],cell(0.045,0.29,0.91,0.11),16,paper,true)
            let solved=b.pick==b.answer
            label(b.result,cell(0.04,0.405,0.92,0.095),15,b.pick==nil ? paper:solved ? .systemMint:.systemPink,true)
            for i in 0...1 {
                let color:UIColor=b.pick==nil ? (b.police ? .systemBlue:.systemRed):i==b.answer ? .systemTeal:.darkGray
                button(b.options[i],cell(0.04+CGFloat(i)*0.47,0.52,0.45,0.155),.bookPick(i),color,15)
            }
            label(b.pick==nil ? (b.police ? "경찰   /   검거 작전을 선택하세요":"도둑   /   노출된 계획을 바꿔 탈출하세요"):b.file.reasons[b.variant],cell(0.04,0.69,0.92,0.10),15,gold,true)
            button("‹  이전 지역",cell(0.04,0.82,0.27,0.14),.bookPage((b.index+9)%10),.darkGray)
            button("다른 단서",cell(0.34,0.82,0.32,0.14),.bookFlip,.systemIndigo)
            button("다음 지역  ›",cell(0.69,0.82,0.27,0.14),.bookPage((b.index+1)%10),.darkGray)
            return
        }
        if chapterRecords {
            label("중구 사건 수첩   /   최근 6판",cell(0,0,1,0.13),20,gold,true)
            if list.isEmpty {label("첫 추격을 마치면 기록이 남습니다.",cell(0,0.35,1,0.2),16)}
            for (i,s) in list.prefix(6).enumerated() {
                let y=0.14+CGFloat(i)*0.11
                label(s.police ? "경찰":"도둑",cell(0.09,y,0.18,0.1),15,s.police ? .systemCyan:.systemPink,true)
                label((s.stage.map{String($0)+"단계  "} ?? "")+(s.funded==true ? "지원  ":"")+s.result,cell(0.28,y,0.62,0.1),15,s.wonRound ? gold:paper)
            }
            button("‹  첫 화면",cell(0.3,0.83,0.4,0.15),.chapterRecords,.systemIndigo)
            return
        }
        button("AI 연결",cell(0.26,0.04,0.125,0.12),.practiceHub,.systemIndigo,13)
        label("EP. 01     /     대구",cell(0.035,0.06,0.215,0.08),15,.systemMint,true)
        label("가가 가가?",cell(0.03,0.16,0.38,0.22),44,paper,true)
        button("Q의 사건 수첩  ·  10개 지역 연습",cell(0.055,0.37,0.33,0.14),.bookPage(0),.systemTeal,14)
        button("순경  "+playerName+"   ·   이름 변경",cell(0.055,0.53,0.33,0.14),.rename,.darkGray)
        let bestCop=wins.filter{$0.police && $0.funded != true}.map(\.minutes).min().map(elapsedText) ?? "—"
        let bestRun=wins.filter{!$0.police && $0.funded != true}.map(\.netKRW).max().map(KRW.format) ?? "—"
        label("최단 검거   "+bestCop,cell(0.035,0.695,0.37,0.08),13,.systemCyan,true)
        label("최대 탈출액   "+bestRun,cell(0.035,0.775,0.37,0.08),13,gold,true)
        let card=cell(0.435,0.055,0.545,0.72)
        box(card,UIColor(red:0.085,green:0.145,blue:0.215,alpha:1))
        let progress=wins.isEmpty ? "0 / 9":"1 / 9"
        for i in 0..<9 {
            let tile=cell(0.47+CGFloat(i)*0.053,0.17,0.046,0.009)
            box(tile,i==0 && !wins.isEmpty ? .systemMint:.darkGray)
        }
        label("CH. 01    중구     •     대구 지도  "+progress,cell(0.45,0.085,0.515,0.08),14,.systemMint,true)
        label("니 아직도 술래가",cell(0.45,0.18,0.515,0.12),24,paper,true)
        label("05:24   교동에서 은장식이 사라졌다.",cell(0.45,0.30,0.515,0.08),14,muted)
        for i in 0..<2 {
            let cop=i==0
            let cleared=wins.contains{$0.police==cop}
            let title=cop ? "경찰로 출동":"도둑으로 도주"
            button(title+(cleared ? "  ✓":""),cell(0.465,0.415+CGFloat(i)*0.166,0.485,0.155),.story(cop),cop ? .systemBlue:.systemRed,17)
        }
        button("중구 기록",cell(0.435,0.815,0.26,0.14),.chapterRecords,.darkGray)
        button("자유 플레이 · 대구 전역",cell(0.70,0.815,0.28,0.14),.free,.systemIndigo,13)
        if FileManager.default.fileExists(atPath:ReplayFrame.url.path){
            button("최근 다시보기",cell(0.055,0.86,0.33,0.10),.review(0),.darkGray,12)
        }
    }
    func chapterIntro(_ index:Int,_ r:CGRect){
        let name=playerName
        let pages=police ? [
            ("첫 출근 전날    /    Q의 3분 추리","사진에 아이가 몇 명일까요?","골목에 두 아이. 문방구 유리문에 카메라를 든 손 하나.","Q   “한 명 더 있어요. 찍는 애는 맨날 빠지거든요.”","내일부터 첫 출근인데, 가끔 도움을 청해도 될까요?"),
            ("05:20    /    옥분이네","“순경 됐다고 외상은 안 잊었다.”","옥분 이모가 달걀을 두 개 얹어 주셨다.","“한 알은 니 친구 몫이다. 차 온다, 얼른 먹어.”","카운터에 토끼 스티커가 붙은 카메라가 놓여 있다."),
            ("05:24    /    대구중부경찰서  ·  중구",name+" 순경, 첫 출동입니다.","국채보상로 573에서 출동합니다. 교동과 동성로로 나눠 보내세요.","형사 번호와 목적지를 누르세요. 분홍 잔상은 작은 원에서 큰 원으로 이어집니다.","배차는 미확인입니다. 현장에서 2초간 탑승을 확인하세요. 한 명은 길목에서 방향을 막으세요.")
        ] : [
            ("05:20    /    옥분이네 뒷문","“친구 첫 출근이라며?”","동구는 옥분 이모에게 밥 두 그릇 값을 미리 냈다.","길 건너 전봇대에 직접 매단 현수막이 펄럭인다.","축  ·  "+name+" 경찰시험 합격    —    평생 니 친구"),
            ("05:24    /    교동","은장식을 손에 넣었다.","교동을 떠나 서로 다른 두 지점을 지나면 탈출 준비가 끝납니다.","06:36부터 노란 원에서 차에 타세요. 카페에서 6분 앞당길 수 있습니다.","도착 6초 전 택시 예약 → 그대로 탑승하거나 🛵 방향을 눌러 취소 후 우회하세요.")
        ]
        let page=pages[index]
        let last=index==pages.count-1
        func row(_ y:CGFloat,_ height:CGFloat)->CGRect{
            CGRect(x:r.minX+r.width*0.06,y:r.minY+r.height*y,width:r.width*0.88,height:r.height*height)
        }
        let header=row(0.015,0.14)
        let width=header.width*0.26
        button(stageTitle+" ▾",CGRect(x:header.minX,y:header.minY,width:width,height:header.height),.difficulty,.systemIndigo,13)
        label(page.0,header.insetBy(dx:width,dy:0),15,.systemMint,true)
        button(armed ? "지원 예약 ✓":"비상금 지원",CGRect(x:header.maxX-width,y:header.minY,width:width,height:header.height),.reserve,.systemTeal,13)
        label(page.1,row(0.17,0.15),25,paper,true)
        box(row(0.36,0.35),UIColor(white:0.15,alpha:1))
        label(page.2,row(0.38,0.10),15)
        label(page.3,row(0.485,0.105),15,gold,true)
        label(page.4,row(0.59,0.10),14,paper)
        label(last ? "터치 중에도 실시간 진행  ·  1배속 약 5~7분  ·  추격은 항상 1배속":"대구 중구    /    "+String(index+1)+" of "+String(pages.count),row(0.71,0.09),12,muted)
        let b=row(0.815,0.16),w=b.width/3
        button("‹  역할 선택",CGRect(x:b.minX,y:b.minY,width:w,height:b.height),.home)
        if !last {button("바로 시작",CGRect(x:b.minX+w,y:b.minY,width:w,height:b.height),.playChapter)}
        button(last ? "추격 시작":"다음  ›",CGRect(x:b.maxX-w,y:b.minY,width:w,height:b.height),last ? .playChapter:.nextScene,police ? blue:red,16)
    }
    func chapterControls(_ g:Chase,_ r:CGRect,_ top:CGRect,_ bottom:CGRect,_ alert:String,_ tip:String) {
        let headline:String
        if !police && !g.readyToLeave && !g.broke && g.contact==0 {headline=g.prepHint}
        else if g.backDoor && !police && !g.broke {headline=g.doorHint}
        else if !police && g.car==nil && !g.broke && g.contact==0 {
            headline="픽업  "+sites[g.station(0)].name+"  ·  "+String(Int(ceil(g.arrival-g.time)))+"분 뒤 도착"
        } else if police && g.contact==0 && !g.carKnown {
            headline=g.seesRunner ? "노출 100% · 실시간 추적":g.lostSight ? "변장 · 흔적 소실":g.reportLabel+" · "+sites[g.last].name+"   "+String(Int(g.time-g.reportTime))+"분 전"
        } else {headline=alert}
        let s=scale
        func strip(_ x:CGFloat,_ w:CGFloat,_ lower:Bool=false)->CGRect {
            CGRect(x:r.minX+x*s,y:lower ? map.maxY:r.minY,width:w*s,height:lower ? r.maxY-map.maxY:map.minY-r.minY)
        }
        let width=r.width/s
        box(top,navy);box(bottom,navy)
        let slate=UIColor(red:0.115,green:0.19,blue:0.295,alpha:1)
        func key(_ r:CGRect,_ h:Hit,_ fill:UIColor)->CGRect {
            let pressed=touches.values.contains(h)
            let plate=r.insetBy(dx:2*s,dy:2.5*s)
            box(plate,fill.withAlphaComponent(0.46))
            let cap=CGRect(x:plate.minX,y:plate.minY+(pressed ? 2*s:0),width:plate.width,height:plate.height-2*s)
            box(cap,fill)
            hits.append((r,h))
            return cap
        }
        let leave=strip(0,44)
        symbol("chevron.backward",CGPoint(x:leave.midX,y:leave.midY),16*s,ivory)
        hits.append((leave,.leave))
        label(g.stamp,strip(44,96),14,ivory,true)
        rideControl(g,strip(141,108))
        let message=strip(252,width-560)
        let trip=g.remainingFare(g.focus.choice(police))
        let status=g.focus.route.isEmpty ? headline:"→ "+mapTitle(g.focus.goal)+(trip>0 ? " · "+preciseWon(trip):"")
        let event=g.sweepSeconds<=5 ? "일제 수색 "+String(g.sweepSeconds)+"초 · 정지 시 회피":
            !g.recentTickets.isEmpty ? "교통 기록  "+g.recentTickets:status
        if !g.pursuing {
            let statusArea=message.insetBy(dx:6*s,dy:3*s)
            let rows=statusArea.divided(atDistance:statusArea.height*0.43,from:.minYEdge)
            let badge=g.sweepSeconds<=5 ? "수색 임박":g.focus.progress>0 ? "이동 중":"실시간"
            let dotColor:UIColor=g.sweepSeconds<=5 ? .systemOrange:.systemMint
            label("●  "+badge,rows.slice,10,dotColor,true)
            label(event,rows.remainder,12,ivory,true)
        }
        let ledger=strip(width-306,130).divided(atDistance:top.height/2,from:.minYEdge)
        label("수입  +"+preciseWon(g.receipts),ledger.slice,11,.systemMint,true)
        label("지출  "+(g.expenses>0 ? "−":"")+preciseWon(g.expenses),ledger.remainder,11,.systemOrange,true)
        let remaining=strip(width-176,116).divided(atDistance:top.height*0.4,from:.minYEdge)
        label(police ? "남은 수사비":g.availableCash<g.balance ? "가용액 · 70만 보류":"남은 도주비",remaining.slice,10,ivory,true)
        label(preciseWon(police ? g.budget:g.availableCash),remaining.remainder,16,g.funds<1000 ? .systemOrange:honey,true)
        if g.canBrake {button(g.braking ? "출발":"정차 "+String(g.sweepSeconds),strip(width-58,58),.sweepBrake,g.braking ? lagoon:red,12)}
        else if g.tacticalClock {label("×1",strip(width-58,58),16,honey,true)}
        else {
            let rate=key(strip(width-58,58),.rate,g.rate==1 ? slate:lagoon)
            label("×"+String(g.rate),rate,16,ivory,true)
        }
        var offset:CGFloat=100
        if police {
            offset=CGFloat(g.cops.count)*47
            for i in g.cops.indices {
                let held=g.guardTime[i,default:0]
                let title=held>=3 ? "잠복✓":held>0 ? "잠복 "+String(Int(ceil(3-held))):"형사 "+String(i+1)
                label(title,key(strip(CGFloat(i)*47,47,true),.unit(i),i==g.selected ? blue:slate),12,ivory,true)
            }
        } else {
            let meter=strip(0,offset,true).insetBy(dx:10*s,dy:3*s)
            let shade:UIColor=g.identity>=75 ? .systemOrange:.systemMint
            label("노출 "+String(g.identity)+"%",meter.divided(atDistance:7*s,from:.maxYEdge).remainder,12,ivory,true)
            let track=CGRect(x:meter.minX,y:meter.maxY-6*s,width:meter.width,height:4*s)
            box(track,ink)
            if g.identity>0 {box(track.divided(atDistance:track.width*CGFloat(g.identity)/100,from:.minXEdge).slice,shade)}
        }
        label(g.caseOpen ? "Q!":"Q",key(strip(offset,48,true),.chapterHelp,g.caseOpen ? .systemOrange:lagoon),17,ivory,true)
        let mic=key(strip(offset+48,46,true),.askVoice,voiceQ.listening ? red:slate)
        symbol(voiceQ.listening ? "stop.fill":"mic.fill",CGPoint(x:mic.midX,y:mic.midY),18*s,ivory)
        label(voiceQ.cloud ? "AI ✓":"AI",key(strip(offset+94,46,true),.chatMode,voiceQ.cloud ? lagoon:slate),12,ivory,true)
        let bubble=strip(offset+140,width-offset-230,true)
        box(bubble.insetBy(dx:3,dy:4),slate)
        if let draftCaption,!g.pursuing {
            let body=bubble.insetBy(dx:9*s,dy:3)
            symbol("arrow.triangle.turn.up.right.diamond.fill",CGPoint(x:body.minX+10*s,y:body.midY),17*s,.systemMint)
            label(draftCaption,body.divided(atDistance:22*s,from:.minXEdge).remainder,14,.systemMint,true)
        } else if voiceQ.active {
            let caption=UILabel(frame:bubble)
            caption.numberOfLines=2;caption.textAlignment = .center;caption.textColor=ivory
            caption.font = .systemFont(ofSize:12*s,weight:.semibold)
            caption.text=tip;caption.drawText(in:bubble.insetBy(dx:8,dy:4))
        } else {label(tip+(qTarget == nil ? "":"  ›"),bubble.insetBy(dx:9,dy:0),13,ivory,true)}
        if !voiceQ.active && draftCaption==nil {
            if let tip=g.suggestion {hits.append((bubble,.qRoute(tip.node)))}
            else if let i=qTarget {hits.append((bubble,.facility(i)))}
        }
        let menu=strip(width-90,90,true)
        let text=police && g.canRequestOfficer ? "지원 가능":"행동"
        let cap=key(menu,.actions,honey)
        symbol("circle.grid.2x2.fill",CGPoint(x:cap.minX+15*s,y:cap.midY),15*s,navy)
        label(text,cap.divided(atDistance:24*s,from:.minXEdge).remainder,13,navy,true)
        if g.pursuing {
            if cityFrame.minY-map.minY>18*s {
                let hint=police ? "목표 → "+sites[g.intercept].name+"    ·    앞뒤로 막아야 검거":g.thief.displayedRide(false).transit ? "대중교통은 가속 불가 · 다음 정류장에서 환승하세요":"거리를 벌려 포위를 푸세요    ·    가속은 현재 구간 최대 4초"
                label(hint,CGRect(x:map.minX,y:map.minY,width:map.width,height:cityFrame.minY-map.minY),12,honey,true)
            }
            let pct=Int(g.pressure*100)
            let bar=message.insetBy(dx:6*s,dy:4*s)
            box(bar,ink)
            box(bar.divided(atDistance:bar.width*g.pressure,from:.minXEdge).slice,red)
            label((g.checkUntil>g.roadClock ? "검문 정차 ":g.sealedRoad ? "퇴로 차단 ":"추격 ")+String(pct)+"%",bar,14,ivory,true)
            let action=police ? sites[g.intercept].name+" 추적 · 무료":
                g.burstSeconds>0 ? "가속 중 "+String(Int(ceil(g.burstSeconds)))+"초":
                g.thief.progress==0 ? "목적지를 누르세요":
                g.thief.displayedRide(false).transit ? "다음 역에서 환승":
                g.burstAvailable ? "긴급 가속 −"+preciseWon(Chase.burstFee):"가속 비용 부족"
            box(bubble.insetBy(dx:2,dy:3),police ? blue: g.burstAvailable ? red:lagoon)
            if let draftCaption {
                let halves=bubble.divided(atDistance:bubble.height/2,from:.minYEdge)
                label(draftCaption,halves.slice,11,ivory,true)
                label(action,halves.remainder,11,ivory,true)
            } else {label(action,bubble,15,ivory,true)}
            hits.append((bubble,.pursuitAction))
        } else {drawFeedback(g,message)}
    }
    private func drawFacilityBubble(_ g:Chase,_ i:Int){
        let f=Facility.all[i], info=f.info(g)
        let here=g.focus.at==f.node && g.focus.route.isEmpty
        let r=speechBox(point(f.node),278,161)
        hits.append((r,.dismissFacility))
        func row(_ y:CGFloat,_ h:CGFloat)->CGRect {
            CGRect(x:r.minX+5*scale,y:r.minY+y*scale,width:r.width-10*scale,height:h*scale)
        }
        symbol(Self.facilityIcons[i],CGPoint(x:r.minX+22*scale,y:r.minY+19*scale),21*scale,lagoon)
        label(f.kind+" · "+f.name,row(0,38).insetBy(dx:34*scale,dy:0),15,navy,true)
        button("×",CGRect(x:r.maxX-40*scale,y:r.minY,width:40*scale,height:38*scale),.dismissFacility,navy,18)
        let bonus=g.rewardedStops.contains(f.node) ? (g.visited.contains(f.node) ? "사용 완료":"해금 완료 · 어디서든 1회 사용"):"첫 방문 · "+g.stopReward(f.node)
        label(facilityStatus.isEmpty ? bonus:facilityStatus,row(38,22),13,lagoon,true)
        label(f.offer(g).name+" · "+info.0,row(60,22),12,navy,true)
        let btn=row(85,71)
        let halves=btn.divided(atDistance:btn.width/2,from:.minXEdge)
        if here {
            if let exit=g.passageExit {button("통로 → "+sites[exit].name,halves.slice,.passage,.systemIndigo,13)}
            else {button("계속 이동",halves.slice,.dismissFacility,navy,14)}
        } else {
            let exit=(!police && !g.passageUsed) ? Chase.secretExits[f.node]:nil
            if let exit {label("05:32 통로 → "+sites[exit].name,halves.slice.divided(atDistance:23*scale,from:.minYEdge).slice,11,navy,true)}
            button("입구로 이동",exit==nil ? halves.slice:halves.slice.divided(atDistance:23*scale,from:.minYEdge).remainder,.facilityGo,blue,14)
        }
        if here || g.readyFacilities.contains(f.node) {
            let reason=f.unavailable(g)
            button(reason ?? ("사용 · "+info.1),halves.remainder,here ? .facilityUse:.skill(i),reason==nil ? lagoon:.darkGray,13)
        } else {label(g.visited.contains(f.node) ? "사용 완료":"방문 후 · "+info.1,halves.remainder,13,navy,true)}
    }
    private func wheel(_ p:CGPoint,_ items:[(String,String,Hit)]){
        let s=min(scale,(map.height-6)/244)
        let d=122*s
        let c=CGPoint(x:min(map.maxX-d,max(map.minX+d,p.x)),y:min(map.maxY-d,max(map.minY+d,p.y)))
        let back=disc(c,2*d)
        navy.withAlphaComponent(0.91).setFill();UIBezierPath(ovalIn:back).fill()
        hits.append((back,.dismissFacility))
        for (i,item) in items.enumerated() {
            let angle=CGFloat(i)*2*CGFloat.pi/CGFloat(items.count)-(items.count==2 ? 0:.pi/2)
            let a=CGPoint(x:c.x+cos(angle)*82*s,y:c.y+sin(angle)*82*s)
            let area=disc(a,70*s)
            let parts=item.1.components(separatedBy:" · ")
            let icon=CGPoint(x:a.x,y:a.y-12*s)
            (item.2 == .action(0) ? honey:ivory).setFill()
            UIBezierPath(ovalIn:disc(icon,36*s)).fill()
            symbol(item.0,icon,21*s,navy)
            label(parts[0],CGRect(x:a.x-37*s,y:a.y+7*s,width:74*s,height:15*s),12,ivory,true)
            if parts.count>1 {label(parts[1],CGRect(x:a.x-36*s,y:a.y+22*s,width:72*s,height:13*s),11,honey,true)}
            hits.append((area,item.2))
        }
        symbol("xmark.circle.fill",c,33*s,ivory)
        hits.append((disc(c,45*s),.dismissFacility))
    }
    func chapterPause(_ g:Chase,_ r:CGRect) {
        func row(_ y:CGFloat)->CGRect {CGRect(x:r.minX+r.width*0.09,y:r.minY+y*r.height,width:r.width*0.82,height:0.13*r.height)}
        label(leaving ? "첫 화면으로 돌아갈까요?":"Q의 3분 추리     /     실시간",row(0.10),21,gold,true)
        if leaving {
            label("진행 중인 추격은 저장되지 않습니다.",row(0.30),16)
            button("추격 종료",row(0.54),.home,.systemRed)
        } else if g.caseOpen {
            let choices:[(String,Int)]
            if police,let lead=g.filmLead {
                label("05:33 촬영   /   05:36 수신   ·   3분 전 영상",row(0.005),13,.systemMint,true)
                label(sites[lead.from].name+"에서 "+lead.direction+"쪽으로 향했습니다. 어느 길목일까요?",row(0.265),17,paper,true)
                label("위쪽이 북쪽입니다. 방향을 맞히고 길목에 도착하면 다음 추격에 지원팀이 합류합니다.",row(0.405),14)
                choices=lead.options.map{(lead.arrow($0)+"    "+sites[$0].name,$0)}
            } else {
                label(g.videoPoint==nil ? "변장 성공 · 영상 식별 불가":"경찰에 3분 전 영상 전달",row(0.005),13,.systemMint,true)
                label("예약한 차를 취소하고 옥분이네 뒷문으로 갈까요?",row(0.265),17,paper,true)
                label("06:16 반월당에서 열쇠를 받으면 위치가 노출됩니다. \(g.arrivalClock)부터 뒷문에서 \(Int(g.doorWait))분 버티세요.",row(0.405),14)
                choices=[("차량 유지 · "+sites[g.station(0)].name,0),("뒷문 선택 · 반월당",1)]
            }
            let zone=row(0.555)
            for (i,c) in choices.enumerated() {
                let rect=CGRect(x:zone.minX+CGFloat(i)*zone.width/2,y:zone.minY,width:zone.width/2,height:zone.height)
                button(c.0,rect,.casePlan(c.1),.systemTeal)
            }
        } else {
            let subtitle=g.videoPoint.map{"05:33 촬영  ·  05:36 수신    /    "+sites[$0].name} ?? "변장으로 블랙박스에서 인물 식별 불가"
            if g.videoDelivered {label(subtitle,row(0.005),13,.systemMint,true)}
            let first = !g.choiceMade && g.videoDelivered && g.time<15 && g.videoPoint != nil
            let quote=police ? "영상은 방금 왔지만, 찍힌 건 3분 전입니다.":"3분 전 모습이 찍혔어요. 이제 어디로 갈까요?"
            label(first ? quote:g.chapterHint,row(0.265),17,paper,true)
            let caption=g.backDoor ? "열쇠를 받으면 위치가 노출됩니다. 뒷문에서 \(Int(g.doorWait))분을 버티세요.":police ? "\(g.selected+1)번 형사에게 지시하거나 지도에서 직접 고르세요.":"노란 원이 추천 합류 지점입니다. 정차한 차에서 \(g.boardingTime)분을 버티세요."
            label(caption,row(0.405),14)
            let target=g.guidance()?.node ?? (police ? g.last:g.station(max(0,Int((g.time-g.arrival)/11)+1)))
            let other=target==3 ? (police ? 6:5):3
            let zone=row(0.555)
            if !g.broke || police {
                for (i,n) in [target,other].enumerated(){
                    let text=(i==0 ? (police ? "단서 추적":g.backDoor ? "뒷문 작전":"차량 합류"):"길목 이동")+"  ·  "+sites[n].name
                    let rect=CGRect(x:zone.minX+CGFloat(i)*zone.width/2,y:zone.minY,width:zone.width/2,height:zone.height)
                    button(text,rect,.chapterChoice(n),i==0 ? .systemTeal:.darkGray)
                }
            }
        }
        button("추격 계속",row(0.74),leaving ? .leave:.chapterHelp,.systemIndigo,17)
    }
    func chapterEnd(_ g:Chase,_ r:CGRect){
        let win=police==g.captured
        func row(_ y:CGFloat,_ h:CGFloat,_ i:Int=0,_ n:Int=1)->CGRect {
            let w=r.width*0.92/CGFloat(n)
            return CGRect(x:r.minX+r.width*0.04+CGFloat(i)*w,y:r.minY+r.height*y,width:w,height:r.height*h)
        }
        label("중구  /  "+stageTitle+(g.funded ? "  ·  지원":"")+"  ·  "+(win ? "사건 완료   ✓":"추격 종료"),row(0.04,0.09),16,.systemMint,true)
        label((g.captured ? "백동구 검거":"백동구 탈출")+"   ·   "+sites[g.thief.at].name,row(0.14,0.115),22,gold,true)
        if g.captured {
            let elapsed=max(0,now-(captureBegan ?? now))
            let spread=scale*(21+32*max(0,1-elapsed*2.5))
            let center=CGPoint(x:r.minX+r.width*0.16,y:row(0.14,0.115).midY)
            let a=CGPoint(x:center.x-spread,y:center.y),b=CGPoint(x:center.x+spread,y:center.y)
            line(a,b,gold,3)
            for p in [a,b] {
                dot(p,navy,15);ring(p,15,ivory,4)
                symbol("lock.fill",p,14*scale,elapsed>0.4 ? honey:navy)
            }
        }
        let account="수입 "+preciseWon(g.receipts)+"   −   지출 "+preciseWon(g.expenses)+"   =   잔액 "+preciseWon(g.funds)
        label(Score(g).result+"    /    "+account,row(0.255,0.085),15)
        box(row(0.365,0.31),UIColor(white:0.15,alpha:1))
        if win {
            label(police ? playerName+"   “가가… 가가?   동구야!”":"동구   “니 아직도 술래가?”",row(0.38,0.09),18,paper,true)
            label(police ? "수갑 찬 친구는 창밖만 봤다. 주머니에서 사진 한 장이 떨어졌다.":"국밥 두 그릇 값을 보냈다. 입금자 이름은 ‘다신안본다’.",row(0.48,0.09),14)
            label("사진 귀퉁이, 문방구 유리문에 카메라를 든 손이 비쳤다.",row(0.57,0.09),14,gold)
        } else {
            label(police ? "도주 차량을 놓쳤습니다.":"도로에서 포위됐습니다.",row(0.39,0.11),17,paper,true)
            label(police ? "다음엔 한 명을 교동으로, 한 명을 동성로로 보내 보세요.":"다음엔 가속을 아껴 뒀다가 차가 도착할 때 사용하세요.",row(0.52,0.11),15,gold)
        }
        label(win ? "중구 지도 획득   ·   대구 1 / 9":"다시보기에서 이동 경로를 확인하세요.",row(0.69,0.09),14,.systemMint,true)
        button("첫 화면",row(0.805,0.16,0,3),.home)
        button(replayFailed ? "다시보기 · 저장 실패":"다시보기",row(0.805,0.16,1,3),.review(0),.systemIndigo)
        button("재도전",row(0.805,0.16,2,3),.retry,blue)
    }
}

extension Board {
    var metresScale:CGFloat {min(map.width/2800,map.height/1660)}
    private var wideCity:Bool {chapterMap && replay.isEmpty && map.width>map.height*2.17}
    var cityFrame:CGRect {
        if chapterMap && replay.isEmpty {
            let field=map
            if wideCity {
                let h=min(field.height,field.width/2.52)
                let w=h*7680/2880
                return CGRect(x:field.midX-w/2,y:field.maxY-h,width:w,height:h)
            }
            return field
        }
        let w=2800*metresScale,h=1660*metresScale
        return CGRect(x:map.midX-w/2,y:map.midY-h/2,width:w,height:h)
    }
    func screen(_ p:CGPoint)->CGPoint {
        CGPoint(x:cityFrame.minX+(p.x-50)*cityFrame.width/2800,y:cityFrame.minY+(p.y-350)*cityFrame.height/1660)
    }
    // Walk the real length of a curved street. The remainder is also used for route previews.
    func remainder(_ a:Int,_ b:Int,_ fraction:Double)->[CGPoint] {
        let points=JungGu.street(a,b)
        var left=(JungGu.lengths[Corridor(a,b)] ?? 0)*fraction
        for i in 1..<points.count {
            let start=points[i-1],end=points[i]
            let length=hypot(end.x-start.x,end.y-start.y)
            if left<length {
                let t=left/length
                let p=CGPoint(x:start.x+(end.x-start.x)*t,y:start.y+(end.y-start.y)*t)
                return [p]+points[i...]
            }
            left-=length
        }
        return [JungGu.district.nodes[b]]
    }
    func streetPoint(_ a:Int,_ b:Int,_ fraction:Double)->CGPoint {
        screen(remainder(a,b,fraction)[0])
    }
    func drawSteps(_ u:Unit,_ steps:[Int],_ color:UIColor,_ dashed:Bool){
        guard !steps.isEmpty else{return}
        let path=UIBezierPath()
        path.move(to:pos(u))
        var previous=u.at
        for (index,n) in steps.enumerated(){
            var points:[CGPoint]
            if index==0,let end=u.route.first,u.progress>0 {
                points=n==u.at ? remainder(end,u.at,1-u.progress):remainder(u.at,end,u.progress)
            } else {points=JungGu.street(previous,n)}
            for p in points.dropFirst(){path.addLine(to:screen(p))}
            if points.count>1 {
                let i=points.count/2
                arrow(screen(points[i-1]),screen(points[i]),color)
            }
            previous=n
        }
        if dashed {path.setLineDash([6*scale,4*scale],count:2,phase:0)}
        path.lineWidth=2.7*scale;path.lineJoinStyle = .round;color.setStroke();path.stroke()
    }
    func drawDistrict(_ g:Chase?,_ guide:(node:Int,route:[Int])?){
        let night=g?.night ?? (!replay.isEmpty ? replay[Int(cursor)].night:true)
        let district=JungGu.district
        let frame=cityFrame
        if frame.minY>map.minY && replay.isEmpty {
            navy.setFill();UIRectFill(CGRect(x:map.minX,y:map.minY,width:map.width,height:frame.minY-map.minY))
        }
        let viewport=CGRect(x:map.minX,y:frame.minY,width:map.width,height:frame.height)
        if wideCity {
            let art=frame.insetBy(dx:-frame.width/10,dy:0)
            let ctx=UIGraphicsGetCurrentContext()
            ctx?.saveGState()
            ctx?.clip(to:viewport)
            wideArt?.draw(in:art)
            ctx?.restoreGState()
        } else {cityArt?.draw(in:frame)}
        if night {
            UIColor(red:0.05,green:0.10,blue:0.32,alpha:0.105).setFill()
            UIRectFillUsingBlendMode(viewport,.normal)
        }
        let credit=CGRect(x:viewport.minX,y:frame.maxY-15*scale,width:220*scale,height:15*scale)
        box(credit,ink.withAlphaComponent(0.86))
        label("© OpenStreetMap contributors · ODbL  /  Kenney CC0",credit,9,paper)
        let north=CGRect(x:viewport.maxX-38*scale,y:frame.minY,width:38*scale,height:22*scale)
        box(north,ink.withAlphaComponent(0.8));label("↑ 북",north,11,paper,true)
        // Stroke the joined network in passes, so no seam crosses a junction.
        let routes=[UIBezierPath(),UIBezierPath()]
        let junction=g?.junction
        var reachable=Set<Int>()
        for edge in district.segments {
            let active=edge.a==junction || edge.b==junction
            if active {reachable.insert(edge.a);reachable.insert(edge.b)}
            let path=routes[active ? 1:0]
            path.move(to:screen(edge.points[0]))
            for p in edge.points.dropFirst(){path.addLine(to:screen(p))}
        }
        let turquoise=UIColor(red:0.02,green:0.64,blue:0.67,alpha:1)
        let porcelain=UIColor(red:1,green:0.97,blue:0.84,alpha:1)
        let rim=UIColor(red:0.32,green:0.36,blue:0.39,alpha:1)
        for (index,path) in routes.enumerated() {
            let active=index==1
            let unit=scale*(wideCity ? 0.84:1)
            path.lineJoinStyle = .round;path.lineCapStyle = .round
            path.lineWidth=(active ? 9:6.8)*unit
            (active ? navy:rim).setStroke();path.stroke()
            path.lineWidth=(active ? 6.5:4.8)*unit
            (active ? turquoise:porcelain).setStroke();path.stroke()
            path.lineWidth=(active ? 2.4:1.5)*unit
            path.setLineDash([1*unit,5*unit],count:2,phase:0)
            (active ? UIColor.white:rim.withAlphaComponent(0.55)).setStroke();path.stroke()
        }
        for i in district.nodes.indices where !JungGu.stations.contains(i) || g?.liveRoads != true {
            let p=point(i),active=reachable.contains(i)
            let radius:CGFloat=active ? 7:5.1
            let tone=active ? turquoise:mapKind(i).accent
            dot(CGPoint(x:p.x,y:p.y+1.6*scale),navy.withAlphaComponent(0.68),radius+0.6)
            dot(p,tone,radius+0.5)
            dot(p,porcelain,radius-0.8)
            dot(p,tone,radius-2.4)
            dot(CGPoint(x:p.x-scale,y:p.y-scale),.white.withAlphaComponent(0.65),1)
        }
        guard let g else{return}
        if g.liveRoads && !g.districtClosed(at:g.time) {
            for (index,route) in JungGu.railLines.enumerated() {
            let rail=UIBezierPath()
            for edge in district.segments where route.contains(edge.a) && route.contains(edge.b) && JungGu.metro.contains(Corridor(edge.a,edge.b)) {
                rail.move(to:screen(edge.points[0]))
                for p in edge.points.dropFirst(){rail.addLine(to:screen(p))}
            }
            rail.lineJoinStyle = .round;rail.lineWidth=6*scale;navy.setStroke();rail.stroke()
            rail.lineWidth=4*scale;[UIColor.systemRed,.systemGreen,.systemYellow][index].setStroke();rail.stroke()
            rail.lineWidth=1.3*scale;rail.setLineDash([5*scale,5*scale],count:2,phase:0)
            ivory.setStroke();rail.stroke()
            }
        }
        if let i=facilityIndex {
            let dest=Facility.all[i].node
            drawSteps(g.focus,g.send(g.focus,dest,police).waypoints,.systemOrange,false)
        } else {
            drawSteps(g.focus,g.focus.waypoints,paper,false)
        }
        if facilityIndex==nil,g.focus.goal<7,let guide,g.focus.goal != guide.node {drawSteps(g.focus,guide.route,police ? .systemPink:gold,true)}
        drawMetro(g)
        var reserved=sites.indices.flatMap { i -> [CGRect] in
            let pt=point(i)
            return [CGRect(x:pt.x-15*scale,y:pt.y-15*scale,width:30*scale,height:30*scale),
                    CGRect(x:pt.x-(i==0 ? 98:39)*scale,y:pt.y+(i==0 ? -16:12)*scale,width:78*scale,height:21*scale)]
        }
        if let n=guide?.node {
            let pt=point(n)
            reserved.append(CGRect(x:pt.x-44*scale,y:pt.y-39*scale,width:88*scale,height:23*scale))
        }
        reserved += Facility.all.map{$0.target(frame)}
        if g.liveRoads {
            for n in JungGu.stations {
                let (p,u,pole)=stationLayout(n)
                reserved.append(CGRect(x:p.x+(pole-11)*u,y:p.y-52*u,width:22*u,height:65*u))
            }
        }
        for edge in paths where edge.next(g.junction) != nil {
            let p=streetPoint(edge.a,edge.b,0.5)
            let aboveRail=g.liveRoads && JungGu.metro.contains(edge.corridor)
            let base=CGRect(x:p.x-18*scale,y:p.y-(aboveRail ? 32:8)*scale,width:36*scale,height:16*scale)
            let options:[CGFloat]=[0,22,-22,42,-42]
            guard let badge=options.map({base.offsetBy(dx:$0*scale,dy:0)}).first(where:{b in
                map.contains(b) && !reserved.contains(where:{$0.intersects(b)})
            }) else {continue}
            if badge != base || aboveRail {line(p,CGPoint(x:badge.midX,y:badge.midY),paper,0.8)}
            reserved.append(badge)
            let vehicle=g.rideOn(edge,g.focus.choice(police))
            let delayed=g.congested(edge,at:g.time) && vehicle.factor(edge,jam:true)>vehicle.factor(edge,jam:false)
            box(badge,delayed ? .systemRed:ink)
            label(String(format:"%.1f분",g.seconds(edge,police)),badge,10,paper,true)
        }
    }
}

extension Facility {
    func target(_ frame:CGRect)->CGRect {
        let size=max(44,frame.width*0.078)
        return CGRect(x:frame.minX+frame.width*(400+x+dx)/5600-size/2,
                      y:frame.minY+frame.height*(y+dy-105)/3320-size/2,width:size,height:size)
    }
}

// Presentation only. All world positions and action availability come from Chase.
extension Board {
    private var navy:UIColor {UIColor(red:0.06,green:0.105,blue:0.20,alpha:1)}
    private var honey:UIColor {UIColor(red:1,green:0.79,blue:0.26,alpha:1)}
    private var lagoon:UIColor {UIColor(red:0.05,green:0.41,blue:0.42,alpha:1)}
    private var ivory:UIColor {UIColor(red:1,green:0.974,blue:0.905,alpha:1)}
    private func disc(_ p:CGPoint,_ d:CGFloat)->CGRect {
        CGRect(x:p.x-d/2,y:p.y-d/2,width:d,height:d)
    }
    private func symbol(_ name:String,_ p:CGPoint,_ side:CGFloat,_ color:UIColor){
        let config=UIImage.SymbolConfiguration(pointSize:side,weight:.bold)
        guard let image=UIImage(systemName:name,withConfiguration:config) else{return}
        let k=side/max(image.size.width,image.size.height)
        let w=image.size.width*k,h=image.size.height*k
        image.withTintColor(color,renderingMode:.alwaysOriginal).draw(in:CGRect(x:p.x-w/2,y:p.y-h/2,width:w,height:h))
    }
    private func figure(_ p:CGPoint,_ height:CGFloat,cop:Bool,mask:Bool=false,moving:Bool=false,fast:Bool=false,left:Bool=false,index:Int=0,sweat:Bool=false){
        guard let ctx=UIGraphicsGetCurrentContext() else{return}
        ctx.saveGState();defer{ctx.restoreGState()}
        let ratio=height/52
        ctx.translateBy(x:p.x,y:p.y)
        ctx.scaleBy(x:left ? -ratio:ratio,y:ratio)
        let phase=CGFloat(now)*(fast ? 17:10)+CGFloat(index)*1.6
        let stride=moving ? sin(phase)*(fast ? 6:4):0
        let bounce=moving ? abs(sin(phase))*(fast ? 4:2):sin(CGFloat(now)*3+CGFloat(index))*0.6
        let outline=navy
        let skin=UIColor(red:1,green:0.79,blue:0.60,alpha:1)
        let rose=UIColor(red:1,green:0.43,blue:0.33,alpha:1)
        let uniform=UIColor(red:0.14,green:0.42,blue:0.94,alpha:1)
        let coat=cop ? uniform:(mask ? lagoon:UIColor(red:0.92,green:0.22,blue:0.19,alpha:1))
        func paint(_ path:UIBezierPath,_ fill:UIColor,_ edge:CGFloat){
            fill.setFill();path.fill()
            if edge>0 {outline.setStroke();path.lineWidth=edge;path.stroke()}
        }
        func oval(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ c:UIColor,_ edge:CGFloat=0){
            paint(UIBezierPath(ovalIn:CGRect(x:x,y:y,width:w,height:h)),c,edge)
        }
        func rect(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat,_ c:UIColor,_ edge:CGFloat=0){
            paint(UIBezierPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerRadius:r),c,edge)
        }
        oval(-16,-3,32,7,outline.withAlphaComponent(0.34))
        ctx.translateBy(x:0,y:-bounce)
        for side:CGFloat in [-1,1] {
            let x=side*(5+stride)
            rect(x-4,-10-max(0,side*stride),9,10,4,outline)
            rect(x-3,-3-max(0,side*stride),7,2,1,ivory)
        }
        if !cop && !mask {
            oval(-18,-23,14,18,honey,2)
            rect(-18,-25,8,4,2,outline)
        }
        if moving {ctx.rotate(by:fast ? 0.13:0.055)}
        rect(-10,-22,21,17,6,coat,2.3)
        rect(-9,-11,19,3,1,outline)
        if cop {
            rect(-1,-20,3,7,1,ivory)
            rect(5,-16,4,4,1,honey)
        } else {
            rect(-8,-16,17,2,1,ivory)
        }
        for side:CGFloat in [-1,1] {
            oval(side*10-3,-16+side*stride*0.7,7,8,skin,1.6)
        }
        oval(-17,-45,35,28,outline)
        oval(-16,-42,33,24,skin,1.8)
        oval(-18,-33,6,8,skin,1.6)
        if !cop && !mask {rect(-13,-36,30,11,5,outline)}
        for x:CGFloat in [-5,9] {
            if mask {
                oval(x-5,-36,11,10,outline)
                oval(x-3,-35,4,2,ivory)
            } else {
                oval(x-2,-34,5,8,cop ? outline:.white)
                oval(x,-33,2,3,cop ? .white:outline)
            }
            oval(x-3,-25,6,2.8,rose.withAlphaComponent(0.8))
        }
        rect(0,-24,5,2,1,outline)
        if cop {
            rect(-18,-50,36,14,6,uniform,2.4)
            rect(-15,-41,35,5,2,outline)
            oval(-3,-49,10,10,honey,1.5)
            oval(0,-46,4,4,ivory)
        } else if mask {
            rect(-13,-51,28,12,4,honey,2)
            rect(-13,-44,28,4,1,lagoon)
            rect(-19,-41,40,5,2,honey,1.8)
            oval(-4,-25,7,4,outline);oval(2,-25,7,4,outline)
        } else {
            oval(-16,-51,33,20,coat,2)
            rect(-18,-41,37,6,3,coat,2)
            rect(-10,-40,7,4,1,ivory)
            rect(-6,-49,12,2,1,ivory.withAlphaComponent(0.46))
        }
        if sweat {
            let y = -38+CGFloat(now.truncatingRemainder(dividingBy:0.6))*12
            oval(17,y,6,10,.systemCyan,1.4);oval(18,y+3,2,4,.white)
        }
    }
    private func brokerVan(_ p:CGPoint,_ boarding:Double){
        guard let ctx=UIGraphicsGetCurrentContext() else{return}
        ctx.saveGState();defer{ctx.restoreGState()}
        ctx.translateBy(x:p.x,y:p.y);ctx.scaleBy(x:scale,y:scale)
        func part(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ c:UIColor){
            let path=UIBezierPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerRadius:3)
            c.setFill();path.fill();navy.setStroke();path.lineWidth=1.5;path.stroke()
        }
        part(-15,-24,27,15,honey);part(-12,-21,20,9,.systemCyan)
        part(-20,-14,42,13,honey)
        part(-15,-6,9,8,navy);part(8,-6,9,8,navy)
        part(17,-12,5,6,ivory)
        if boarding>0 {part(-7,-19,14,17,navy);part(-8-10*boarding,-19,10,17,honey)}
    }
    private func drawTraffic(_ g:Chase){
        guard g.liveRoads else{return}
        for (link,until) in g.posts {
            let mid=streetPoint(link.a,link.b,0.5)
            let badge=CGRect(x:mid.x-24*scale,y:mid.y-11*scale,width:48*scale,height:22*scale)
            box(badge,red)
            label("검문 "+String(Int(ceil(until-g.time))),badge,11,.white,true)
        }
    }
    private func drawMetro(_ g:Chase){
        let trains=g.trains(at:g.trainDisplayClock)
        guard !trains.isEmpty,let ctx=UIGraphicsGetCurrentContext() else{return}
        ctx.saveGState();ctx.clip(to:cityFrame)
        for stations in JungGu.railLines {
            drawService(g,trains,stations,ctx)
        }
        ctx.restoreGState()
    }
    private func drawService(_ g:Chase,_ trains:[Chase.Train],_ stations:[Int],_ ctx:CGContext){
        let line=stations.indices.dropLast().map { JungGu.street(stations[$0],stations[$0+1]) }
        // Keep the timetable in metres, but sample the two car bodies in display points.
        var track=[CGPoint](),arc=[CGFloat](),length:CGFloat=0
        var starts=[CGFloat]()
        for points in line {
            starts.append(length)
            for world in points {
                let p=screen(world)
                if let q=track.last {
                    let span=hypot(p.x-q.x,p.y-q.y)
                    if span<0.01 {continue}
                    length+=span
                }
                track.append(p);arc.append(length)
            }
        }
        func sample(_ d:CGFloat)->CGPoint {
            let s=min(length,max(0,d))
            let i=arc.firstIndex(where:{$0>s}) ?? (arc.count-1)
            let a=track[i-1],b=track[i],f=(s-arc[i-1])/(arc[i]-arc[i-1])
            return CGPoint(x:a.x+(b.x-a.x)*f,y:a.y+(b.y-a.y)*f)
        }
        let unit=min(scale,cityFrame.width/(wideCity ? 1100:900))
        for train in trains {
            guard let a=stations.firstIndex(of:train.from),let b=stations.firstIndex(of:train.to) else{continue}
            let k=min(a,b),points=line[k]
            let direction:CGFloat=a<b ? 1:-1
            var remaining=(JungGu.lengths[Corridor(train.from,train.to)] ?? 0)*(a<b ? train.progress:1-train.progress)
            var distance=starts[k]
            for (u,v) in zip(points,points.dropFirst()) {
                let span=hypot(u.x-v.x,u.y-v.y)
                guard span>0 else{continue}
                let x=screen(u),y=screen(v)
                distance+=hypot(x.x-y.x,x.y-y.y)*min(1,remaining/span)
                remaining-=span
                if remaining<=0 {break}
            }
            distance=max(26*unit,min(length-26*unit,distance))
            let before=sample(distance-19*unit),after=sample(distance+19*unit)
            let heading=atan2(after.y-before.y,after.x-before.x)
            let offset = -direction*9*unit
            func body(_ t:CGFloat)->CGPoint {
                let p=sample(distance+direction*t*unit)
                return CGPoint(x:p.x-sin(heading)*offset,y:p.y+cos(heading)*offset)
            }
            let joint=body(0)
            for front in [false,true] {
                let tip=body(front ? 26:-26)
                // Limit articulation on tight schematic corners without stretching the carriage.
                let axis=heading+((front == (direction>0)) ? 0:CGFloat.pi)
                let turn=atan2(tip.y-joint.y,tip.x-joint.x)-axis
                let angle=axis+max(-0.32,min(0.32,atan2(sin(turn),cos(turn))))
                ctx.saveGState()
                ctx.translateBy(x:joint.x,y:joint.y)
                ctx.rotate(by:angle)
                ctx.scaleBy(x:unit,y:cos(angle)<0 ? -unit:unit)
                metroCoach(ctx,front:front,doors:train.phase<3)
                ctx.restoreGState()
            }
        }
    }
    private func metroCoach(_ ctx:CGContext,front:Bool,doors:Bool){
        let blue=UIColor(red:0.08,green:0.18,blue:0.29,alpha:1)
        let glass=UIColor(red:0.29,green:0.76,blue:0.88,alpha:1)
        let skirt=UIColor(red:0.96,green:0.27,blue:0.12,alpha:1)
        let silver=UIColor(red:0.72,green:0.81,blue:0.85,alpha:1)
        func panel(_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ r:CGFloat,_ color:UIColor){
            color.setFill()
            UIBezierPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerRadius:r).fill()
        }
        panel(-1,-3,4,7,1,blue)
        panel(1,-5,25,15,4,navy.withAlphaComponent(0.38))
        panel(0.5,-8,25.5,16.5,4.5,blue)
        panel(1.5,-7,23.5,14,3.8,ivory)
        panel(2,-6,21,4,2,silver)
        panel(6,-6.5,8,2.8,1,.white)
        panel(2,-2.5,22,6,1.5,blue)
        panel(2,4,22,2,1,skirt)
        for x:CGFloat in [3,7.2,15] {panel(x,-1.6,3.1,3.7,0.6,glass);panel(x,-1.6,3.1,1,0.3,ivory)}
        panel(10.8,-2.6,3.6,9,0.7,doors ? .systemMint:silver)
        panel(11.5,-1.5,2.2,doors ? 7:3,0.5,blue)
        panel(18.6,-5.2,6.4,11.2,2.6,skirt)
        panel(19,-4,6,6.7,2,blue)
        panel(20,-3,4,2,1,glass)
        panel(20,0.7,3.7,0.8,0.3,honey)
        for x:CGFloat in [19.9,23] {panel(x,3.2,1.6,1.7,0.8,front ? .white:.systemRed)}
    }
    // Schematic district layer. The last field is an existing street access point.
    private enum MapKind {
        case station,park,market,landmark,district,facility
        var accent:UIColor {
            switch self {
            case .station:return UIColor(red:0.1,green:0.19,blue:0.32,alpha:1)
            case .park:return UIColor(red:0.02,green:0.49,blue:0.32,alpha:1)
            case .market:return UIColor(red:0.82,green:0.32,blue:0.09,alpha:1)
            case .landmark:return UIColor(red:0.48,green:0.31,blue:0.67,alpha:1)
            case .district:return UIColor(red:0.12,green:0.4,blue:0.7,alpha:1)
            case .facility:return UIColor(red:0.08,green:0.46,blue:0.56,alpha:1)
            }
        }
        var icon:String {
            switch self {
            case .station:return "tram.fill"
            case .park:return "tree.fill"
            case .market:return "basket.fill"
            case .landmark:return "building.columns.fill"
            case .district:return "mappin"
            case .facility:return "building.2.fill"
            }
        }
    }
    private func mapKind(_ n:Int)->MapKind {
        if let item=Self.landmarks.first(where:{$0.4==n}) {return item.1}
        return n==1 || n==2 ? .district:.facility
    }
    private func mapTitle(_ n:Int)->String {
        Self.landmarks.first(where:{$0.4==n})?.0 ?? sites[n].name
    }
    private func mapWidth(_ title:String)->CGFloat {
        let width=(title as NSString).size(withAttributes:[.font:UIFont.systemFont(ofSize:11,weight:.bold)]).width
        return (ceil(width)+31)*scale
    }
    private func mapMedallion(_ n:Int,_ p:CGPoint){
        let kind=mapKind(n)
        dot(p,.white,8.4)
        dot(p,kind.accent,7.3)
        let icon=(kind == .facility && (7..<20).contains(n)) ? Self.facilityIcons[n-7]:kind.icon
        symbol(icon,p,10*scale,.white)
    }
    private func placeLabel(_ n:Int,_ title:String,_ r:CGRect,selected:Bool=false,alert:UIColor?=nil){
        let kind=mapKind(n),s=scale
        let bg=UIBezierPath(roundedRect:r,cornerRadius:9*s)
        let ctx=UIGraphicsGetCurrentContext()
        ctx?.saveGState()
        ctx?.setShadow(offset:CGSize(width:0,height:1.3*s),blur:2*s,color:navy.withAlphaComponent(0.42).cgColor)
        (alert ?? UIColor(red:1,green:0.994,blue:0.953,alpha:1)).setFill();bg.fill()
        ctx?.restoreGState()
        (alert ?? (selected ? gold:kind.accent)).setStroke()
        bg.lineWidth=(selected ? 2:1)*s;bg.stroke()
        if kind == .station {
            drawRailMark(r)
        } else {
            mapMedallion(n,CGPoint(x:r.minX+10*s,y:r.midY))
        }
        let inkColor:UIColor=alert != nil && police ? .white:navy
        label(title,CGRect(x:r.minX+21*s,y:r.minY,width:r.width-26*s,height:r.height),11,inkColor,true)
    }
    private static let landmarks:[(String,MapKind,CGFloat,CGFloat,Int)]=[
        ("달성공원역",.station,23,9,20),("서문시장역",.station,23,36,21),("청라언덕역",.station,23,62,22),
        ("남산역",.station,30,92,23),("명덕역",.station,51,92,24),("반월당역",.station,51,62,6),
        ("중앙로역",.station,51,32,25),("경대병원역",.station,78,62,26),
        ("달성공원",.park,8,14,27),("경상감영공원",.park,40,20,29),("2·28기념중앙공원",.park,66,32,30),
        ("국채보상운동기념공원",.park,86,32,31),
        ("서문시장",.market,8,38,28),("번개시장",.market,52,7,18),("교동시장",.market,65,14,38),
        ("방천시장",.market,90,70,32),("약령시",.market,43,48,34),
        ("계산성당",.landmark,30,48,35),("대구근대역사관",.landmark,36,7,36),("대구제일교회",.landmark,36,32,37),
        ("김광석길",.district,89,88,33),("동성로",.district,61,48,3),("동인동",.district,81,12,4),
        ("삼덕동",.district,80,48,39),("남산동",.district,40,78,42),("대신동",.district,9,57,40),("대봉동",.district,73,82,41)
    ]
    private func districtPlaces(_ g:Chase){
        let s=scale
        for n in sites.indices where n>=27 {hits.append((disc(point(n),44),.node(n)))}
        guard g.liveRoads else{return}
        let viewport=map.intersection(cityFrame).insetBy(dx:3*s,dy:3*s)
        var occupied=[CGRect]()
        for n in sites.indices {
            let p=point(n)
            occupied.append(disc(p,10*s))
            if JungGu.stations.contains(n) {
                let (a,u,pole)=stationLayout(n)
                occupied.append(CGRect(x:a.x+(pole-11)*u,y:a.y-52*u,width:22*u,height:65*u))
            }
        }
        for f in Facility.all {
            let r=f.target(cityFrame)
            occupied.append(disc(CGPoint(x:r.midX,y:r.midY),10*s))
        }
        for actor in g.cops + (police && !g.seesRunner ? []:[g.thief]) {
            let p=pos(actor)
            occupied.append(CGRect(x:p.x-24*s,y:p.y-44*s,width:48*s,height:44*s))
        }
        occupied.append(CGRect(x:map.minX,y:map.maxY-16*s,width:220*s,height:16*s))
        occupied.append(CGRect(x:map.maxX-140*s,y:viewport.minY,width:140*s,height:34*s))
        let selected=facilityIndex.map{Facility.all[$0].node} ?? g.focus.goal
        var priority=[selected]
        if let guide=guideLabel {priority.append(guide.node)}
        priority += JungGu.stations + [42,34,19,14] + Array(sites.indices)
        var captions=[(Int,String,CGRect,CGFloat)]()
        for n in priority where districtLabelFrames[n]==nil {
            let p=point(n),alert=guideLabel?.node==n
            let name=(alert ? guideLabel!.title:mapTitle(n))+(g.blocked[n] == nil ? "":" · 통제")
            let factor:CGFloat=n==selected ? 1.09:alert ? 0.92:wideCity ? 0.64:0.69
            let w=mapWidth(name)*factor,h=20*s*factor
            func rect(_ dx:CGFloat,_ dy:CGFloat)->CGRect {
                CGRect(x:min(viewport.maxX-w,max(viewport.minX,p.x+dx-w/2)),
                       y:min(viewport.maxY-h,max(viewport.minY,p.y+dy-h/2)),width:w,height:h)
            }
            func free(_ r:CGRect)->Bool {
                let padded=r.insetBy(dx:-1.6*s,dy:-1.6*s)
                return !occupied.contains(where:{$0.intersects(padded)})
            }
            let y=h/2+(alert ? 16:8)*s,x=w/2+8*s
            var best:CGRect?
            search: for j in 0...12 {
                let d=CGFloat(j)*6*s
                for dy in [y+d,-y-d] {
                    for dx in [0,w*0.28,-w*0.28,w*0.52,-w*0.52] {
                        let r=rect(dx,dy)
                        if free(r) {best=r;break search}
                    }
                }
                for dx in [x+d,-x-d] {
                    for dy in [0,y,-y,2*y,-2*y] {
                        let r=rect(dx,dy)
                        if free(r) {best=r;break search}
                    }
                }
            }
            if best==nil {
                var nearest=CGFloat.infinity
                for j in stride(from:viewport.minY,through:viewport.maxY-h,by:4*s) {
                    let dy=j+h/2-p.y
                    if dy*dy>=nearest {continue}
                    for i in stride(from:viewport.minX,through:viewport.maxX-w,by:4*s) {
                        let r=CGRect(x:i,y:j,width:w,height:h)
                        let dx=r.midX-p.x
                        let distance=dx*dx+dy*dy
                        if distance<nearest && free(r) {best=r;nearest=distance}
                    }
                }
            }
            let r=best ?? rect(0,y)
            districtLabelFrames[n]=r
            occupied.append(r)
            captions.append((n,name,r,factor))
            let end=CGPoint(x:min(r.maxX,max(r.minX,p.x)),y:min(r.maxY,max(r.minY,p.y)))
            if hypot(end.x-p.x,end.y-p.y)>10*s {
                line(p,end,navy,1.8);line(p,end,ivory,0.85)
            }
        }
        for (n,name,r,factor) in captions {
            let ctx=UIGraphicsGetCurrentContext()
            ctx?.saveGState()
            ctx?.translateBy(x:r.minX,y:r.minY)
            ctx?.scaleBy(x:factor,y:factor)
            placeLabel(n,name,CGRect(x:0,y:0,width:r.width/factor,height:20*s),selected:n==selected,
                       alert:guideLabel?.node==n ? guideLabel?.color:nil)
            ctx?.restoreGState()
            hits.append((r,(7..<20).contains(n) ? .facility(n-7):.node(n)))
        }
    }
    private func districtGuide(){
        let s=scale
        let area=map.insetBy(dx:5*s,dy:3*s)
        hits.removeAll();overlayStart=0
        box(area,navy.withAlphaComponent(0.91))
        let field=area.insetBy(dx:3*s,dy:0).divided(atDistance:33*s,from:.minYEdge).remainder
        func pointAt(_ i:Int)->CGPoint {
            let (_,_,x,y,_)=Self.landmarks[i]
            return CGPoint(x:field.minX+x*field.width/100,y:field.minY+y*field.height/100)
        }
        let tracks=JungGu.railLines.map{route in route.compactMap{node in Self.landmarks.firstIndex{$0.4==node}}}
        let colors:[UIColor]=[.systemRed,.systemGreen,.systemYellow]
        for (j,track) in tracks.enumerated(){
            let tint=colors[j]
            let key=CGRect(x:area.minX+(10+CGFloat(j)*52)*s,y:area.minY,width:50*s,height:31*s)
            label("● "+String(j+1)+"호선",key,12,tint,true)
            for (a,b) in zip(track,track.dropFirst()){line(pointAt(a),pointAt(b),tint,4)}
        }
        let hint=guidePin.map{Self.landmarks[$0].0+"  →  이동"} ?? "중구 명소 · 도시철도   /   장소를 눌러 이동 지점 확인"
        let bar=CGRect(x:area.minX+166*s,y:area.minY,width:area.width-235*s,height:32*s)
        if let i=guidePin {button(hint,bar,.node(Self.landmarks[i].4),lagoon,13)}
        else {label(hint,bar,13,ivory,true)}
        button("닫기",CGRect(x:area.maxX-66*s,y:area.minY,width:64*s,height:33*s),.districtGuide,blue,13)
        for (i,item) in Self.landmarks.enumerated(){
            let (name,_,_,_,n)=item
            let p=pointAt(i),w=mapWidth(name)
            let r=CGRect(x:p.x-w/2,y:p.y-10*s,width:w,height:20*s)
            placeLabel(n,name,r,selected:guidePin==i)
            hits.append((r,.guidePin(i)))
        }
    }
    private func drawRailMark(_ r:CGRect){
        func at(_ x:CGFloat,_ y:CGFloat)->CGPoint {
            CGPoint(x:r.minX+x*scale,y:r.midY+y*scale)
        }
        UIColor.white.setFill()
        UIBezierPath(roundedRect:CGRect(x:r.minX+2*scale,y:r.midY-9*scale,width:21*scale,height:18*scale),cornerRadius:4*scale).fill()
        line(at(4,-3),at(21,-3),UIColor(red:0,green:0.59,blue:0.28,alpha:1),2.6)
        line(at(17,-8),at(17,8),.systemRed,2.6)
        line(at(7,-8),at(7,1),.systemYellow,2.6)
        line(at(7,1),at(12,6),.systemYellow,2.6)
        line(at(12,6),at(21,6),.systemYellow,2.6)
        for stop in [at(7,-3),at(17,-3),at(17,6)] {
            dot(stop,navy,2.4);dot(stop,.white,1.5)
        }
    }
    private func stationLayout(_ n:Int)->(CGPoint,CGFloat,CGFloat){
        let base=point(n)
        let u=min(scale*0.64,cityFrame.width/(wideCity ? 1480:1120),(base.y-cityFrame.minY-1)/58)
        let p=CGPoint(x:base.x,y:base.y-6.5*u)
        let side:CGFloat=(n==25 || n==26 || n==20 || n==21) ? 1:-1
        let pole=side*20
        return (p,u,pole)
    }
    private func stationEntrances(_ g:Chase){
        guard g.liveRoads,let ctx=UIGraphicsGetCurrentContext() else{return}
        let closed=g.districtClosed(at:g.time)
        for n in JungGu.stations {
            let lines=JungGu.railLines.indices.filter{JungGu.railLines[$0].contains(n)}
            let color:UIColor=closed ? .darkGray:[UIColor.systemRed,.systemGreen,.systemOrange][lines[0]]
            let base=point(n)
            let (p,u,pole)=stationLayout(n)
            ctx.saveGState();ctx.translateBy(x:p.x,y:p.y);ctx.scaleBy(x:u,y:u)
            func poly(_ c:UIColor,_ points:[CGPoint]){
                c.setFill();ctx.beginPath();ctx.addLines(between:points);ctx.closePath();ctx.fillPath()
            }
            func slab(_ c:UIColor,_ x:CGFloat,_ y:CGFloat,_ w:CGFloat,_ h:CGFloat,_ radius:CGFloat){
                c.setFill();UIBezierPath(roundedRect:CGRect(x:x,y:y,width:w,height:h),cornerRadius:radius).fill()
            }
            slab(navy.withAlphaComponent(0.4),-15,6,33,9,4)
            poly(navy,[CGPoint(x:-11,y:0),CGPoint(x:11,y:0),CGPoint(x:17,y:13),CGPoint(x:-17,y:13)])
            for j in 0..<4 {
                let t=CGFloat(j)
                slab(UIColor(white:0.45+t*0.15,alpha:1),-7-t,2+t*2.6,14+t*2,1.8,0.5)
            }
            for side:CGFloat in [-1,1] {
                poly(color,[CGPoint(x:side*9,y:-5),CGPoint(x:side*12,y:-4),CGPoint(x:side*16,y:9),CGPoint(x:side*12,y:11)])
                ctx.setStrokeColor(ivory.cgColor);ctx.setLineWidth(1.6)
                ctx.move(to:CGPoint(x:side*10,y:-4));ctx.addLine(to:CGPoint(x:side*14,y:9));ctx.strokePath()
            }
            // A freestanding enamel wayfinding pillar beside the stairs.
            // Show the first serving line on the pillar.
            ctx.translateBy(x:pole,y:0)
            let metal=UIColor(red:0.61,green:0.71,blue:0.73,alpha:1)
            slab(navy.withAlphaComponent(0.34),-8,8,24,6,3)
            slab(navy,-10,5,20,7,2)
            slab(metal,-9,5,17,4,1)
            slab(navy,-8,-48,16,55,2)
            slab(metal,-6.6,-47,13,51,1)
            slab(ivory,-6,-47,1.5,50,0.5)
            slab(color,-4.5,-46,9,46,1)
            slab(navy,-10,-51,20,37,3)
            slab(ivory,-9,-50,18,34,2)
            slab(color,-8,-49,16,17,1.5)
            symbol("tram.fill",CGPoint(x:0,y:-40.5),12,.white)
            slab(closed ? .darkGray:honey,-8,-31,16,14,1)
            let exit=lines.map{String($0+1)}.joined(separator:"·")
            let attrs:[NSAttributedString.Key:Any]=[.font:UIFont.systemFont(ofSize:lines.count>1 ? 8:13,weight:.black),.foregroundColor:navy]
            let number=(closed ? "×":exit) as NSString
            let size=number.size(withAttributes:attrs)
            number.draw(at:CGPoint(x:-size.width/2,y:-24-size.height/2),withAttributes:attrs)
            symbol("arrow.down",CGPoint(x:0,y:-7),7,ivory)
            ctx.restoreGState()
            let tower=CGRect(x:p.x+pole*u-22,y:p.y-52*u,width:44,height:max(45,57*u))
            hits.append((tower,.node(n)))
            hits.append((disc(base,44),.node(n)))
        }
    }
    private func postPicker(_ g:Chase,_ r:CGRect) {
        hits.removeAll();overlayStart=nil
        let top=CGRect(x:r.minX,y:r.minY,width:r.width,height:map.minY-r.minY)
        box(top,navy)
        label("도로 검문 "+String(g.posts.count)+"/3   ·   "+preciseWon(g.cost(Chase.postFee))+"   ·   18분   ·   지하철 제외",top,14,honey,true)
        for i in sites.indices {
            let p=point(i)
            let possible=postStart.map{g.roadLinks.contains(Corridor($0,i))} ?? true
            if possible || postStart==i {
                dot(p,navy,12);dot(p,postStart==i ? honey:.systemCyan,8)
                hits.append((disc(p,max(44,32*scale)),.node(i)))
                if (7..<20).contains(i) {hits.append((Facility.all[i-7].target(cityFrame),.node(i)))}
            }
        }
        let bottom=CGRect(x:r.minX,y:map.maxY,width:r.width,height:r.maxY-map.maxY)
        box(bottom,navy)
        let parts=bottom.divided(atDistance:90*scale,from:.maxXEdge)
        button("닫기",parts.slice,.postMode,.systemIndigo)
        label(postStart.map{sites[$0].name+" → 하늘색 도착점 선택 · 같은 점으로 초기화"} ?? g.message,parts.remainder,14,ivory,true)
    }
    private func tacticalStrip(_ g:Chase){
        guard g.liveRoads,!chapterHelp,!leaving,facilityIndex==nil,!pickingRide,actionAnchor==nil else{return}
        let s=scale
        var choices=[(String,Hit,UIColor)]()
        var title=""
        if !police,let train=g.platform {
            let area=CGRect(x:map.midX-170*s,y:point(g.thief.at).y>map.midY ? map.minY+3*s:map.maxY-47*s,width:340*s,height:44*s)
            box(area,navy)
            let parts=area.divided(atDistance:120*s,from:.maxXEdge)
            let countdown=train.seconds>3 ? "열차 도착 "+String(Int(ceil(train.seconds-3)))+"초":"출발 "+String(Int(ceil(train.seconds)))+"초"
            label(sites[train.to].name+"행 승강장 · "+countdown,parts.remainder,13,train.seconds>3 ? ivory:.systemMint,true)
            button("택시 "+preciseWon(Ride.taxi.fare),parts.slice,.chooseRide(.taxi),lagoon,13)
            return
        }
        let active=g.booking.flatMap{$0.cancelled ? nil:$0}
        if police {
            if let b=g.dispatchNote {
                title="배차 "+sites[b.from].name+" → "+sites[b.to].name+" · 미확인"
                if g.focus.progress==0 && g.focus.at==b.from {
                    choices.append((g.checkingTaxi ? "확인 중":"승차 확인 2초",.checkTaxi,lagoon))
                } else {choices.append(("현장 출동",.node(b.from),blue))}
            }
            if g.focus.progress==0 && g.focus.route.isEmpty && (showGates || g.pursuing || g.dispatchNote != nil || g.gates[g.selected] != nil) {
                let n=g.focus.at
                if title.isEmpty {title="형사 "+String(g.selected+1)+" · 한 방향 차단 3초"}
                for exit in g.exitsAt(n) {
                    let gate=g.gates[g.selected]
                    let chosen=gate?.to==exit
                    let left=Int(ceil((gate?.ready ?? 0)-g.roadClock))
                    let suffix=chosen ? (left>0 ? " "+String(left)+"초":" 해제"):""
                    choices.append((sites[exit].name+suffix,.gate(n,exit),chosen ? red:blue))
                }
            }
        } else if g.canReserve || active != nil {
            let n=g.targetStop
            title=sites[n].name+" · "+String(Int(ceil(g.taxiETA)))+"초"
            if let b=active {
                title+=" → "+sites[b.to].name+" · 🛵 우회 65만"
                choices.append(("취소",.cancelTaxi,red))
                for exit in g.exitsAt(n) where exit != b.to {
                    choices.append((sites[exit].name+" 🛵",.feint(n,exit),lagoon))
                }
            } else {
                title+=" · 택시 선금 30만"
                for exit in g.exitsAt(n) {choices.append((sites[exit].name,.bookTaxi(n,exit),lagoon))}
            }
        }
        guard !choices.isEmpty else{return}
        let w=min(map.width-12*s,CGFloat(choices.count*90+200)*s)
        let h=max(44,40*s)
        let y=point(g.junction).y>map.midY ? map.minY+3*s:map.maxY-h-3*s
        let bar=CGRect(x:map.midX-w/2,y:y,width:w,height:h)
        box(bar,navy)
        let tw=min(w*0.44,200*s)
        label(title,CGRect(x:bar.minX+3,y:y,width:tw-6,height:h),12,honey,true)
        let cw=(w-tw)/CGFloat(choices.count)
        for (i,c) in choices.enumerated(){
            button(c.0,CGRect(x:bar.minX+tw+CGFloat(i)*cw,y:y,width:cw,height:h),c.1,c.2,12)
        }
    }
    private func mapCast(_ g:Chase){
        for (_,gate) in g.gates where g.gateVisible(gate) {
            let start=point(gate.from),end=streetPoint(gate.from,gate.to,0.3)
            let ready=g.roadClock>=gate.ready
            line(start,end,ready ? red:honey,5)
            dot(end,navy,13)
            symbol(ready ? "nosign":"light.beacon.max.fill",end,19*scale,ready ? red:honey)
        }
        let foot=pos(g.thief)
        let boarding=g.backDoor ? 0:min(1,g.boarding/g.boardingTime)
        if let car=g.car,!police || g.carKnown {brokerVan(pos(car),boarding)}
        let size=min(60,41*scale)
        func pawnBase(_ p:CGPoint,_ tint:UIColor) {
            func base(_ y:CGFloat,_ w:CGFloat,_ color:UIColor) {
                color.setFill()
                UIBezierPath(ovalIn:CGRect(x:p.x-size*w/2,y:p.y+size*(y-0.1),width:size*w,height:size*0.2)).fill()
            }
            base(0.06,0.76,navy.withAlphaComponent(0.65))
            base(0.015,0.76,ivory)
            base(0.015,0.64,tint)
        }
        let units=g.cops.map{pos($0)}
        for (i,u) in g.cops.enumerated() {
            var p=units[i]
            let group=units.indices.filter{hypot(units[$0].x-p.x,units[$0].y-p.y)<size*0.58}
            let k=CGFloat(group.firstIndex(of:i) ?? 0)-CGFloat(group.count-1)/2
            p.x+=k*size*0.79
            let selected=police && i==g.selected
            if selected {ring(p,11,honey,3)}
            let facing=u.waypoints.first.map{point($0).x<p.x} ?? false
            pawnBase(p,blue)
            figure(p,size,cop:true,moving:u.progress>0,left:facing,index:i)
            rideBadge(u,p,size,true)
            let badge=CGPoint(x:p.x+size*0.31,y:p.y-size*0.83)
            dot(badge,navy,9);dot(badge,selected ? honey:blue,7.5)
            label(String(i+1),disc(badge,17*scale),11,selected ? navy:.white,true)
            if police {hits.append((disc(CGPoint(x:p.x,y:p.y-max(44,size)*0.5-1),max(44,size)),.actor(i)))}
            if i==g.selected && (g.contact>0 || (g.time<g.evadeUntil && g.time+3>g.evadeUntil)) {
                let mark=CGPoint(x:p.x,y:p.y-size-10*scale)
                dot(mark,navy,10);label(g.contact>0 ? "!":"?",disc(mark,20*scale),15,honey,true)
            }
        }
        if g.seesRunner {
            ring(foot,20+CGFloat(sin(now*7))*3,.systemRed,3)
            if g.pursuing,let nearest=units.min(by:{hypot($0.x-foot.x,$0.y-foot.y)<hypot($1.x-foot.x,$1.y-foot.y)}) {
                line(nearest,foot,.systemOrange,2)
            }
        }
        if !police || g.seesRunner {
            let close=units.contains{hypot($0.x-foot.x,$0.y-foot.y)<size*2.5}
            var p=foot
            if g.pursuing,let near=units.min(by:{abs($0.x-foot.x)+abs($0.y-foot.y)<abs($1.x-foot.x)+abs($1.y-foot.y)}),
               hypot(near.x-foot.x,near.y-foot.y)<size {
                let direction:CGFloat=near.x>=foot.x ? -1:1
                p.x=near.x+direction*size*1.12
                line(foot,p,honey,2)
            }
            if boarding>0 {p.x-=size*0.44*(1-boarding);p.y-=size*0.09*boarding}
            let facing=g.thief.waypoints.first.map{point($0).x<p.x} ?? false
            if boarding==0 {pawnBase(p,red)}
            figure(p,size*(1-boarding*0.74),cop:false,mask:g.hidden>g.time,moving:g.thief.progress>0 || boarding>0,fast:g.boost>g.time || g.burstSeconds>0 || close,left:facing,sweat:close)
            rideBadge(g.thief,p,size,false)
            if !police {hits.append((disc(CGPoint(x:p.x,y:p.y-max(44,size)*0.5-1),max(44,size)),.actions))}
        }
    }
}

private extension Ride {
    var icon:String {
        switch self {
        case .bicycle:return "bicycle"
        case .bus:return "bus.fill"
        case .subway:return "tram.fill"
        case .taxi:return "car.side.fill"
        case .motor,.policeBike:return "motorcycle.fill"
        case .patrol:return "car.fill"
        case .car:return "car.fill"
        }
    }
}
extension Board {
    private func rideIcon(_ mode:Ride,_ p:CGPoint,_ size:CGFloat,_ color:UIColor){
        if mode == .policeBike || mode == .motor {
            // Motorcycle wheels, tank, saddle and handlebars on iOS 17 as well.
            guard let ctx=UIGraphicsGetCurrentContext() else{return}
            ctx.saveGState();defer{ctx.restoreGState()}
            ctx.translateBy(x:p.x,y:p.y);ctx.scaleBy(x:size/30,y:size/30)
            color.setStroke();color.setFill();ctx.setLineWidth(2.3);ctx.setLineCap(.round)
            for x:CGFloat in [-10,10] {ctx.strokeEllipse(in:CGRect(x:x-4,y:0,width:8,height:8))}
            ctx.move(to:CGPoint(x:-10,y:4))
            for pt in [CGPoint(x:-5,y:-3),CGPoint(x:0,y:3),CGPoint(x:6,y:-6),CGPoint(x:10,y:4)] {ctx.addLine(to:pt)}
            ctx.move(to:CGPoint(x:6,y:-6));ctx.addLine(to:CGPoint(x:4,y:-9));ctx.addLine(to:CGPoint(x:1,y:-9))
            ctx.move(to:CGPoint(x:-12,y:-4));ctx.addLine(to:CGPoint(x:-4,y:-4));ctx.strokePath()
            ctx.fillEllipse(in:CGRect(x:-4,y:-7,width:10,height:7))
            if mode == .policeBike {ctx.setFillColor(UIColor.systemRed.cgColor);ctx.fillEllipse(in:CGRect(x:-12,y:-10,width:5,height:5))}
        } else {
            symbol(mode.icon,p,size,color)
            if mode == .patrol {
                let w=size*0.19
                for i in 0...1 {
                    (i==0 ? UIColor.systemRed:UIColor.systemCyan).setFill()
                    UIRectFill(CGRect(x:p.x+(CGFloat(i)-1)*w,y:p.y-size*0.51,width:w,height:w*0.65))
                }
            }
        }
    }
    private func rideBadge(_ u:Unit,_ p:CGPoint,_ height:CGFloat,_ cop:Bool){
        guard u.progress>0 else{return}
        let c=CGPoint(x:p.x-height*0.42,y:p.y-height*0.28)
        dot(c,navy,12)
        rideIcon(u.displayedRide(cop),c,17*scale,cop ? .systemCyan:honey)
    }
    private func rideControl(_ g:Chase,_ r:CGRect){
        let u=g.focus,mode=u.displayedRide(police)
        let active=u.progress>0
        box(r.insetBy(dx:2,dy:2),lagoon)
        rideIcon(mode,CGPoint(x:r.minX+18*scale,y:r.midY),23*scale,ivory)
        let text=r.insetBy(dx:3,dy:3).divided(atDistance:30*scale,from:.minXEdge).remainder
        let halves=text.divided(atDistance:text.height/2,from:.minYEdge)
        label(mode.rawValue+" ▾",halves.slice,12,ivory,true)
        let next=u.choice(police)
        let desc:String
        if active && next != mode {desc=next == .subway && mode == .bus ? "연계 버스":"다음 · "+next.rawValue}
        else if active && !police,let paid=u.legFare {desc=paid==0 ? "교통권 사용":"−"+preciseWon(paid)}
        else if active {desc="이동 중"}
        else {desc=police ? "무제한" : g.rivals.freeLegs>0 ? "교통권 적용" : preciseWon(mode.fare)}
        label(desc,halves.remainder,10,honey,true)
        hits.append((r,.rideMenu))
    }
    private func drawRides(_ g:Chase){
        let choices=g.rideChoices
        let s=min(scale,map.height/228)
        let columns=police ? 2:3
        let w=CGFloat(columns)*116*s,h=(police ? 146:220)*s
        let r=CGRect(x:map.midX-w/2,y:map.midY-h/2,width:w,height:h)
        hits.append((map,.dismissFacility))
        box(r,navy)
        let head=CGRect(x:r.minX+6*s,y:r.minY,width:w-50*s,height:37*s)
        label(police ? "형사 "+String(g.selected+1)+" · 무료 무제한":"한 구간 요금 · 잔액 "+preciseWon(g.balance),head,14,ivory,true)
        symbol("xmark.circle.fill",CGPoint(x:r.maxX-20*s,y:head.midY),22*s,ivory)
        for (i,mode) in choices.enumerated() {
            let x=r.minX+CGFloat(i%columns)*116*s,y=r.minY+(38+CGFloat(i/columns)*74)*s
            let tile=CGRect(x:x,y:y,width:116*s,height:74*s)
            let chosen=mode==g.focus.choice(police)
            let closed=mode.transit && g.districtClosed(at:g.time)
            let ticket = !police && g.rivals.freeLegs>0
            let poor = !police && !ticket && g.balance<mode.fare
            box(tile.insetBy(dx:3*s,dy:3*s),closed || poor ? .darkGray:chosen ? lagoon:UIColor(red:0.16,green:0.23,blue:0.36,alpha:1))
            rideIcon(mode,CGPoint(x:x+19*s,y:y+19*s),21*s,chosen ? honey:ivory)
            label(mode.rawValue,CGRect(x:x+32*s,y:y+6*s,width:77*s,height:24*s),13,ivory,true)
            let fee=police ? "무료":ticket ? "교통권 1장":preciseWon(mode.fare)
            label(closed ? "운행 종료":poor ? "잔액 부족":fee,CGRect(x:x+4*s,y:y+30*s,width:108*s,height:20*s),13,honey,true)
            let after=police || poor || closed ? mode.detail:"남음 "+preciseWon(g.balance-(ticket ? 0:mode.fare))
            label(after,CGRect(x:x+4*s,y:y+50*s,width:108*s,height:18*s),10,ivory)
            hits.append((tile,.chooseRide(mode)))
        }
        let hint=g.focus.progress>0 ? "지금 바꾸면 다음 구간부터 적용됩니다" : police ? "목적지를 눌러 출동하세요":"1·2·3호선 · 열차 간격 20초 · 승강장 3초 정차 · 그 외 버스"
        label(hint,CGRect(x:r.minX+6*s,y:r.maxY-32*s,width:w-12*s,height:29*s),11,ivory,true)
    }
}
