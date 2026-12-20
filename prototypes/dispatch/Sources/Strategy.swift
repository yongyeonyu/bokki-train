import Foundation

// Cheapest travel time between every pair, using the current network.
// Never use a hidden position or an unrevealed car to assign detectives.
struct TravelTable {
    let size=city.count
    var cost:[Double]
    init(_ g:Chase,_ cop:Bool){
        let n=city.count
        var d=Array(repeating:Double.infinity,count:n*n)
        for i in 0..<n {d[i*n+i]=0}
        for e in roads {
            let value=min(d[e.a*n+e.b],g.seconds(e,cop))
            d[e.a*n+e.b]=value;d[e.b*n+e.a]=value
        }
        for k in 0..<n where !exits.contains(k) {
            for i in 0..<n where d[i*n+k].isFinite {
                let first=d[i*n+k]
                for j in 0..<n {d[i*n+j]=min(d[i*n+j],first+d[k*n+j])}
            }
        }
        cost=d
    }
    func eta(_ a:Int,_ b:Int)->Double {cost[a*size+b]}
    func eta(_ u:Unit,_ n:Int)->Double {
        guard u.progress>0,let next=u.route.first else{return eta(u.at,n)}
        let forward=(1-u.progress)*u.duration+eta(next,n)
        return u.canReverse ? min(forward,u.progress*u.duration+eta(u.at,n)):forward
    }
}

extension Chase {
    static let adjacent:[[Int]]=city.indices.map{ n in
        Set(roads.compactMap{$0.next(n)}).sorted()
    }
    // Consider combinations of distinct assignments. A close pair can support an alley encounter.
    func coordinate(_ table:TravelTable) {
        // Insolvency broadcasts the stationary location. Always commit one responding unit.
        if broke {
            let closest=cops.indices.min{table.eta(cops[$0],last)<table.eta(cops[$1],last)}!
            for i in cops.indices {
                let around=Self.adjacent[last]
                let target=i==closest ? last:around[i%around.count]
                cops[i]=send(cops[i],target,true)
            }
            return
        }
        var weights=[Int:Double]()
        let age=max(0,time-reportTime)
        weights[last]=max(1,12-age)
        for n in Self.adjacent[last] {
            weights[n,default:0]+=4
            for m in Self.adjacent[n] where m != last {weights[m,default:0]+=min(3,age/3)}
        }
        if let n=rivals.token,table.eta(cops[0],n)<rivals.tokenEnds-time {weights[n,default:0]+=7}
        if let node=echoNode {weights[node,default:0]+=16}
        if let zone=phoneZone {
            weights[zone,default:0]+=20
            for n in Self.adjacent[zone] {weights[n,default:0]+=6}
        } else if !carKnown {
            // Only the last report and public map determine the ambush.
            for n in Self.booths where n != last {
                weights[n,default:0]+=max(0,10-table.eta(last,n)*0.65)
            }
        }
        if let fix=signal,fix.minute>=reportTime {
            let fraction=fix.point.progress
            weights[fix.point.at,default:0]+=12*(1-fraction)
            if let end=fix.point.route.first {weights[end,default:0]+=12*fraction}
        }
        if carKnown,let car {
            weights[car.at,default:0]+=car.progress==0 ? 6:1
            weights[car.route[0],default:0]+=8
        }
        let targets=Array(weights.keys.sorted{a,b in
            let x=weights[a]!,y=weights[b]!
            return x==y ? a<b:x>y
        }.prefix(6))
        var scores=[[Double]]()
        for unit in cops {
            scores.append(targets.map{n in
                let eta=table.eta(unit,n)
                return weights[n]! * 12/(eta+5) + (unit.goal==n ? 0.75:0)
            })
        }
        var best = -Double.infinity, plan=[Int](), chosen=[Int]()
        func visit(_ i:Int,_ used:Int,_ score:Double){
            if i==cops.count {
                evaluations+=1
                if score>best {best=score;plan=chosen}
                return
            }
            for j in targets.indices where used & (1<<j)==0 {
                let n=targets[j]
                let pair=chosen.contains{table.eta($0,n)<7} ? 0.7:0
                chosen.append(n)
                visit(i+1,used | (1<<j),score+scores[i][j]+pair)
                chosen.removeLast()
            }
        }
        visit(0,0,0)
        if plan.count != cops.count {dispatch();return}
        for i in cops.indices {cops[i]=send(cops[i],plan[i],true)}
    }

    // Evaluate non-repeating three-step routes against the visible patrols and five pickup windows.
    func routeRunner(_ policeTimes:TravelTable){
        guard !broke,thief.progress==0,boarding==0 else{return}
        let rides=TravelTable(self,false)
        let start=thief.at
        let firstStop=car==nil ? 0:Int((time-arrival)/11)
        let patrol=city.indices.map{ n in cops.map{policeTimes.eta($0,n)}.min() ?? 99 }
        var best = -Double.infinity, winner=[Int](), route=[Int](), destination:Int?
        func explore(_ n:Int,_ eta:Double,_ risk:Double){
            if car != nil {
                for j in firstStop..<(firstStop+5) {
                    let stop=station(j)
                    let opens=arrival+Double(j)*11
                    let remaining=rides.eta(n,stop)/max(0.25,tired)
                    let ready=max(time+eta+remaining,opens,rivals.bypass ? 0:blocked[stop] ?? 0)
                    evaluations+=1
                    guard ready+boardingTime+0.05<opens+7 else{continue}
                    let exposure=max(0,ready-time-patrol[stop])
                    let score=160-(ready-time)*1.35-risk-remaining-min(18,exposure)
                    if score>best {best=score;winner=route;destination=stop}
                }
            }
            if !route.isEmpty {
                evaluations+=1
                let prize=rivals.token==n && time+eta<rivals.tokenEnds ? 9.0:0
                let score=prize+min(15,patrol[n])-risk-eta*0.45+(Self.loop.contains(n) ? 3:0)
                if score>best {best=score;winner=route;destination=nil}
            }
            guard route.count<3 else{return}
            for m in Self.adjacent[n] where !exits.contains(m) && m != start && !route.contains(m) {
                let road=fastest(n,m,false)
                let t=eta+seconds(road,false)/(tired*(time+eta<boost ? 1.7:1))
                let pressure=max(0,6+min(t,10)-patrol[m])*1.5
                let fatigue=energy<2*t ? 5.0:0
                let expense=Double(route.count+1)>=Double(cash) ? 100.0:1.0
                let revisit=path.suffix(2).contains(m) ? 4.0:0
                route.append(m);explore(m,t,risk+pressure+fatigue+expense+revisit+roadRisk(road));route.removeLast()
            }
        }
        explore(start,0,0)
        // An empty winning route means wait at a stop or take the cheapest onward route.
        if winner.isEmpty,let n=destination {
            thief.route=Array(plan(start,n,cop:false).prefix(1))
        } else if let next=winner.first {thief.route=[next]}
        else {flee()}
    }
    func directBot(police side:Bool){
        guard !sleeping,alley==nil else{return}
        let table=TravelTable(self,true)
        if side {
            for unit in cops where unit.progress==0 {search(unit.at)}
            if affordable(2,true) && time>=adUntil {adUntil=time+20;debit(2,true);nextTip=min(nextTip,time+3);uses+=1}
            if night && support>0 && time>=lampUntil && !spent.contains(0) {equip(0,side:true)}
            else if support>=1 && teamEnergy(time)<55 && !spent.contains(1) {equip(1,side:true)}
            else if carKnown && support>=2 && !spent.contains(2) {equip(2,side:true)}
            botPost()
            coordinate(table)
        } else if !broke {
            botCall()
            botVehicle()
            if seekBooth(){return}
            if card != nil {return}
            if energy<42 && cash>4 && !spent.contains(3) {equip(3,side:false)}
            if energy<60 && cash>7 && !spent.contains(4) {equip(4,side:false)}
            if car != nil && cash>6 && !spent.contains(5) {equip(5,side:false)}
            if time>=hidden && maskWait==0 && cash>=7 && cops.contains(where:{roads.containsEdge($0.at,thief.at)}) {
                wearMask();debit(2,false);uses+=1;record("도둑 · 변장")
            } else if car != nil && time>=boost && cash>=6 && canBoost {
                boost=time+10;debit(3,false);uses+=1;record("도둑 · 가속")
            }
            routeRunner(table)
        }
    }
}

extension Chase {
    static let kit=[("야간 조명",1,"16분간 야간 발견 속도 회복"),
                    ("교대 지원",1,"20분간 근무조 체력 100%"),
                    ("차량 관제",2,"현재 공개된 브로커 차의 다음 승차 지점 12분 차단"),
                    ("에너지팩",2,"체력 35 회복"),
                    ("지구력 팩",2,"12분간 체력 소모 절반"),
                    ("승차 패스",3,"18분간 탑승 시간 1.5분 → 0.6분")]
    func equip(_ id:Int,side:Bool){
        guard expert,Self.kit.indices.contains(id),side==(id<3),!spent.contains(id),!sleeping,alley==nil else{return}
        let item=Self.kit[id]
        guard affordable(item.1,side) else {if side==police {message="잔액 부족"};return}
        switch id {
        case 0:lampUntil=time+16
        case 1:reliefUntil=time+20
        case 2:
            guard carKnown,let car,blocked[car.route[0]]==nil else{
                if side==police {message="차량 공개 후 비어 있는 정차지에 사용"}
                return
            }
            blocked[car.route[0]]=time+12
        case 3:energy=min(100,energy+35)
        case 4:
            staminaUntil=time+12
        default:passUntil=time+18
        }
        debit(item.1,side)
        spent.insert(id);uses+=1
        let text=item.0+" 사용"
        if side==police {message=text}
        record(text)
    }
    var boardingTime:Double {rivals.quick ? 0.3:(passUntil>time ? 0.6:1.5)+(rivals.inspection ? 2:0)}
    var storm:Bool {expert && time>=stormStart && time<stormStart+12}
    var stormStart:Double {Double(9+(origin*7+startMinute)%19)}
    var eventBanner:String {
        if storm {return "폭우 · 도로 +40%"}
        if time<disruption {return "열차 지연 +60%"}
        if time<festival {return "축제 · 제보 증가"}
        return ""
    }
    func challengeDecision(_ card:Incident)->Int {
        switch card {
        case .crossing:return police ? (support>1 && (carKnown || phoneZone != nil) ? 0:1):(cash>5 && car != nil ? 0:1)
        case .relay:return police ? (rivals.ambush || time<adUntil && !carKnown && phoneZone==nil ? 1:0):(cash<=6 || rivals.sideDoor ? 1:0)
        case .duel:return duelDecision()
        case .rail:return support>1 || (!police && cash>6) ? 0:1
        case .crowd:return police ? (support>0 ? 0:1):(cash>4 ? 0:1)
        case .aid:return (police ? teamEnergy(time)<70:energy<55) ? 0:1
        default:return 0
        }
    }
    func offerChallenge(){
        let schedule=stage == nil ? [11.0,26.0,39.0]:[9.0,14,20,31,42]
        guard challengeIndex<schedule.count,time>=schedule[challengeIndex] else{return}
        let order:[Incident]=[.rail,.crowd,.aid]
        let incident:Incident
        if stage != nil && challengeIndex==0 {incident = .crossing}
        else if stage != nil && challengeIndex==2 {incident = .relay}
        else {
            let index=stage == nil ? challengeIndex:(challengeIndex==1 ? 0:challengeIndex-2)
            incident=order[(index+eventOffset)%3]
        }
        challengeIndex+=1
        if incident == .rail {disruption=time+12}
        if incident == .crowd {festival=time+14;nextTip=min(nextTip,time+4)}
        card=incident
    }
}

extension Chase {
    func botVehicle(){
        if prepared && !vehicleTaken && thief.progress==0 && time>=4 && card==nil {vehicle()}
    }
    func botPost(){
        guard allowPosts,time>=4,affordable(Self.postFee,true),posts.count<Self.postLimit else{return}
        // Only use public clues, phone coverage and the publicly identified pickup.
        let target=carKnown ? car?.route.first:nil
        let area=target ?? echoNode ?? phoneZone ?? last
        guard target != nil || phoneZone != nil || time-reportTime<5 else{return}
        let options=Self.adjacent[area].map{Corridor(area,$0)}.filter{Self.streets.contains($0) && posts[$0]==nil}
        func score(_ link:Corridor)->Int {
            let other=link.a==area ? link.b:link.a
            let publicLead=phoneZone ?? last
            let towards=target != nil && other==publicLead ? 12:0
            let speed=fastest(area,other,true).kind>=3 ? 4:0
            return towards+speed+(Self.loop.contains(other) ? 3:0)+Self.adjacent[other].count
        }
        if let link=options.max(by:{score($0)<score($1)}) {placePost(link)}
    }
}

struct Mediator {
    static let free=2, limit=5
    var used=0, last = -Double.infinity
    var paid:Int {max(0,used-Self.free)}
    var remaining:Int {max(0,Self.free-used)}
    static let samples=256
    struct Tip {
        let time:Double, first:Plan, second:Plan, outlook:String
        var units:[Unit] {first.units}
        var directions:String {first.directions}
    }
    struct Plan {
        let name:String, units:[Unit], contact:Int, warning:String
        var directions:String {
            units.enumerated().map { i,u in
                (units.count>1 ? "\(i+1)번 ":"") + (u.route.isEmpty ? "대기":city[u.goal].name)
            }.joined(separator:"  ·  ")
        }
    }
    var tip:Tip?
}

extension Chase {
    var momentQ:String {
        if contact>0 {return "접촉"}
        if police {return carKnown ? "픽업":echoNode != nil ? "잔상":""}
        if car != nil {return "픽업"}
        if !thief.route.isEmpty && roadRisk(fastest(thief.at,thief.route[0],false))>=40 {return "검문"}
        if cops.filter({$0.at==thief.at || Self.adjacent[thief.at].contains($0.at)}).count>=2 {return "포위"}
        return ""
    }
    var briefingQ:String {
        if contact>0 {return police ? "접촉 중입니다. 지원 형사를 가까이 보내 포위하세요.":"접촉 중입니다. 가까운 형사를 피해 이동하거나 변장하세요."}
        if momentQ=="검문" {return "현재 길에 검문소가 있습니다. 다른 길을 확인하세요."}
        if momentQ=="포위" {return "주변에 형사가 두 명 이상입니다. 포위되기 전에 우회하세요."}
        if police {
            if broke {return "자금이 소진된 용의자에게 가장 가까운 형사를 보내세요."}
            if carKnown {return "픽업 차량이 확인됐습니다. 다음 정차지까지 나눠 막으세요."}
            if echoNode != nil {return "잔상은 변장하면 사라집니다. 인접 도로도 맡기세요."}
            if phoneZone != nil {return "휴대폰 신호는 구역 단서입니다. 진입로를 나눠 맡기세요."}
            return "마지막 제보는 \(city[last].name)입니다. 시간이 지날수록 주변도 살피세요."
        }
        if !hasPhone && !callMade {return atBooth ? "공중전화에서 브로커를 호출하세요. 위치가 노출되지 않습니다.":"브로커와 연락할 공중전화까지 경찰보다 먼저 가세요."}
        if car != nil {return "정차 시간과 경찰 도착 시간을 함께 보세요. 탑승할 시간도 필요합니다."}
        if thief.progress>0 {return "이동 중입니다. 도착하면 다음 경로를 계산할 수 있습니다."}
        return "경찰이 늦게 도착하는 길로 이동하세요. 검문과 이동비도 확인하세요."
    }
    // Preview with the same routing rules, leaving the live orders and clock intact.
    func previewQ()->Mediator.Tip? {
        guard let primary=candidateQ() else{return nil}
        return forecastQ(primary,police ? cops:[thief])
    }
    func candidateQ()->[Unit]? {
        guard outcome==nil,card==nil,alley==nil,!sleeping,!restMenu,!kitOpen,!phoneOpen,
              coach.used<Mediator.limit,time-coach.last>=1 else{return nil}
        let team=cops,runner=thief,work=evaluations,decision=nextDecision
        defer {cops=team;thief=runner;evaluations=work;nextDecision=decision}
        if police {
            coordinate(TravelTable(self,true))
            guard zip(cops,team).contains(where:{$0.waypoints != $1.waypoints}) else{return nil}
        } else {
            guard !broke,thief.progress==0,boarding==0,hasPhone || callMade || !atBooth else{return nil}
            if !seekBooth(){routeRunner(TravelTable(self,true))}
            guard thief.route != runner.route else{return nil}
        }
        return police ? cops:[thief]
    }
    @discardableResult func requestQ(pay:()->Bool)->Bool {
        guard let tip=previewQ(),coach.remaining>0 || pay() else{return false}
        coach.used+=1;coach.last=time;coach.tip=tip
        return true
    }
    func explainQ(_ tip:Mediator.Tip)->String {
        let a=tip.first,b=tip.second
        if !a.warning.isEmpty {return "주의 · 추천 경로에 "+a.warning+" 위험이 있습니다. 직접 경로를 조정할 수 있습니다."}
        if a.name=="픽업 직행" {return "승부처 · 정차 시간 안에 탑승할 수 있는 경로를 우선했습니다."}
        if a.name=="길목 선점" {return "역전 기회 · 가장 가까운 형사가 다음 정차지를 선점합니다."}
        if !police && b.warning=="검문" {return "우회 기회 · 검문소가 있는 경로를 피했습니다."}
        if !police && a.contact>=65 {return "포위 주의 · 이동 전 변장이나 가속을 검토하세요."}
        if police {return "형사 간 거리를 고려해 여러 길목을 나눠 맡깁니다."}
        return "접근 위험과 이동비, 다음 세 구간의 경로를 함께 고려했습니다."
    }
    @discardableResult func applyQ(second:Bool=false)->Bool {
        guard let tip=coach.tip,tip.time==time,outcome==nil,alley==nil,card==nil else{return false}
        let plan=second ? tip.second:tip.first
        if police {cops=plan.units} else {thief=plan.units[0]}
        coach.tip=nil
        message="Q "+plan.name+" · "+plan.directions
        record(message)
        return true
    }
}
// The two orders face the same sampled opponents. No use of the game's random stream.
private struct QSampler {
    var state:UInt64
    mutating func draw(_ n:Int)->Int {
        state=state &* 6364136223846793005 &+ 1442695040888963407
        return Int(state>>32)%n
    }
}
extension Chase {
    // Each bit represents the closest junction at one minute of the forecast.
    private func qPath(_ units:[Unit])->[UInt32] {
        var path=Array(repeating:UInt32(0),count:10)
        for u in units {
            var from=u.at,t=0.0,i=0
            for (k,to) in u.waypoints.enumerated() {
                let duration:Double
                if k==0 && u.progress>0 {
                    duration=u.duration*(u.returning ? u.progress:1-u.progress)
                } else {
                    duration=seconds(fastest(from,to,police,at:time+t),police,at:time+t)
                }
                let normal=police ? duration:duration/tired
                let dt=police ? normal:normal-min(normal/1.7,max(0,boost-time-t))*0.7
                while i<10 && Double(i+1)<t+dt {
                    let node=Double(i+1)<t+dt/2 ? from:to
                    path[i] |= 1<<node;i+=1
                }
                t+=dt;from=to
                if i==10 {break}
            }
            while i<10 {path[i] |= 1<<from;i+=1}
        }
        return path
    }

    private func forecastQ(_ primary:[Unit],_ current:[Unit])->Mediator.Tip {
        let table=TravelTable(self,true)
        let lead=echoNode ?? phoneZone ?? last
        let pickup=(police ? carKnown:true) ? car:nil
        let aim=pickup?.route.first ?? lead
        var alternative=primary
        var title=police ? "길목 선점":"우회"
        var rendezvous=false
        if police {
            let closest=cops.indices.min{table.eta(cops[$0],aim)<table.eta(cops[$1],aim)}!
            if let other=primary.firstIndex(where:{$0.goal==aim}),other != closest {
                alternative[other]=send(cops[other],primary[closest].goal,true)
            }
            alternative[closest]=send(cops[closest],aim,true)
        } else if let guide=guidance(),pickup != nil {
            alternative[0].route=guide.route
            title="픽업 직행";rendezvous=true
        } else if hasPhone || callMade {
            let options=Self.adjacent[thief.at].filter{!exits.contains($0) && $0 != primary[0].route.first}
            func safety(_ n:Int)->Double {
                let road=fastest(thief.at,n,false)
                return (cops.map{table.eta($0,n)}.min() ?? 0)-seconds(road,false)-roadRisk(road)
            }
            if let n=options.max(by:{safety($0)<safety($1)}) {alternative[0].route=[n]}
        }
        func same(_ a:[Unit],_ b:[Unit])->Bool {a.map{$0.waypoints}==b.map{$0.waypoints}}
        if same(primary,alternative) || same(current,alternative) {
            alternative=current;title="현재 유지";rendezvous=false
        }

        // Only public sightings, visible patrol positions and the disclosed car enter this model.
        // Unknown vehicle speed is sampled around the public road time.
        let moving=police ? [lead]:cops.map{u in
            u.progress>0.5 ? u.route.first ?? u.at:u.at
        }
        let choices=city.indices.map{n -> [(Int,Double)] in
            let neighbors=Self.adjacent[n].filter{!exits.contains($0)}
            var list=[(Int,Double)]()
            for m in neighbors {
                let dt=seconds(fastest(n,m,true),true)
                let bias=(!police || pickup != nil) && table.eta(m,aim)<table.eta(n,aim)
                for _ in 0..<(bias ? 5:1) {list.append((m,dt))}
            }
            return list
        }
        let paths=[qPath(primary),qPath(alternative)]
        var hits=[0,0],counts=Array(repeating:0,count:city.count)
        var rng=QSampler(state:UInt64(lead+1)*173+UInt64(Int(time*30)))
        let stale=police && echoNode==nil && phoneZone==nil ? min(10,max(0,time-reportTime)):0
        var trial=Array(repeating:UInt32(0),count:10)
        for _ in 0..<Mediator.samples {
            for i in 0..<10 {trial[i]=0}
            for start in moving {
                var n=start,t = -stale,i=0
                while i<10 {
                    let edges=choices[n]
                    let wait=edges.isEmpty || (police && broke) || rng.draw(100)<(n==aim ? 35:10)
                    let (m,base)=wait ? (n,2.0):edges[rng.draw(edges.count)]
                    let dt=base*Double(75+rng.draw(61))/100
                    while i<10 && Double(i+1)<=t+dt {
                        let node=Double(i+1)<t+dt/2 ? n:m
                        trial[i] |= 1<<node;i+=1
                    }
                    t+=dt;n=m
                }
            }
            var mask=trial[9]
            while mask != 0 {counts[mask.trailingZeroBitCount]+=1;mask &= mask-1}
            for j in 0...1 {
                for i in 0..<10 where paths[j][i] & trial[i] != 0 {hits[j]+=1;break}
            }
        }
        let top=counts.indices.filter{counts[$0]>0}.sorted{
            counts[$0]==counts[$1] ? $0<$1:counts[$0]>counts[$1]
        }.prefix(3)
        func pct(_ n:Int)->Int {Int((100*Double(n)/Double(Mediator.samples)).rounded())}
        let outlook=top.map{city[$0].name+" "+String(pct(counts[$0]))+"%"}.joined(separator:"  ·  ")
        func hazard(_ units:[Unit])->String {
            guard !police else{return ""}
            var from=thief.at,warning=""
            for n in units[0].route {
                let risk=roadRisk(fastest(from,n,false))
                if risk>=40 {return "검문"}
                if risk>0 {warning="CCTV"}
                from=n
            }
            if !units[0].route.isEmpty && units[0].route.count>=cash {return "잔액 부족"}
            return warning
        }
        let a=Mediator.Plan(name:police ? "분산 수사":"경로 탐색",units:primary,contact:pct(hits[0]),warning:hazard(primary))
        let b=Mediator.Plan(name:title,units:alternative,contact:pct(hits[1]),warning:hazard(alternative))
        let swap:Bool
        if title=="현재 유지" {swap=false}
        else if police {swap=carKnown && b.contact>a.contact+6}
        else {swap=b.warning.isEmpty && (rendezvous && b.contact<=a.contact+12 || a.warning=="검문")}
        return .init(time:time,first:swap ? b:a,second:swap ? a:b,outlook:outlook)
    }
}
