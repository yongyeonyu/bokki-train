import Foundation
import CoreGraphics
#if os(iOS)
import UIKit
#endif

struct Facility:Decodable {
    let kind:String,name:String
    let x:CGFloat,y:CGFloat,dx:CGFloat,dy:CGFloat
    static let all:[Facility] = {
        #if os(iOS)
        let data=NSDataAsset(name:"Facilities")!.data
        #else
        let url=URL(fileURLWithPath:#filePath).deletingLastPathComponent().appendingPathComponent("Assets.xcassets/Facilities.dataset/list.json")
        let data=try! Data(contentsOf:url)
        #endif
        let list=try! JSONDecoder().decode([Facility].self,from:data)
        precondition(Set(list.map{$0.kind})==Set(kinds) && list.count==kinds.count)
        return kinds.map{key in list.first{$0.kind==key}!}
    }()
    // Stable IDs for old replays and for the 13 shop entrances.
    static let kinds=["편의점","카페","식당","은행","병원","경찰서","모텔","찜질방","PC방","주유소","지하철역","전통시장","백화점"]
    var node:Int {7+Self.kinds.firstIndex(of:kind)!}
    var entrance:CGPoint {CGPoint(x:250+(x+dx)/2,y:350+(y+dy+92)/2)}
}


struct Place {
    let name:String, x:Double, y:Double
    init(_ name:String,_ x:Double,_ y:Double){self.name=name; self.x=x; self.y=y}
}
let city:[Place] = [
    .init("대구경찰청",26,15), .init("칠곡",13,4), .init("매천",12,28), .init("북구청",31,34),
    .init("엑스코",48,9), .init("복현",52,27), .init("공항",67,14), .init("포항 방면",91,5),
    .init("왜관 방면",5,49), .init("서대구",18,45), .init("대구역",42,44), .init("동대구역",59,42),
    .init("동촌",74,31), .init("반야월",84,46), .init("하양·경산",95,32),
    .init("성서",8,69), .init("두류",23,63), .init("반월당",37,62), .init("범어",51,60),
    .init("수성구청",65,59), .init("만촌",76,66), .init("사월",92,69),
    .init("상인",19,87), .init("앞산",36,84), .init("수성못",54,81), .init("범물",70,88),
    .init("청도 방면",89,91), .init("현풍 방면",5,92)]
let exits = [7,8,14,26,27]
// A post covers both directions of a street corridor, never the train.
struct Corridor:Hashable,Codable {
    let a:Int,b:Int
    init(_ x:Int,_ y:Int){a=min(x,y);b=max(x,y)}
    var name:String {let places=b>=city.count ? JungGu.sites:city;return places[a].name+"–"+places[b].name}
    func touches(_ n:Int)->Bool {a==n || b==n}
}
struct Road {
    var corridor:Corridor {Corridor(a,b)}
    let a:Int,b:Int,kind:Int
    func next(_ n:Int)->Int? {n == a ? b : n == b ? a : nil}
}
let labels = ["일반도로·택시","버스","지하철","신천대로","앞산순환로","경부고속","대구포항"]
let roads:[Road] = {
    var list=[Road]()
    func line(_ k:Int,_ nodes:Int...) {
        for (a,b) in zip(nodes,nodes.dropFirst()){list.append(Road(a:a,b:b,kind:k))}
    }
    line(0,16,9); line(0,1,0,3,10); line(0,2,9,15); line(0,4,5,11,19,24)
    line(0,6,12,13); line(0,16,23,17); line(0,18,24); line(0,20,25,26)
    line(1,0,4,6); line(1,9,3,5,12); line(1,15,22,27)
    line(1,11,18); line(1,19,20,13); line(1,21,26)
    line(2,1,2,3,17,24,25); line(2,22,16,17,10,11,12,13,14)
    line(2,15,16); line(2,17,18,19); line(2,20,21)
    line(3,4,10,18); line(4,22,23,24); line(5,8,9,2,0,5,6,13); line(6,12,7)
    return list
}()
struct CaseFile {
    let name:String,mode:String,seconds:Double,loot:Int
    init(_ n:String,_ m:String,_ s:Double,_ l:Int){name=n;mode=m;seconds=s;loot=l}
}
let cases:[CaseFile] = [
    .init("소매치기","도보",10,3),.init("자전거 절도","자전거",9,4),
    .init("상가 절도","버스",9,5),.init("가방 도난","지하철",8,6),
    .init("차량 절도","승용차",8,7),.init("금은방 절도","택시",8,8),
    .init("미술품 도난","승용차",7,9),.init("은행 강도","승용차",7,10),
    .init("현금 수송차 탈취","승합차",6.5,12),.init("조폐소 침입","스포츠카",6,14)]
// Prices are in the same thousand-won units as Chase.balance.
enum Ride:String,Codable,CaseIterable {
    case bicycle="자전거", motor="오토바이", taxi="택시", bus="버스", subway="지하철", car="자동차"
    case patrol="순찰차", policeBike="경찰 오토바이"
    static let policeChoices:[Ride]=[.patrol,.policeBike]
    static let thiefChoices:[Ride]=[.bicycle,.motor,.taxi,.bus,.subway,.car]
    var fare:Int {
        switch self {
        case .bicycle:return 100
        case .bus:return 200
        case .subway:return 300
        case .motor:return 650
        case .taxi:return 1000
        case .car:return 1400
        case .patrol,.policeBike:return 0
        }
    }
    var transit:Bool {self == .subway || self == .bus}
    var kind:Int {self == .subway ? 2:self == .bus ? 1:0}
    var detail:String {
        switch self {
        case .bicycle:return "느림 · 정체 없음"
        case .motor,.policeBike:return "골목·정체에 강함"
        case .taxi:return "일반 속도"
        case .bus:return "저렴 · 정체 영향"
        case .subway:return "역에서만 유턴"
        case .patrol,.car:return "큰길에 강함"
        }
    }
    func factor(_ road:Road,jam:Bool)->Double {
        let alley=road.b>=7
        let traffic=jam ? 1.35:1.0
        switch self {
        case .bicycle:return alley ? 1.14:1.52
        case .policeBike,.motor:return alley ? 0.76:1.08
        case .bus:return 1.24*traffic
        case .subway:return 0.69
        case .taxi:return traffic
        case .car:return (alley ? 1.12:0.82)*traffic
        case .patrol:return traffic
        }
    }
}
struct Unit:Codable {
    var preferredRide:Ride? = nil
    var legRide:Ride? = nil
    var legFare:Int? = nil
    func choice(_ cop:Bool)->Ride {preferredRide ?? (cop ? .patrol:.taxi)}
    func displayedRide(_ cop:Bool)->Ride {progress>0 ? legRide ?? choice(cop):choice(cop)}
    var at:Int, route=[Int](), progress=0.0, duration=0.0
    // Keep the segment endpoints fixed when reversing so positions and sightings stay continuous.
    var legKind=0, originalKind=0, returning=false
    var canReverse:Bool {progress>0 && legKind != 2 && legKind != 5 && legKind != 6}
    var waypoints:[Int] {returning ? [at]+Array(route.dropFirst()):route}
    var goal:Int {waypoints.last ?? at}
    var turnHint:String {
        guard progress>0,let n=route.first else{return ""}
        if canReverse {return "즉시 유턴"}
        if legRide == .subway {return "다음 역 · "+JungGu.sites[n].name}
        return (legKind==2 ? "다음 역 · ":"다음 IC · ")+city[n].name
    }
}
struct Trace {let place:Int, time:Double, mode:String}
// Chapter IDs and the simplified transit overlay are local to this board.
enum JungGu {
    // Projected metres, north up. Both pathfinding and the renderer use the same polylines.
    struct Segment:Decodable {
        let a:Int,b:Int,points:[CGPoint]
        var length:Double {
            zip(points,points.dropFirst()).reduce(0){$0+hypot($1.0.x-$1.1.x,$1.0.y-$1.1.y)}
        }
    }
    struct District:Decodable {
        var nodes:[CGPoint],segments:[Segment]
        let parks:[[CGPoint]],local:[[CGPoint]],main:[[CGPoint]],rail:[[CGPoint]],blocks:[[CGPoint]]
    }
    // District schematic coordinates, street access and neighbourhood.
    static let downtown:[(name:String,x:Int,y:Int,access:Int,zone:Int)]=[
        ("달성공원역",365,630,1,1),("서문시장역",365,1030,5,5),("청라언덕역",365,1620,5,5),
        ("남산역",590,1840,22,5),("명덕역",1170,1850,6,6),("중앙로역",1460,1030,3,3),("경대병원역",2410,1620,4,4),
        ("달성공원",170,765,20,1),("서문시장",185,1200,21,5),("경상감영공원",1030,750,0,0),
        ("2·28기념중앙공원",1820,1160,3,3),("국채보상운동기념공원",2430,970,4,4),
        ("방천시장",2600,1760,26,4),("김광석길",2660,1880,32,4),("약령시",990,1450,3,3),
        ("계산성당",725,1470,5,5),("대구근대역사관",850,660,29,0),("대구제일교회",620,1150,5,5),
        ("교동시장",1680,560,2,2),("삼덕동",2110,1390,4,4),("대신동",180,1480,28,5),
        ("대봉동",2110,1850,26,4),("남산동",870,1740,23,6)
    ]
    static let railLines=[[25,6,24],[22,6,26],[20,21,22,23,24]]
    static let stations=Array(Set(railLines.flatMap{$0})).sorted()
    static let metro=Set(railLines.flatMap{route in zip(route,route.dropFirst()).map{Corridor($0,$1)}})
    static let district:District = {
        #if os(iOS)
        let url=Bundle.main.url(forResource:"JungGu",withExtension:"json")!
        #else
        let url=URL(fileURLWithPath:#filePath).deletingLastPathComponent().appendingPathComponent("JungGu.json")
        #endif
        do {
            var d=try JSONDecoder().decode(District.self,from:Data(contentsOf:url))
            precondition(d.nodes.count==7)
            d.nodes += Facility.all.map{$0.entrance}
            // Stylised driveway bends in the same coordinates as the illustrated map.
            func connect(_ a:Int,_ b:Int,_ via:[(Int,Int)]) {
                let bends=via.map{CGPoint(x:250+CGFloat($0.0)/2,y:350+CGFloat($0.1)/2)}
                d.segments.append(Segment(a:a,b:b,points:[d.nodes[a]]+bends+[d.nodes[b]]))
            }
            connect(0,7,[(2170,1310),(2190,1450)])
            connect(3,8,[(2380,2060),(3000,2010),(3070,1847)])
            connect(5,9,[(812,1900)])
            connect(3,10,[(1910,2010),(1480,1980)])
            connect(4,11,[(4370,2010),(4300,2800)])
            connect(0,12,[(1620,1250)])
            connect(2,13,[(3280,850),(3320,1162)])
            connect(6,14,[(1710,2630),(1630,3090)])
            connect(3,15,[(2280,1930)])
            connect(4,16,[(4450,1520),(4440,1100)])
            connect(6,17,[(2100,2720),(2250,2900)])
            connect(1,18,[(2780,560),(3120,540)])
            connect(6,19,[(1630,2410)])
            d.nodes += downtown.map{CGPoint(x:$0.x,y:$0.y)}
            var links=Set(d.segments.map{Corridor($0.a,$0.b)})
            func road(_ a:Int,_ b:Int){
                let c=Corridor(a,b)
                guard links.insert(c).inserted else{return}
                d.segments.append(Segment(a:c.a,b:c.b,points:[d.nodes[c.a],d.nodes[c.b]]))
            }
            for (i,place) in downtown.enumerated(){road(place.access,i+20)}
            for route in railLines {for (a,b) in zip(route,route.dropFirst()){road(a,b)}}
            road(0,25);road(2,25)
            return d
        }
        catch {preconditionFailure("Missing or invalid district map: \(error)")}
    }()
    static let sites:[Place] = {
        let names=["대구중부경찰서","태평로","교동","동성로","동인동","옥분이네","반월당"]+Facility.kinds+downtown.map{$0.name}
        return zip(names,district.nodes).map{Place($0.0,$0.1.x,$0.1.y)}
    }()
    static let route=[1,2,4,3,6,5]
    static let paths=district.segments.map{ Road(a:$0.a,b:$0.b,kind:0) }
    static let lengths=Dictionary(uniqueKeysWithValues:district.segments.map{(Corridor($0.a,$0.b),$0.length)})
    static let lines=Dictionary(uniqueKeysWithValues:district.segments.map{(Corridor($0.a,$0.b),$0.points)})
    static func street(_ from:Int,_ to:Int)->[CGPoint] {
        guard let points=lines[Corridor(from,to)] else{return [district.nodes[from],district.nodes[to]]}
        return from<to ? points:Array(points.reversed())
    }
    static let recordKey="junggu.chapter1.records.v1"
    static func game(police:Bool,seed:Int?=nil)->Chase {
        Chase(police:police,level:5,count:2,start:2,seed:seed,startMinute:5*60+24,chapter:true)
    }
}

final class Chase {
    let chapter:Bool
    var sites:[Place] {chapter ? JungGu.sites:city}
    var paths:[Road] {chapter ? JungGu.paths:roads}
    var pickupRoute:[Int] {chapter ? JungGu.route:Self.loop}
    private(set) var videoPoint:Int?
    private(set) var videoDelivered=false
    struct FilmLead {
        let from:Int, to:Int, options:[Int]
        func bearing(_ n:Int)->Int {
            let a=JungGu.sites[from], b=JungGu.sites[n]
            return (Int((atan2(b.y-a.y,b.x-a.x)*4 / .pi).rounded())+8)%8
        }
        var direction:String {["동","남동","남","남서","서","북서","북","북동"][bearing(to)]}
        func arrow(_ n:Int)->String {["→","↘","↓","↙","←","↖","↑","↗"][bearing(n)]}
    }
    private(set) var filmLead:FilmLead?
    private(set) var choiceMade=false
    private(set) var stakeout:Int?
    private(set) var backupReady=false
    private(set) var backDoor=false, keyTaken=false
    var caseOpen:Bool {chapter && videoDelivered && !choiceMade && time<arrival && (police ? filmLead != nil : !broke)}
    func snapshotDirection(){
        let from:Int, to:Int
        if let next=thief.route.first,thief.progress>0 {
            from=thief.returning ? next:thief.at
            to=thief.returning ? thief.at:next
        } else if let prev=path.dropLast().last, path.last==thief.at {
            from=prev;to=thief.at
        } else {return}
        let frame=FilmLead(from:from,to:to,options:[])
        let neighbors=paths.compactMap{$0.next(from)}.filter{$0<7}
        guard let other=neighbors.first(where:{frame.bearing($0) != frame.bearing(to)}) else{return}
        filmLead=FilmLead(from:from,to:to,options:[to,other].sorted())
    }
    func chooseCase(_ n:Int){
        guard caseOpen else{return}
        if police {
            guard let lead=filmLead,lead.options.contains(n) else{return}
            order(n)
            if n==lead.to {
                stakeout=n
                message=sites[n].name+" 잠복 승인 · 도착하면 지원팀 대기"
            } else {message="방향 불일치 · 지원 없이 "+sites[n].name+" 출동"}
        } else {
            guard n==0 || n==1 else{return}
            backDoor=n==1
            if let goal=guidance()?.node {order(goal)}
            message=backDoor ? "차량 취소 · 반월당에서 열쇠를 받으세요":"차량 유지 · 노란 원으로 이동하세요"
        }
        choiceMade=true
        record("Q · "+message)
    }
    var doorHint:String {
        if !keyTaken {return time<52 ? "06:16부터 반월당에서 열쇠 수령":"반월당에서 열쇠 수령"}
        if blocked[5] != nil {return "옥분이네 뒷문 봉쇄 중"}
        if time<arrival {return arrivalClock+" 개방 · 옥분이네로 이동"}
        return "옥분이네 뒷문 · "+String(Int(ceil(doorWait-boarding)))+"분 대기"
    }
    func tryDoor(_ dt:Double) {
        guard !broke,thief.progress==0 else {boarding=0;return}
        if !keyTaken && thief.at==6 && thief.progress==0 && time>=52 {
            keyTaken=true
            clue(6,"뒷문 열쇠 수령",time,seen:true)
            message="열쇠 수령 노출 · 옥분이네 뒷문으로!"
            record(message)
        }
        guard readyToLeave,!broke,keyTaken,thief.at==5,thief.progress==0,time>=arrival,blocked[5]==nil,contact==0 else {boarding=0;return}
        if boarding==0 {clue(5,"뒷문 개방",time,seen:true)}
        boarding+=dt
        if boarding>=doorWait {record("옥분이네 뒷문 탈출");finish(false)}
    }
    var visited=Set<Int>()
    var readyFacilities:[Int] {rewardedStops.filter{(7..<20).contains($0) && !visited.contains($0)}.sorted()}
    var watchUntil=0.0,adviceUntil=0.0
    var recovered=false,doorDeal=false
    var doorWait:Double {doorDeal ? 1:3}
    var chapterHint:String {
        if !readyToLeave && !police && !broke {return prepHint}
        if backDoor && !police && !broke {return doorHint}
        if backupReady {return "잠복팀 배치 완료 · 다음 추격에 즉시 합류합니다. 이제 이동하셔도 됩니다."}
        if let stakeout {return sites[stakeout].name+"에 도착하면 다음 추격에 지원팀이 합류합니다."}
        if broke {return police ? "도주비 소진 · 제보 위치로 출동":"도주비 소진 · 이동 불가"}
        if police {
            if lostSight {return "변장으로 제보가 끊겼어요. 마지막 목격지를 수색하세요."}
            if carKnown,let car {return "한 명은 "+sites[car.route[0]].name+"에서 다음 정차를 막으세요."}
            if time<9 {return "1번은 교동, 2번은 동성로로 보내 보세요."}
            return "두 형사를 나눠 보내세요. 한 명이 3분 지킨 길목에서 만나면 즉시 지원이 옵니다."
        }
        if let guide=guidance() {
            return sites[guide.node].name+" 노란 원에서 정차한 차를 1.5분 기다리세요."
        }
        return "경찰과 거리를 두세요. 첫 정차는 "+sites[station(0)].name+"입니다."
    }

    // All city deadlines and segment durations are in simulated minutes.
    // A call is an observation, never a reference to the moving suspect or their planned route.
    struct Call:Codable {
        let point:Unit, minute:Double, option:Int
        var place:String {place(in:city)}
        func place(in city:[Place])->String {
            guard point.progress>0,let end=point.route.first else{return city[point.at].name}
            return city[point.at].name+"–"+city[end].name+" 구간 "+String(Int(point.progress*100))+"%"
        }
        var nearest:Int {point.progress>0.5 ? point.route.first ?? point.at:point.at}
    }
    static let help=[
        ("픽업 요청","도착 시간과 요금을 듣고 선택 · 즉시 도착 불가"),
        ("골목 안내","다음 골목에 출구 추가 · 도둑이 먼저 출발"),
        ("치료 요청","4시간 동안 휴식 회복량 2배 · 이동 중에도 회복")
    ]
    static let booths:Set<Int>=[1,4,6,9,11,13,16,19,22,25]
    static let fees=[1,2,2]
    private(set) var hasPhone=true
    var allowDiscard=true
    var confirmDiscard=false
    var phoneZone:Int? {
        guard hasPhone else{return nil}
        return thief.progress>0.5 ? thief.route.first ?? thief.at:thief.at
    }
    func discardPhone(){
        guard let zone=phoneZone,allowDiscard,card==nil,!sleeping,!broke,alley==nil,outcome==nil else{return}
        hasPhone=false
        confirmDiscard=false;phoneOpen=false
        clue(zone,"휴대폰 신호 끊김",time)
        message=police ? "신호 소실 · 인근 ☎ 확인":"휴대폰 폐기 · ☎에서만 연락 가능"
        nextBot=time;nextPlan=time
        record(message)
    }
    var atBooth:Bool {thief.progress==0 && Self.booths.contains(thief.at)}
    var allowCalls=true,phoneOpen=false,shortcut=false,therapyUntil=0.0
    var staminaUntil=0.0
    var call:Call?,lastPhone:Call?
    var incomingOffered=false,privateCalls=0
    var signal:Call? {guard let c=lastPhone,time-c.minute<12 else{return nil};return c}
    var canCall:Bool {allowCalls && (hasPhone || atBooth) && (call==nil || !callMade) && !sleeping && !broke && !restMenu && !kitOpen && alley==nil && card==nil && outcome==nil}
    func available(_ option:Int)->Bool {
        guard canCall,Self.help.indices.contains(option),affordable(Self.fees[option],false,broker:true) else{return false}
        if option==0 {return !callMade || (call==nil && arrival-time>=6 && cash>4)}
        return call==nil && (option != 2 || energy<100)
    }
    var rivals=RivalState()
    let duelRolls:[Int]
    var phoneRoll=0
    var quotes=[(minutes:Int,fee:Int)]()
    var quoteSource=""
    func options(_ event:Incident)->[(String,Int)] {
        if event == .aid {return [("회복 · 경찰 교대 지원 12분 / 도둑 체력 +25",0),("기동 · 경찰 수사비 +\(preciseWon(grantValue(2))) / 도둑 6분 가속",0)]}
        if event == .office {return [("수사비 +\(preciseWon(grantValue(3)))",0),("전광판 수배 20분",0)]}
        if event == .crossing {
            return police ? [("우선 신호 8분 · 도로 이동 시간 30% 단축",1),("현장 무전 · 2분 내 다음 제보 예정",0)] :
                [("급행 · 도로 2구간 이동 시간 35% 단축",1),("인파에 숨기 · 6분 변장",0)]
        }
        if event == .relay {
            return police ? [("다음 골목에 지원 형사 즉시 합류",0),("지금부터 15분간 전광판 수배",0)] :
                [("다음 골목에 옆문 개방",0),("이동비 3구간 면제",0)]
        }
        if event == .duel {return (0...1).map{(rivals.match.lanes[$0]+" · "+rivals.match.reward(police,$0),0)}}
        guard event == .phone else{return event.options}
        return quotes.map{ ("\($0.minutes)분 후 도착",$0.fee) }+[(callMade ? "기존 예약 유지":"예약하지 않기",0)]
    }
    func pickupOffers(){
        let r=phoneRoll+(callMade ? 73:0)+minutes
        let limit=callMade ? Int(ceil(arrival-time)):32+r%7
        let fast=min(limit-2,callMade ? 4+r%4:8+r%6)
        let standard=min(limit-1,fast+(callMade ? 3+r/7%4:10+r/7%7))
        quotes=[(fast,5+r/13%4),(standard,2+r/5%3)]
        if !callMade {quotes.append((limit,1))}
        if police {bookPickup(botPickup)} else {card = .phone}
    }
    var botPickup:Int {
        let wanted=energy<45 || contact>0 || callMade ? 0:1
        return (wanted..<quotes.count).first{balance>cost(quotes[$0].fee,broker:true)+3000} ?? quotes.firstIndex{affordable($0.fee,false,broker:true)} ?? quotes.count
    }
    func bookPickup(_ i:Int){
        guard quotes.indices.contains(i),affordable(quotes[i].fee,false,broker:true) else{return}
        let q=quotes[i]
        debit(q.fee,false,broker:true)
        if callMade {call=pendingPickup}
        arrival=time+Double(q.minutes)
        callMade=true
        message=police ? "수사 진행 중":"픽업 확정 · \(q.minutes)분 후 도착"
        record("브로커 픽업 · \(q.minutes)분 후 · −\(preciseWon(cost(q.fee,broker:true)))")
    }
    var pendingPickup:Call?
    private func connectBroker(_ option:Int){
        var snapshot=thief
        snapshot.route=snapshot.progress>0 ? Array(snapshot.route.prefix(1)):[]
        let fix=Call(point:snapshot,minute:time,option:option)
        if option==0 {pendingPickup=fix}
        if option>0 {call=fix}
        let who=option<0 ? "브로커 수신":Self.help[option].0
        if option>=0 && atBooth {
            privateCalls+=1
            quoteSource="공중전화 · 위치 비공개"
            if !police {message=who+" · 위치 비공개"}
        } else {
            lastPhone=fix
            nextBot=time;nextPlan=time
            clue(fix.nearest,"통화 위치",time)
            quoteSource=(option<0 ? "브로커 수신":"휴대폰 발신")+" · 위치 공개됨"
            message=police ? "통화 위치 · "+fix.place(in:sites) : who+" · 위치 공개"
        }
        record(who+" / "+quoteSource)
        if option<=0 {pickupOffers()}
    }
    func askAlly(_ option:Int){
        guard available(option) else{return}
        phoneOpen=false
        if option>0 {debit(Self.fees[option],false,broker:true)}
        connectBroker(option)
        if option==1 {shortcut=true}
        if option==2 {therapyUntil=time+240}
    }
    var runnerSpeed:Double {time<boost ? 1.7:1}
    func botCall(){
        if hasPhone && allowDiscard && allowCalls && (atBooth || call != nil || (time>=8 && callMade && cops.contains{$0.at==thief.at})) {
            discardPhone()
        }
        guard canCall else{return}
        if !callMade {
            if atBooth || incomingOffered {askAlly(0)}
            return
        }
        guard time>=8 else{return}
        let near=cops.contains{$0.at==thief.at || paths.containsEdge($0.at,thief.at)}
        if energy<78 && contact==0 && (atBooth || !near) {askAlly(2)}
        else if contact>0 || near {askAlly(1)}
        else if energy<58 {askAlly(2)}
        else if time>=10 && arrival-time>=10 && cash>=10 {askAlly(0)}
    }
    // The rival always carries both tactics. A reserve adds funds and unlocks both for this round.
    enum Plan:String,CaseIterable {case mobility="기동",alley="골목"}
    static let advance=10
    private(set) var planChoice:Plan?
    private(set) var funded=false
    private(set) var escapePass=false
    // Nil preserves the original arena rules and historical scores.
    private(set) var stage:Int?
    var cityEvents=0,supportChange=0
    var market=Market()
    static let ranks=["입문","연습","표준","숙련","극한"]
    static let reviewIntervals=[6.0,5.3,4.7,4.25,4.0]
    func setStage(_ n:Int) {
        guard time==0,planChoice==nil,(1...5).contains(n) else{return}
        stage=n;expert = !chapter
    }
    func startOperation(_ plan:Plan){
        guard planChoice==nil,time==0 else{return}
        planChoice=plan
        // Light loot includes transit tickets. The same rule applies to the AI runner.
        if stage != nil && file.loot<=6 {rivals.freeLegs=3}
        if police {cash+=Self.advance} else {support+=1}
        record("작전 · "+plan.rawValue)
    }
    var canFund:Bool {(chapter ? time==0:planChoice != nil) && !funded && !broke && outcome==nil}
    func activateReserve(){
        guard canFund else{return}
        funded=true
        if police {support+=Self.advance} else {cash+=Self.advance;escapePass=(stage==nil)}
        message=police ? "비상금 · 수사비 +\(won(Self.advance))":"비상금 · 도주비 +\(won(Self.advance))"
        record(message)
    }
    var escapeMoney:Int {max(0,balance-(funded && !police ? Self.advance*1000:0))}
    func tacticalPower(_ side:Bool,_ plan:Plan)->Double {
        guard let planChoice else{return 0}
        if let stage {
            let rank=stage-1
            // The two roles share win targets but use different movement and pursuit rules.
            if side != police {
                return (side ? [0.315,0.455,0.595,0.81,1.28]:[0.468,0.676,1.20,1.36,2.85])[rank]
            }
            let assist=(side ? [0.52,0.13,0.0,0.0,0.0]:[1.34,0.73,0.52,0.09,0.0])[rank]
            let base=side ? (plan == .mobility ? 0.27:0.55):(plan == .mobility ? 0.8:0.85)
            let ordinary=assist+(planChoice==plan ? base:0)
            guard funded else{return ordinary}
            let full=(side ? 2.1:[1.35,1.35,1.35,1.50,1.35][rank])+assist*0.7
            let fraction=(side ? [0.35,0.40,0.46,0.42,0.74]:[0.99,0.67,0.88,0.99,0.94])[rank]
            return ordinary+(full-ordinary)*fraction
        }
        if side != police {return side ? 0.65:1}
        if funded {return side ? 2.1:1.35}
        guard planChoice==plan else{return 0}
        if side {return plan == .mobility ? 0.27:0.55}
        return plan == .mobility ? 0.8:0.85
    }
    var expert=false, evaluations=0, uses=0, kitOpen=false
    var spent=Set<Int>(), lampUntil=0.0, reliefUntil=0.0, passUntil=0.0
    var nextBot=0.0, challengeIndex=0, disruption=0.0, festival=0.0
    var eventOffset=0
    let startMinute:Int, shifts:Int
    func recoveryGain(_ start:Double,_ end:Double)->Double {
        (end-start+max(0,min(therapyUntil,end)-start))*100/480
    }
    var energy=100.0, sleepLeft=0.0, sleepLength=8, restMenu=false
    var bed:Int?, compulsory=false, alarmAt=Double.infinity, interrupted=false
    var plate=false,vehicleTaken=false
    var prepared:Bool {["승용차","승합차","스포츠카"].contains(file.mode)}
    static let streets=Set(roads.filter{$0.kind != 2}.map(\.corridor))
    static let cameras:Set<Corridor>=[
        Corridor(1,0),Corridor(2,9),Corridor(4,10),Corridor(6,13),Corridor(5,11),
        Corridor(16,9),Corridor(11,19),Corridor(20,13),Corridor(22,23),Corridor(18,24)
    ]
    static let postFee=1,postLimit=3
    static let postMinutes=18.0
    var posts=[Corridor:Double]()
    var lastCamera:Call?
    var cameraFix:Call? {guard let fix=lastCamera,time-fix.minute<6 else{return nil};return fix}
    var cameraHits=0,postHits=0,postsBuilt=0
    var allowPosts=true,allowCar=true
    @discardableResult func placePost(_ link:Corridor)->Bool {
        guard (allowPosts || liveRoads),roadLinks.contains(link),outcome==nil,alley==nil else{return false}
        var error:String?
        if posts[link] != nil {error="이미 검문 중입니다"}
        else if posts.count>=Self.postLimit {error="검문소 3곳 운영 중"}
        else if !affordable(Self.postFee,true) {error="수사비 부족"}
        if let error {if police {message=error};return false}
        debit(Self.postFee,true)
        posts[link]=time+Self.postMinutes
        postsBuilt+=1
        message=sites[link.a].name+"–"+sites[link.b].name+" 검문 시작 · 18분"
        record(message)
        return true
    }
    func roadRisk(_ road:Road)->Double {
        guard transport(road,at:time) != 2 else{return 0}
        if posts[road.corridor] != nil && !(liveRoads && rideOn(road,thief.choice(false)) == .subway) {return 40}
        return plate && Self.cameras.contains(road.corridor) ? 5:0
    }
    func checkCrossing(_ before:Unit){
        guard let end=before.route.first,thief.legKind != 2 else{return}
        let progress=thief.at==end ? 1:thief.progress
        guard (before.progress<0.5 && progress>=0.5) || (before.progress>0.5 && progress<=0.5) else{return}
        let link=Corridor(before.at,end)
        let destination=before.returning ? before.at:end
        if plate && Self.cameras.contains(link) {
            var point=before
            point.route=[end];point.progress=0.5
            lastCamera=Call(point:point,minute:time,option:-2)
            cameraHits+=1
            expose(8)
            clue(destination,"CCTV 번호판 · "+link.name,time)
            nextBot=time
            message="CCTV 포착 · "+link.name
        }
        if posts[link] != nil {
            postHits+=1
            let title="검문 적발 · "+sites[link.a].name+"–"+sites[link.b].name
            if liveRoads {
                checkUntil=roadClock+3
                clue(destination,title,time,seen:true)
                stopNotice=title+" · 3초 정차"
            }
            beginPursuit(true,title,destination)
            alley?.partner=24
        }
    }
    var pennies=0, sleepStartEnergy=0.0, slept=0.0
    var balance:Int {max(0,cash*1000-pennies)}
    var sleeping:Bool {sleepLeft>0}
    var tired:Double {energy<25 ? 0.7:1}
    var night:Bool {isNight(time)}
    var closed:Bool {chapter ? districtClosed(at:time):transitOff(time)}
    var stamp:String {
        let m=startMinute+minutes
        return String(format:"%d일차 %02d:%02d",m/1440+1,m/60%24,m%60)
    }
    func hour(_ t:Double)->Int {(startMinute+Int(t))/60%24}
    func isNight(_ t:Double)->Bool {hour(t)>=20 || hour(t)<6}
    func transitOff(_ t:Double)->Bool {hour(t)>=23 || hour(t)<6}
    var shiftLength:Int {1440/shifts}
    var shiftIndex:Int {(startMinute+minutes)/shiftLength%shifts+1}
    var untilChange:Int {shiftLength-(startMinute+minutes)%shiftLength}
    func teamEnergy(_ t:Double)->Double {
        if t<reliefUntil {return 100}
        let elapsed=(Double(startMinute)+t).truncatingRemainder(dividingBy:Double(shiftLength))
        return 100-elapsed/60*6.5
    }
    var salary:Int {shifts==3 ? 1:0}
    static let beds:[(name:String,cost:Int,risk:Int)]=[
        ("노숙",0,60),("PC방",1,48),("찜질방",2,36),
        ("모텔",6,24),("호텔",18,12),("차박",0,18)]
    func risk(_ index:Int)->Int {
        let base=Self.beds[index].risk
        return max(1,(hidden>time ? base/4:base)*(night ? 3:4)/4)
    }
    func vehicle(){
        guard allowCar,!sleeping,!broke,alley==nil else{return}
        guard thief.progress==0 else{if !police {message="지점 도착 후 차량 변경 가능"};return}
        if plate {
            plate=false
            message="차량 포기 · 번호판 감지 종료"
        } else if !vehicleTaken {
            vehicleTaken=true;plate=true
            if !prepared {expose(12)}
            message="차량 이용 · CCTV 구간 통과 시 위치 공개"
        } else {return}
        record(message)
    }
    func rest(_ index:Int,hours:Int,roll:Int?=nil){
        guard Self.beds.indices.contains(index),[2,4,8].contains(hours),!sleeping,!broke,
              thief.progress==0,alley==nil, index != 5 || plate, balance>Self.beds[index].cost else{return}
        payCash(Self.beds[index].cost)
        restMenu=false;bed=index;sleepLeft=Double(hours*60);sleepStartEnergy=energy;slept=0
        interrupted=false;boarding=0;thief.route=[]
        alarmAt=(roll ?? Int.random(in:0..<100))<risk(index) ? time+min(45,sleepLeft/2):.infinity
        message=Self.beds[index].name+" · 수면 중"
        record(message)
    }
    func wake(_ alarm:Bool=false){
        guard sleeping else{return}
        if compulsory && energy<25 && !alarm {return}
        sleepLeft=0;bed=nil;compulsory=false;alarmAt = .infinity
        nextTip=time+tipInterval;nextDecision=time;interrupted=alarm
        message=alarm ? "신고로 수면 중단 · 위치 노출":"기상 · 체력 "+String(Int(energy))+"%"
        record(message)
    }
    func updateClock(_ dt:Double){
        let oldNight=night,oldShift=shiftIndex,oldService=closed
        time+=dt
        if oldNight != night {nextTip=time+tipInterval}
        if !chapter && (oldService != closed || oldNight != night) {
            for i in cops.indices {cops[i]=send(cops[i],cops[i].goal,true)}
            thief=send(thief,thief.goal,false)
            message=closed ? "막차 종료 · 택시 대체":night ? "야간 · 시야 감소":"첫차 운행 · 주간 수사"
        }
        if oldShift != shiftIndex {message="근무 교대 · "+String(shiftIndex)+"조 투입"}
        if chapter {return}
        if time>=Double(month*43200){payroll()}
        if time>=meal && !broke {meal+=480;expense(min(balance,1000),false);cash-=1;insolvent()}
        if broke {sleepLeft=0;restMenu=false;return}
        if sleeping {
            slept+=dt;sleepLeft=max(0.000001,sleepLeft-dt)
            energy=min(100,sleepStartEnergy+recoveryGain(time-slept,time))
            if time>=alarmAt {
                expose(15);clue(thief.at,"숙소 신고",time,seen:true);wake(true)
            } else if sleepLeft<=0.00001 {wake()}
        } else {
            let strain=alley != nil ? 3.0 : thief.progress>0 ? 1.9 : 0.55
            let treated=max(0,min(therapyUntil,time)-(time-dt))
            let healing=treated*200/480
            let active=alley==nil && thief.progress==0 ? dt-treated:dt
            energy=min(100,max(0,energy+healing-active*strain*(time<staminaUntil ? 0.5:1)))
        }
        if energy<=0 && !sleeping && thief.progress==0 && alley==nil {
            compulsory=true
            if police {rest(balance>6 ? 3:0,hours:8)} else {restMenu=true}
        }
    }
    let police:Bool, file:CaseFile, origin:Int
    var coach = Mediator()
    var cops:[Unit], thief:Unit, selected=0, time=0.0, cash:Int, support=2
    var traces=[Trace](), checked=Set<Int>(), last:Int, reportTime=0.0
    var blocked=[Int:Double](), hidden=0.0, boost=0.0
    var outcome:String?, message="", news="", nextPlan=0.0, nextTip=12.0
    var month=1, nextCount:Int, meal=480.0, broke=false
    static func allowance(_ count:Int)->Int {10-count*2}
    func payroll(){
        month+=1
        if nextCount<cops.count {cops.removeLast(cops.count-nextCount)}
        while cops.count<nextCount {cops.append(Unit(at:0))}
        selected=min(selected,cops.count-1)
        expense((cops.count*2+salary)*1000,true)
        support+=Self.allowance(cops.count)-salary
        message="본부 +\(won(10)) · 급여 −"+won(cops.count*2+salary)+" · 식비는 급여에 포함"
    }
    func insolvent(){
        guard cash<=0 && !broke else{return}
        cash=0;broke=true;hidden=0;boost=0
        thief=Unit(at:thief.at);boarding=0
        clue(thief.at,"도주비 소진 · 이동 불가",time)
        message=police ? "마지막 제보 지점으로 출동하세요":"이동 불가 · 검거 대기"
        if !police {dispatch()}
    }
    static let loop=[9,3,10,11,19,18,24,23,16]
    var arrival=32.0, gross=0, identity=5
    var card:Incident?, callMade=false, extraUsed=false, witness=false, briefing=false
    var captured=false
    var film=[ReplayFrame]()
    var minutes:Int {Int(time+0.00000001)}
    var profile:String {
        let facts=["복면","성인 · 175cm","회색 상의",file.mode+" 확인","얼굴 확인","신원 특정"]
        return facts.prefix(1+identity/20).joined(separator:" · ")
    }
    func expose(_ amount:Int){
        identity=min(100,identity+amount)
        nextTip=min(nextTip,time+tipInterval)
    }
    var tipInterval:Double {
        if chapter && police {return time<adUntil ? 3:5}
        return (time<adUntil || time<festival ? 3 : Double(12-identity/10))*(night ? 2:1)}

    func offer(){
        guard !chapter,!broke, outcome==nil, card==nil else{return}
        if hasPhone && !callMade && !incomingOffered && (time>=Double(5+phoneRoll%6) || contact>0 && time>=3) {
            incomingOffered=true
            if police {connectBroker(-1)} else {card = .ring}
            return
        }
        offerShowdown();if card != nil {return}
        if expert {offerChallenge();if card != nil {return}}
        if police {
            if !witness && time>=7 {witness=true;card = .witness}
            else if !briefing && time>=23 {briefing=true;card = .office}
        } else {
            if !extraUsed && (cash<=6 || time>=21) {card = .risk}
        }
    }
    func choose(_ i:Int,roll:Int?=nil){
        guard let event=card, options(event).indices.contains(i) else{return}
        let cost=options(event)[i].1
        if event == .duel {card=nil;resolveShowdown(i);return}
        if event == .ring {
            card=nil
            if i==0 {connectBroker(-1)} else {message="수신 거절 · ☎에서 픽업 예약 가능"}
            return
        }
        if event == .phone {
            guard affordable(cost,false,broker:true) else{return}
            card=nil
            if i<quotes.count {bookPickup(i)} else {message=callMade ? "기존 예약 유지":"픽업 미예약"}
            return
        }
        guard affordable(cost,police) else{return}
        debit(cost,police)
        card=nil
        defer {record(message)}
        switch event {
        case .crossing,.relay:
            cityEvents+=1
            if event == .crossing {
                if police {
                    if i==0 {rivals.greenUntil=max(time,rivals.greenUntil)+8}
                    else {nextTip=min(nextTip,time+2)}
                } else if i==0 {rivals.express+=2}
                else {disguise(6)}
            } else if police {
                if i==0 {rivals.ambush=true}
                else {adUntil=max(adUntil,time)+15;nextTip=min(nextTip,time+3)}
            } else if i==0 {rivals.sideDoor=true}
            else {rivals.freeLegs+=3}
            message="Q 판정 · "+options(event)[i].0
        case .rail:
            if i==0 {disruption=time+3;message="대체편 확보 · 3분 후 정상화"}
            else {message="12분간 지하철 지연"}
        case .crowd:
            if i==0 {
                if police {expose(15);clue(thief.at,"축제 목격",time,seen:true);message="축제 현장 확인"}
                else {hidden=max(hidden,time+10);message="10분간 시민 제보 차단"}
            } else {message="14분간 축제 인파 · 제보 증가"}
        case .aid:
            if police {
                if i==0 {reliefUntil=max(reliefUntil,time+12);message="12분간 교대 지원"}
                else {credit(2);message="예비 수사비 +\(preciseWon(grantValue(2)))"}
            } else if i==0 {energy=min(100,energy+25);message="간식 · 체력 +25"}
            else {boost=max(boost,time+6);message="6분간 가속"}
        case .duel,.phone,.ring:return
        case .risk:
            extraUsed=true
            if i==0 {
                if (roll ?? Int.random(in:0..<100))<60 {
                    let haul=max(0,min(Self.extraLoot,Self.lootCap-gross))
                    cash+=haul;gross+=haul;expose(15);message="추가 범행 성공 · 현금 +"+won(haul)
                } else {
                    expose(35);clue(thief.at,"추가 범행 목격",time,seen:true);message="추가 범행 실패 · 위치 노출"
                }
            } else if i==1 {
                cash+=2;boost=0;canBoost=false;message="장비 처분 · 현금 +\(won(2))"
            } else {message="기존 계획 유지"}
        case .witness:
            if i==0 {expose(30);clue(thief.at,"목격자 확인",time,seen:true);message="목격자 진술 확보"}
            else {expose(10);message="전화 진술 확보"}
        case .office:
            if i==0 {credit(3);message="본부 수사비 +\(preciseWon(grantValue(3)))"}
            else {adUntil=time+20;nextTip=time+2;message="본부 지원 · 20분간 전광판 수배"}
        }
    }
    var canBoost=true

    let startIndex:Int, direction:Int
    var car:Unit? {
        guard !backDoor,callMade,time>=arrival else{return nil}
        let elapsed=time-arrival
        let stop=Int(elapsed/11)
        let phase=elapsed.truncatingRemainder(dividingBy:11)
        return Unit(at:station(stop),route:[station(stop+1)],progress:max(0,(phase-7)/4))
    }
    func station(_ i:Int)->Int {
        let n=pickupRoute.count
        return pickupRoute[(startIndex+direction*(i%n)+n)%n]
    }
    var carKnown:Bool {!backDoor && callMade && time>=arrival+(rivals.identified || backupReady ? 0:8)}
    var nextDecision=0.0
    var path=[Int](), adUntil=0.0
    // One cash, support or wallet unit represents KRW 1,000,000. The maximum
    // location weight is 11 + 14 (case) + 10 (HQ) + 3 (inner city).
    static let lootCap=50,extraLoot=10
    static let firstCap=lootCap-extraLoot
    static func reward(_ n:Int,_ f:CaseFile)->Int {
        let p=city[n]
        let weight=11 + f.loot + (hypot(p.x-city[0].x,p.y-city[0].y)<34 ? 10 : 0) + (roads.contains{ $0.next(n).map(exits.contains) == true } ? 0 : 3)
        return min(firstCap,(weight*firstCap+19)/38)
    }
    init(police:Bool,level:Int,count:Int,start:Int,seed:Int?=nil,startMinute:Int=1180,shifts:Int=2,chapter:Bool=false){
        self.chapter=chapter
        let stops=chapter ? JungGu.route:Self.loop
        market.seed=seed.map{UInt64(1+$0+start*1024+startMinute*32768)} ?? UInt64.random(in:1...UInt64.max)
        self.startMinute=startMinute;self.shifts=shifts
        nextCount=count;support=Self.allowance(count)-(shifts==3 ? 1:0);self.police=police; file=cases[level]; origin=start; last=start
        cops=Array(repeating:Unit(at:0),count:count); thief=Unit(at:start)
        cash=chapter ? 18:Self.reward(start,cases[level]); gross=cash; let roll=seed.map{chapter ? $0%(stops.count*2):$0} ?? Int.random(in:0..<(stops.count*2))
        if let seed {
            var state=UInt64(seed+start*71+startMinute*111)
            duelRolls=(0..<4).map{ _ in
                state=state &* 6364136223846793005 &+ 1442695040888963407
                return Int((state>>32)%10000)
            }
        } else {duelRolls=(0..<4).map{_ in Int.random(in:0..<10000)}}
        phoneRoll=seed.map{($0*137+start*47+startMinute)%1000} ?? Int.random(in:0..<1000)
        eventOffset=(seed.map{($0*5+start)%3} ?? Int.random(in:0...2))
        startIndex=roll%stops.count;direction=roll<stops.count ? 1 : -1
        nextTip=chapter ? 16:tipInterval
        traces=[Trace(place:start,time:0,mode:file.mode)]; path=[start]
        news="신고 · "+sites[start].name+" / "+file.name+" · "+file.mode
        message=police ? "형사를 골라 현장이나 길목을 터치" : "☎ 공중전화는 위치 비공개 · 픽업 예약 필수"
        if chapter {
            rewardedStops.insert(police ? cops[0].at:thief.at)
            stage=3
            allowPosts=false;allowCar=false;allowCalls=false;hasPhone=false
            callMade=true;arrival=72;allowDiscard=false
            traces=[Trace(place:start,time:0,mode:"범행 신고")]
            news="교동 은장식 도난 · 도주 시작"
            message=chapterHint
        }
        record(news)
    }
    // One step is priced at entry. Congestion never changes a step already in progress.
    static let segmentTimes:[Double] = [6,6.5,4.8,3.9,4.1,2.7,3.2]
    func congested(_ road:Road, at clock:Double)->Bool {
        guard !isNight(clock),road.kind==0 || road.kind==1 else{return false}
        return (road.a*3+road.b+Int(clock/12))%4==0
    }
    func transport(_ road:Road,at clock:Double)->Int {
        transitOff(clock) && (road.kind==1 || road.kind==2) ? 0:road.kind
    }
    var rideChoices:[Ride] {police ? Ride.policeChoices:Ride.thiefChoices}
    func districtClosed(at t:Double)->Bool {
        let m=(startMinute+Int(t))%1440
        return m<320 || m>=1380
    }
    func rideOn(_ road:Road,_ ride:Ride)->Ride {
        ride == .subway && !JungGu.metro.contains(road.corridor) ? .bus:ride
    }
    // Quote only unpaid legs. A U-turn finishes the paid edge at its origin.
    func remainingFare(_ ride:Ride)->Int {
        guard chapter,!police else{return 0}
        return routeFare(thief,ride:ride)
    }
    func routeFare(_ u:Unit,ride:Ride)->Int {
        guard chapter,!police else{return 0}
        var node=u.progress>0 ? u.waypoints.first ?? u.at:u.at, tickets=rivals.freeLegs, total=0
        let route=ride==u.choice(false) ? Array(u.waypoints.dropFirst(u.progress>0 ? 1:0)):plan(node,u.goal,cop:false,ride:ride)
        for end in route {
            if tickets>0 {tickets-=1}
            else {total+=rideOn(fastest(node,end,false),ride).fare}
            node=end
        }
        return total
    }
    var rideWarning=""
    func chooseRide(_ mode:Ride) {
        guard chapter,rideChoices.contains(mode),outcome==nil,alley==nil else{return}
        if mode.transit && districtClosed(at:time) {rideWarning="운행 종료 · 05:20부터 이용 가능";return}
        if police {cops[selected].preferredRide=mode} else {thief.preferredRide=mode}
        rideWarning=""
        if !focus.route.isEmpty {
            let u=focus
            if u.progress==0 {order(u.goal)}
            else {
                // Keep the paid leg and direction. Replan only beyond the next stop.
                let next=u.returning ? u.at:u.route[0]
                let route=[u.route[0]]+plan(next,u.goal,cop:police,ride:mode)
                if police {cops[selected].route=route} else {thief.route=route}
            }
        }
    }
    func seconds(_ road:Road,_ cop:Bool,at clock:Double?=nil,ride:Ride?=nil)->Double {
        // Include a fixed departure cost so short alleys stay playable.
        if chapter,let metres=JungGu.lengths[road.corridor] {
            let mode=rideOn(road,ride ?? (cop == police ? focus.choice(cop):(cop ? .patrol:.taxi)))
            let delay=mode.factor(road,jam:congested(road,at:clock ?? time))
            let prep=road.b>=7 ? 0.4:1.5
            let multiplier=cop && (clock ?? time)<rivals.greenUntil ? 0.7:(!cop && mode != .subway && rivals.express>0 ? 0.65:1)
            return (prep+metres/(cop ? 172:148))*delay*multiplier
        }
        let base=baseSeconds(road,cop,at:clock)
        let road=transport(road,at:clock ?? time) != 2
        let factor = !road ? 1.0:cop ? ((clock ?? time)<rivals.greenUntil ? 0.70:1.0):(rivals.express>0 ? 0.65:1.0)
        return base*factor/(1+tacticalPower(cop,.mobility)*0.35)
    }
    private func baseSeconds(_ road:Road,_ cop:Bool,at clock:Double?=nil)->Double {
        let t=clock ?? time
        let k=transport(road,at:t)
        let traffic:Double=congested(road,at:t) ? 1.75 : (isNight(t) && k != 2 && k != 1 ? 0.78:1)
        let factor=traffic*(expert && t>=stormStart && t<stormStart+12 ? 1.4:1)
        if k==2 {return Self.segmentTimes[k]*(t<disruption ? 1.6:1)}
        if cop {return Self.segmentTimes[k]*factor*(1+max(0,60-teamEnergy(t))/180)}
        if plate {return Self.segmentTimes[k]*factor*0.85}
        if (transitOff(t) && (road.kind==1 || road.kind==2)) {return Self.segmentTimes[k]*factor}
        switch file.mode {
        case "도보","자전거":return file.seconds
        case "버스","지하철":return k==1 ? 6.5*factor : 10
        default:return Self.segmentTimes[k]*factor*file.seconds/6
        }
    }
    func link(_ a:Int,_ b:Int)->Road {
        self.paths.first{$0.next(a)==b}!
    }
    func fastest(_ a:Int,_ b:Int,_ cop:Bool,at clock:Double?=nil)->Road {
        self.paths.filter{$0.next(a)==b}.min{seconds($0,cop,at:clock)<seconds($1,cop,at:clock)}!
    }
    var focus:Unit {police ? cops[selected]:thief}
    var junction:Int {focus.progress>0 ? focus.waypoints[0] : focus.at}
    var reportLabel="범행 신고"
    // One unit of trail is one complete road, independent of speed or time scale.
    struct Echo:Codable {
        let a:Int,b:Int,progress:Double
        let sampledAt:Double? // Older replays have no timestamps.
        init(_ u:Unit,at time:Double){
            sampledAt=time
            a=u.at
            b=u.progress>0 ? u.route.first ?? u.at:u.at
            progress=u.progress
        }
        var nearest:Int {progress>0.5 ? b:a}
    }
    private var footsteps=[Echo]()
    private var stride=0.0
    private(set) var echoes=[Echo]()
    private(set) var echoLeft=0.0
    private(set) var lostSight=false
    private var visualReport=false
    // Live district exposure uses simulated minutes, so speed changes preserve distance.
    var exposureTier:Int {min(4,max(0,identity/25))}
    var trailLifetime:Double {[0,0.6,1.5,3,5][exposureTier]}
    private var exposureSteps=[Echo]()
    private var exposureStride=0.0
    var visibleTrail:[Echo] {
        guard chapter && liveRoads else{return echoes}
        guard exposureTier>0,time>=hidden else{return []}
        let limit=[0,2,5,9,14][exposureTier]
        return exposureSteps.suffix(limit).filter{time-($0.sampledAt ?? time)<trailLifetime}
    }
    var echoNode:Int? {
        if chapter && liveRoads && identity>=100 {return thief.progress>0.5 ? targetStop:thief.at}
        return visibleTrail.last?.nearest
    }
    private func clearExposure(){
        exposureSteps.removeAll(keepingCapacity:true);exposureStride=0
    }
    private func sampleExposure(){
        guard chapter,liveRoads,identity>=25,time>=hidden else{return}
        let e=Echo(thief,at:time)
        if let old=exposureSteps.last,old.a==e.a,old.b==e.b,old.progress==e.progress{return}
        exposureSteps.append(e)
        if exposureSteps.count>14 {exposureSteps.removeFirst()}
    }
    func sighting(){
        sampleExposure()
        echoes=Array(footsteps.suffix(5))+[Echo(thief,at:time)]
        echoLeft=2
        lostSight=false
        nextPlan=time
    }
    func followSteps(_ before:Unit){
        guard let end=before.route.first else{return}
        let destination=thief.at==end ? 1.0:thief.progress
        let distance=abs(destination-before.progress)
        guard distance>0 else{return}
        if chapter && liveRoads {
            exposureStride+=distance
            if exposureStride>=0.08 || thief.progress==0 {
                sampleExposure();exposureStride=0
            }
        }
        stride+=distance
        let moved=stride>=0.18 || thief.progress==0
        if moved {
            stride=0
            footsteps.append(Echo(thief,at:time))
            if footsteps.count>5 {footsteps.removeFirst()}
        }
        guard echoLeft>0 else{return}
        echoLeft=max(0,echoLeft-distance)
        if echoLeft<0.000001 {
            echoLeft=0;echoes.removeAll()
        } else if moved {
            echoes.append(Echo(thief,at:time))
            if echoes.count>7 {echoes.removeFirst()}
        }
    }
    private var maskReady=0.0
    var maskWait:Int {Int(ceil(max(0,maskReady-time)))}
    var cooling:Bool {time>=hidden && maskWait>0}
    func wearMask(){
        disguise(60)
        maskReady=time+90
    }
    func disguise(_ minutes:Double){
        hidden=max(hidden,time+minutes)
        if police {suggestion=nil}
        radar=nil;pendingFixes.removeAll();nextScan=time
        if chapter && !videoDelivered {videoPoint=nil;filmLead=nil}
        if visualReport || chapter {lostSight=true}
        echoLeft=0;echoes.removeAll();footsteps.removeAll();stride=0;clearExposure()
        recent.removeAll()
        nextPlan=time
        if police {news="변장으로 이동 잔상 소실"}
    }
    var recent=[Int:Double]()
    // Only public reports are available as police guidance.
    func guidance()->(node:Int, route:[Int])? {
        if police {
            if lostSight && phoneZone==nil && echoNode==nil {return nil}
            let target=echoNode ?? phoneZone ?? last
            return (target,send(focus,target,true).waypoints)
        }
        if !hasPhone && !callMade && !atBooth && !broke && !sleeping {
            let target=Self.booths.sorted().min{plan(thief.at,$0,cop:false).count<plan(thief.at,$1,cop:false).count}!
            return (target,send(thief,target,false).waypoints)
        }
        guard !broke,!sleeping,car != nil || chapter else{return nil}
        if chapter && !readyToLeave && !backDoor {
            if let n=[3,6,4,1,5].first(where:{$0 != thief.at && !crossed.contains($0)}) {
                return (n,send(thief,n,false).waypoints)
            }
        }
        if backDoor {
            let n=keyTaken ? 5:6
            return (n,send(thief,n,false).waypoints)
        }
        let index=max(0,Int((time-arrival)/11))
        for stop in index...index+pickupRoute.count {
            let n=station(stop)
            let end=arrival+Double(stop)*11+7
            let candidate=send(thief,n,false)
            let route=candidate.waypoints
            var clock=time, from=thief.at
            for (i,to) in route.enumerated() {
                let duration=i==0 && thief.progress>0 ? thief.duration*(candidate.returning ? thief.progress:1-thief.progress) : seconds(fastest(from,to,false,at:clock),false,at:clock)
                let normal=duration/tired
                clock+=normal-min(normal/1.7,max(0,boost-clock))*0.7
                from=to
            }
            let ready=max(clock,rivals.bypass ? 0:blocked[n] ?? 0,arrival+Double(stop)*11)
            if ready+max(0,boardingTime-(stop==index ? boarding:0))<=end {return (n,route)}
        }
        return nil
    }
    func plan(_ start:Int,_ dest:Int,cop:Bool,avoid:Set<Int>=[],ride:Ride?=nil)->[Int] {
        let railTrip=chapter && ride == .subway && !districtClosed(at:time) && JungGu.stations.contains(start) && JungGu.stations.contains(dest)
        var cost=[Int:Double](), paths=[start:[Int]()], done=Set<Int>()
        cost[start]=0
        while let n=cost.keys.filter({!done.contains($0)}).min(by:{cost[$0]! == cost[$1]! ? $0<$1 : cost[$0]!<cost[$1]!}){
            if n==dest{return paths[n]!}
            done.insert(n)
            for r in self.paths {
                if railTrip && !JungGu.metro.contains(r.corridor) {continue}
                guard let m=r.next(n), !avoid.contains(m), !done.contains(m), chapter || !exits.contains(m) || m==dest else{continue}
                let c=cost[n]!+seconds(r,cop,ride:ride)+(cop || n==start && m==dest ? 0:roadRisk(r))
                if c < cost[m,default:.infinity]{cost[m]=c; paths[m]=paths[n]!+[m]}
            }
        }
        return []
    }
    func send(_ u:Unit,_ dest:Int,_ cop:Bool,_ avoid:Set<Int>=[])->Unit {
        var v=u
        guard u.progress>0,let end=u.route.first else{
            v.route=plan(u.at,dest,cop:cop,avoid:avoid,ride:u.choice(cop))
            return v
        }
        let onward=plan(end,dest,cop:cop,avoid:avoid,ride:u.choice(cop))
        v.returning=false
        v.route=[end]+onward
        guard u.canReverse else{return v}
        let back=plan(u.at,dest,cop:cop,avoid:avoid,ride:u.choice(cop))
        func cost(_ from:Int,_ path:[Int])->Double {
            if from != dest && path.isEmpty {return .infinity}
            var sum=0.0, prev=from
            for n in path {sum+=seconds(fastest(prev,n,cop),cop,ride:u.choice(cop));prev=n}
            return sum
        }
        let viaStart=u.duration*u.progress+cost(u.at,back)
        let viaEnd=u.duration*(1-u.progress)+cost(end,onward)
        if dest==u.at || (dest != end && viaStart<viaEnd) {
            v.returning=true
            v.route=[end]+back
        }
        return v
    }
    var turnFee:Int {hidden>time ? 0:cost(2)}
    @discardableResult func disguisedTurn()->Bool {
        guard !police,!sleeping,!broke,outcome==nil else{return false}
        guard hasTurnRoute else{message="지금은 유턴할 수 없습니다";return false}
        guard !cooling else{message="변장 대기 · \(maskWait)분 남음";return false}
        let fee=turnFee
        guard availableCash>fee else{message="도주비 부족 · 일반 유턴은 무료입니다";return false}
        if fee>0 {debit(2,false);wearMask()}
        if let alley {alley.slipBack()} else {reverse()}
        message=fee>0 ? "변장 유턴 · 60분간 변장":"변장 유지 · 무료 유턴"
        record(message)
        return true
    }
    private var hasTurnRoute:Bool {
        if let alley {return alley.retreatTile != nil}
        return thief.canReverse && !thief.route.isEmpty
    }
    func reverse(){
        guard focus.canReverse, !sleeping || police, !broke || police else{return}
        order(focus.returning ? focus.route[0]:focus.at)
    }
    func order(_ n:Int){
        if !police && (broke || sleeping) {return}
        let old=focus
        let name=police ? "형사 "+String(selected+1):"도둑"
        if police {gates[selected]=nil;if inspector==selected {inspector=nil};cops[selected]=send(old,n,true)}
        else {thief=send(old,n,false)}
        let turned=old.returning != focus.returning
        message=name+(turned ? " 유턴":"")+" → "+sites[n].name
        if turned {record(message)}
        else if old.progress>0 && !old.canReverse {message=old.turnHint+" 경유 → "+sites[n].name}
    }
    func clue(_ n:Int,_ text:String,_ t:Double,seen:Bool=false){
        if t>=reportTime {
            if n != last && !lostSight {recent[last]=time+10}
            visualReport=seen;lostSight=false
            if seen {sighting()}
            last=n;reportTime=t;nextPlan=time;reportLabel=text
        }
        record(text+" · "+sites[n].name)
        news=text+" · "+sites[n].name+" (\(Int(t))분)"
    }
    func search(_ n:Int){
        if sleeping && n==thief.at && police {wake(true);clue(n,"수색 발견",time)}
        if let i=traces.indices.reversed().first(where:{traces[$0].place==n && !checked.contains($0)}){
            checked.insert(i);credit(1);expose(15)
            if rivals.interviews>0 {rivals.interviews-=1;credit(2);announce("탐문망 · 추가 수사비 +\(preciseWon(grantValue(2)))")}
            let t=traces[i];clue(n,"흔적 "+t.mode,t.time)
            if i+1<traces.count {clue(traces[i+1].place,"탐문 결과",traces[i+1].time)}
            if police {message="새 증거 확인 · 수사비 +\(preciseWon(grantValue(1)))"}
        } else if police {message="새 흔적 없음 · 다른 곳을 수색하세요"}
    }
    func use(_ action:Int){
        guard outcome==nil,police || !sleeping else{message="수면 중에는 사용할 수 없습니다";return}
        if police {
            let n=cops[selected].at
            if action==0 {
                guard cops[selected].progress==0 else{message="도착 후 현장에서 수색하세요";return}
                search(n);return
            }
            guard action != 1 else{return}
            let price=[0,2,3,1,2][action]
            guard affordable(price,true) else{message="수사비 부족 · 현장과 목격지를 수색하세요";return}
            if action==3 {
                guard time>=hidden else{message="변장으로 제보 없음 · 비용 유지";return}
                clue(thief.at,"전단 목격",time,seen:true); message="수배 전단 · 목격지 확인"
            } else if action==4 {
                guard time>=adUntil else{message="이미 전광판 수배 중입니다";return}
                adUntil=time+20; nextTip=min(time+3,nextTip);message="20분간 전광판 수배 · 3분마다 제보"
            } else {
                let gate=cops[selected].goal
                guard !chapter || pickupRoute.contains(gate) else{message="차량 정차지를 선택하세요";return}
                guard blocked[gate]==nil else{message="이미 통제 중입니다";return}
                blocked[gate]=time+18;message=sites[gate].name+" 18분 승차 차단"
            }
            debit(price,true)
            record(message)
        } else {
            let price=[2,3,1][action]
            guard availableCash>=cost(price) else{message="남은 돈이 부족합니다";return}
            switch action {
            case 0:
                guard hidden<=time else{message="이미 변장 중입니다";return}
                guard !cooling else{message="변장 대기 · \(maskWait)분 남음";return}
                wearMask();message="변장 · 잔상 삭제 · 60분간 시민 제보 차단"
            case 1:
                guard boost<=time else{message="이미 가속 중입니다";return}
                guard canBoost else{message="지금은 가속할 수 없습니다";return}
                boost=time+10;message="가속 · 10분간 이동 속도 1.7배"
            default:
                guard let i=traces.indices.last, !checked.contains(i) else{message="지울 흔적 없음";return}
                checked.insert(i);message=sites[traces[i].place].name+" 흔적 삭제"
            }
            debit(price,false);insolvent()
            record(message)
        }
    }
    // The dispatcher only sees the public report and its own units.
    func dispatch(){
        let area=echoNode ?? phoneZone ?? last
        if chapter {patrolPlan(area);return}
        let near=self.paths.compactMap{$0.next(area)}.filter{!chapter || $0<7}
        for i in cops.indices {
            if i==luredOfficer && time<lureUntil {continue}
            var dest=i==0 ? area : near[(i-1)%near.count]
            if !chapter && !hasPhone && i==1,let booth=near.first(where:Self.booths.contains) {dest=booth}
            if i==1 && carKnown,let car {dest=car.route[0]}
            if let fix=signal,fix.minute>=reportTime,area==fix.nearest,let end=fix.point.route.first,i<2 {
                dest=i==0 ? fix.nearest : (fix.nearest==end ? fix.point.at:end)
            }
            if keyTaken && i==1 {dest=5}
            cops[i]=send(cops[i],dest,true)
        }
    }
    func seekBooth()->Bool {
        guard !hasPhone,!callMade,!atBooth,thief.progress==0,!broke else{return false}
        let table=TravelTable(self,false)
        let policeTimes=TravelTable(self,true)
        func score(_ n:Int)->Double {
            let eta=table.eta(thief.at,n)
            let patrol=cops.map{policeTimes.eta($0,n)}.min() ?? 99
            return eta+max(0,eta+2-patrol)*0.8
        }
        let dest=Self.booths.sorted().min{score($0)<score($1)}!
        thief=send(thief,dest,false)
        return true
    }
    // Chapter AI chooses from public streets. Only the runner can see patrol positions.
    private var caches=Set<Int>()
    private var patrolKit=false
    private var intel=false
    private var usedBypass=false
    private var usedAmbush=false
    private var crossed=Set<Int>()
    var readyToLeave:Bool {!chapter || crossed.count>=2}
    var prepHint:String {"도주 준비 "+String(crossed.count)+"/2 · 서로 다른 지점 두 곳 방문"}
    var arrivalClock:String {
        let n=startMinute+Int(arrival)
        return String(format:"%02d:%02d",n/60,n%60)
    }
    private func prepare(_ n:Int){
        guard chapter,n != origin,!readyToLeave else{return}
        if crossed.insert(n).inserted && readyToLeave {
            record("도주 준비 완료")
            if !police {stopNotice="도주 준비 완료 · 차량이나 뒷문으로 탈출하세요"}
        }
    }
    private var difficulty:Int {stage ?? 3}
    private func runnerPlan(_ occupied:Set<Int>)->Bool {
        nextDecision=time+Double(7-difficulty)*0.45
        let n=thief.at
        if n>=7 && caches.insert(n).inserted {
            if n==17 {rivals.bypass=true}
            if n==7 {rivals.freeLegs+=3}
            if n==16 {rivals.express+=3}
            if n==18 {rivals.sideDoor=true}
            record("도주 준비 · "+sites[n].name)
        }
        if time>=8,n>=7,!usedBypass,let exit=Self.secretExits[n],!occupied.contains(exit),difficulty>=3 {
            usedBypass=true
            jump(to:exit)
            return true
        }
        if time>arrival-15 && readyToLeave {
            if difficulty<=2 && time<arrival-4 && timingProfile<0 {return true}
            if difficulty>=3 && time>=arrival && boost<=time && balance>cost(3)+3000 {
                boost=time+10;debit(3,false)
            }
            let current=max(0,Int((time-arrival)/11))
            for j in current...current+pickupRoute.count {
                let stop=station(j)
                let deadline=arrival+Double(j)*11+7
                if !rivals.bypass && (blocked[stop] ?? 0)>deadline-boardingTime {continue}
                let route=plan(n,stop,cop:false,avoid:occupied.subtracting([stop]))
                if n != stop && route.isEmpty {continue}
                var eta=time,from=n
                for dest in route {eta+=seconds(fastest(from,dest,false),false);from=dest}
                if eta+boardingTime>deadline {continue}
                if n==stop || !occupied.contains(stop) || time>=arrival || difficulty>=4 {
                    thief.route=route
                    return true
                }
            }
        }
        if time<arrival-20 && caches.isEmpty && path.count>1 {
            let choices=difficulty>=3 ? [17,18,16,7]:[7,16]
            let safe=choices.compactMap { target -> [Int]? in
                let route=plan(n,target,cop:false,avoid:occupied)
                return route.isEmpty ? nil:route
            }
            if let route=safe.min(by:{$0.count<$1.count}) {thief.route=route;return true}
        }
        if !readyToLeave && path.count>1 {
            let candidates=paths.compactMap{$0.next(n)}.filter{!crossed.contains($0) && $0 != origin}
            if let target=candidates.first {thief.route=[target];return true}
        }
        if time>arrival-15 && readyToLeave {
            // Keep moving toward the next open stop even if all safe routes are cut off.
            if let target=guidance()?.node {thief.route=plan(n,target,cop:false);return true}
        }
        return false
    }
    private func patrolPlan(_ area:Int){
        if broke {
            for i in cops.indices where cops[i].goal != last {cops[i]=send(cops[i],last,true)}
            return
        }
        let nearby=paths.compactMap{$0.next(area)}.filter{$0<7}
        for i in cops.indices {
            if i==luredOfficer && time<lureUntil {continue}
            let u=cops[i]
            if !patrolKit && u.at==12 && u.progress==0 && budget>=cost(1) {
                debit(1,true);rivals.ambush=true;patrolKit=true
                record("경찰서 지원팀 출동")
            }
            if !intel && u.at==15 && u.progress==0 && affordable(2,true) {
                debit(2,true);intel=true
                record("경찰 · PC방에서 첫 정차지 확인")
            }
            var dest=area
            if i>0 {
                if !patrolKit && time<15 {dest=12}
                else if keyTaken {dest=5}
                else if difficulty>=2 && !intel && time<47 {dest=15}
                else if intel && time>=arrival-12 && time<arrival+7 {dest=station(0)}
                else if carKnown,let car {dest=car.route.first ?? car.at}
                else if difficulty>=3 && recent.count>0 {
                    dest=nearby.first(where:{recent[$0]==nil}) ?? area
                } else {dest=nearby.first ?? area}
            }
            if i==2 {dest=keyTaken ? 6:(carKnown ? car?.at ?? area:area)}
            if u.goal != dest {cops[i]=send(u,dest,true)}
        }
        if difficulty>=3 && !usedAmbush && affordable(3,true) && time>=arrival-5 && (keyTaken || intel) {
            let gate=keyTaken ? 5:station(0)
            blocked[gate]=time+18;debit(3,true);usedAmbush=true
            record("경찰 · "+sites[gate].name+" 18분 통제")
        }
    }
    func flee(){
        if seekBooth(){return}
        nextDecision=time+1
        let occupied=Set(cops.map{$0.at})
        if chapter && runnerPlan(occupied) {return}
        if car != nil {
            let current=Int((time-arrival)/11)
            for j in current...current+pickupRoute.count {
                let n=station(j)
                let end=arrival+Double(j)*11+7
                if occupied.contains(n) || (!rivals.bypass && (blocked[n] ?? 0)>=end) {continue}
                let route=plan(thief.at,n,cop:false,avoid:occupied)
                if n != thief.at && route.isEmpty {continue}
                var eta=time,loc=thief.at
                for dest in route {
                    eta+=self.paths.filter{$0.next(loc)==dest}.map{seconds($0,false)}.min()!
                    loc=dest
                }
                if eta+boardingTime+0.1<end {thief.route=route;return}
            }
        }
        let choices=self.paths.compactMap{$0.next(thief.at)}.filter{!occupied.contains($0) && (chapter ? $0<7 || thief.at>=7 : !exits.contains($0))}
        func safety(_ n:Int)->Int {
            let danger=cops.filter{self.paths.containsEdge($0.at,n)}.count
            return -danger*4 - (path.suffix(3).contains(n) ? 2:0)
        }
        if chapter && path.count==1 {
            // Vary the first lead with the getaway route, not the player's orders.
            thief.route=[[1,3,4][startIndex%3]]
        } else if let n=choices.max(by:{safety($0)<safety($1)}){thief.route=[n]}
    }
    var boarding=0.0 {didSet {if boarding==0 {rivals.bypassInUse=false}}}
    func move(_ unit:Unit,_ dt:Double,_ cop:Bool)->Unit {
        var u=unit
        guard dt>0,let n=u.route.first else{return u}
        if u.progress==0 {
            let edge=fastest(u.at,n,cop)
            u.originalKind=edge.kind
            u.legKind=transport(edge,at:time)
            if chapter {
                let mode=rideOn(edge,u.choice(cop))
                if mode.transit && districtClosed(at:time) {
                    u.route=[];rideWarning="운행 종료 · 다른 이동 수단을 선택하세요";return u
                }
                if !cop {
                    u.legFare=rivals.freeLegs>0 ? 0:mode.fare
                    if rivals.freeLegs>0 {rivals.freeLegs-=1}
                    else {
                        guard balance>=mode.fare else {
                            u.route=[]
                            if !police {rideWarning="도주비 부족 · "+mode.rawValue+" "+preciseWon(mode.fare)+" 필요"}
                            return u
                        }
                        payCash(mode.fare);if !police {fares+=mode.fare}
                    }
                }
                u.legRide=mode;u.legKind=mode.kind;u.originalKind=mode.kind
            }
            u.duration=seconds(edge,cop,ride:u.choice(cop))
            if !cop && u.legKind != 2 && rivals.express>0 {rivals.express-=1}
        }
        if u.returning {
            u.progress-=dt/u.duration
            if u.progress<=0 {u.progress=0;u.returning=false;u.route.removeFirst()}
            return u
        }
        u.progress+=dt/u.duration
        if u.progress>=1 {u.at=u.route.removeFirst();u.progress=0}
        return u
    }
    func finish(_ caught:Bool){
        captured=caught
        outcome=caught ? "검거 성공 · "+sites[thief.at].name : sites[thief.at].name+" 탈출 · \(preciseWon(escapeMoney)) 확보"
    }
    static let secondsPerMinute=1.0
    var rate=1
    func cycleRate(){guard alley==nil else{return};rate=rate==8 ? 1:rate*2}
    var wallSecondsPerMinute:Double {
        guard chapter && alley==nil else{return Self.secondsPerMinute}
        return time<60 ? 5.6:(time<85 ? 2.8:1.25)
    }
    static let chapterStep=1.0/30
    private var chapterRemainder=0.0
    func advanceWallTime(_ seconds:Double){
        let chasing=tacticalClock
        let speed=chasing ? 1.0:Double(rate)
        if chapter {
            chapterRemainder+=seconds
            while outcome==nil {
                let cost=Self.chapterStep*wallSecondsPerMinute/(tacticalClock ? 1:Double(rate))
                guard chapterRemainder>=cost else{break}
                chapterRemainder-=cost
                tick(Self.chapterStep)
                // The remainder is wall time, so a change of rate cannot drop elapsed time.
            }
            return
        }
        let fast=sleeping && !chasing
        var remaining=fast ? seconds*60:seconds*speed/wallSecondsPerMinute
        while remaining>0 && outcome==nil && card==nil && !restMenu && !kitOpen && !phoneOpen && (chasing || fast==sleeping) && (alley != nil)==chasing {
            let step=min(remaining,fast ? min(0.25,sleepLeft):1.0/30)
            tick(step);remaining-=step
        }
    }
    // The interactive chapter uses continuous road pursuit. Legacy maze replays
    // and calibration fixtures can still run on their original rules.
    var liveRoads=false
    private(set) var pursuing=false, pressure=0.0, burstSeconds=0.0
    private var recoveryActive=false
    private(set) var expenses=0, fares=0
    var funds:Int {police ? budget:balance}
    var receipts:Int {funds+expenses}
    static let burstFee=500
    private func expense(_ amount:Int,_ cop:Bool){
        if chapter && police==cop {expenses+=max(0,amount)}
    }
    private func payCash(_ amount:Int){
        expense(amount,false)
        pennies+=amount
        cash-=pennies/1000;pennies%=1000
    }
    var burstAvailable:Bool {
        pursuing && !police && thief.progress>0 && !thief.displayedRide(false).transit &&
        burstSeconds<=0 && availableCash>=Self.burstFee && !broke
    }
    func pursuitAction(){
        guard pursuing,outcome==nil else{return}
        if police {order(intercept);return}
        guard burstAvailable else{return}
        payCash(Self.burstFee)
        burstSeconds=4
        record("긴급 가속 · −"+preciseWon(Self.burstFee))
    }
    private func endRoadChase(){
        pursuing=false;pressure=0;contact=0;burstSeconds=0;sealedRoad=false;lastVisibleExit=nil;lastVisibleOrigin=nil
        evadeUntil=time+2;nextPlan=time
        stopNotice=police ? "시야 이탈 · 마지막 제보를 확인하세요":"추격을 따돌렸습니다"
        record(stopNotice)
    }
    // Each direction has one departure every 20 seconds. Transfer stops share one node.
    static let runs=JungGu.railLines.map{$0 + $0.dropLast().reversed()}
    struct Train {
        let from:Int,to:Int,phase:Double
        var progress:Double {max(0,(phase-3)/7)}
    }
    func trains(at t:Double)->[Train] {
        guard liveRoads,!districtClosed(at:time) else{return []}
        var result=[Train]()
        for run in Self.runs {
            for i in 0..<(run.count/2) {
                let x=(t+Double(i*20)).truncatingRemainder(dividingBy:Double(run.count-1)*10)
                let j=Int(x/10)
                result.append(Train(from:run[j],to:run[j+1],phase:x-Double(j*10)))
            }
        }
        return result
    }
    func departure(_ from:Int,_ to:Int)->Double? {
        for run in Self.runs {
            for j in 0..<(run.count-1) where run[j]==from && run[j+1]==to {
                let offset=Double(j*10+3)
                return offset+20*ceil((roadClock-offset)/20)
            }
        }
        return nil
    }
    var platform:(to:Int,seconds:Double)? {
        guard liveRoads,thief.progress==0,thief.choice(false) == .subway,
              !districtClosed(at:time),let n=thief.route.first,let departure=departure(thief.at,n) else{return nil}
        return (n,max(0,departure-roadClock))
    }
    private var onTrainUntil:Double?
    private var nextSweep=36.0
    private(set) var braking=false
    var trainDisplayClock:Double {roadClock+chapterRemainder*(tacticalClock ? 1:Double(rate))}
    var canBrake:Bool {liveRoads && !police && sweepSeconds<=5 && thief.progress>0 && !thief.displayedRide(false).transit}
    func toggleBrake(){if canBrake {braking.toggle()}}
    var sweepSeconds:Int {max(0,Int(ceil(nextSweep-roadClock)))}
    private(set) var stamps=[String](),rescued=false,coverTicket=false
    private var publishedAt=0.0
    var recentTickets:String {roadClock<publishedAt ? stamps.suffix(3).joined(separator:" › "):""}
    private func revealRide(_ mode:Ride){
        let stamp=coverTicket ? "미상":mode.rawValue
        coverTicket=false
        stamps.append(stamp);publishedAt=roadClock+8
        record("교통 기록 · "+stamp)
    }
    private func sweep(){
        guard roadClock>=nextSweep else{return}
        nextSweep+=36
        defer {braking=false}
        guard !braking,thief.progress>0,thief.legRide != .subway,time>=hidden else{
            stopNotice="일제 수색 · 이동 신호 없음";return
        }
        let n=thief.progress<0.5 ? thief.at:(thief.route.first ?? thief.at)
        clue(n,"일제 수색",time,seen:true)
        stopNotice="수색 감지 · "+sites[n].name
        record(stopNotice)
    }
    private func rideTrain(_ dt:Double)->Bool {
        guard liveRoads else{return false}
        if let until=onTrainUntil {
            if roadClock+0.00001>=until {
                if !thief.route.isEmpty {thief.at=thief.route.removeFirst()}
                thief.progress=0;onTrainUntil=nil
            } else {thief.progress=max(0.000001,1-(until-roadClock)/7)}
            return true
        }
        guard let wait=platform else{return false}
        // Board only at the departure tick, never catch a train after its doors close.
        let delta=dt*wallSecondsPerMinute
        if wait.seconds>0.00001 && wait.seconds<20-delta-0.00001 {return true}
        let departure=roadClock+wait.seconds-(wait.seconds>10 ? 20:0)
        thief=move(thief,0.00001,false)
        if thief.progress>0 && thief.legRide == .subway {
            onTrainUntil=departure+7
            thief.progress=max(0.000001,(roadClock-departure)/7)
            record("승강장 출발 → "+sites[wait.to].name)
        }
        return true
    }
    var roadLinks:Set<Corridor> {chapter ? Set(paths.map(\.corridor)):Self.streets}
    private(set) var checkUntil=0.0
    private var nextRoadPost=16.0
    private func chapterPost(){
        guard roadClock>=nextRoadPost,posts.count<Self.postLimit,affordable(1,true) else{return}
        nextRoadPost=roadClock+38
        let candidates=paths.filter{$0.corridor.touches(last) && posts[$0.corridor]==nil}
        if let p=candidates.first(where:{$0.b<7}) ?? candidates.first {placePost(p.corridor)}
    }
    struct Booking {
        let from:Int,to:Int,signalAt:Double
        var disclosed=false
        var cancelled=false
    }
    struct Gate {
        let from:Int,to:Int,ready:Double
    }
    private(set) var roadClock=0.0
    private(set) var booking:Booking?, dispatchNote:Booking?
    private(set) var gates=[Int:Gate]()
    private(set) var sealedRoad=false, unseen=0.0
    private var sealAge:Double?, taxiReady=0.0, noteUntil=0.0
    private var inspector:Int?, checkingSince=0.0
    private var lastVisibleExit:Int?,lastVisibleOrigin:Int?, attempts=0
    private var heldCop:Int?, holdUntil=0.0
    var availableCash:Int {balance-(booking?.cancelled==false ? 700:0)}
    var seesRunner:Bool {chapter && liveRoads && police ? identity>=100:pursuing && unseen<1}
    var intercept:Int {lastVisibleExit ?? dispatchNote?.from ?? last}
    var targetStop:Int {thief.returning ? thief.at:thief.route.first ?? thief.at}
    var taxiETA:Double {
        guard thief.progress>0 else{return 0}
        let remaining=thief.duration*(thief.returning ? thief.progress:1-thief.progress)/(tired*runnerSpeed)
        let fast=min(burstSeconds,remaining*wallSecondsPerMinute/2.2)
        return max(0,remaining*wallSecondsPerMinute-fast*1.2)
    }
    func exitsAt(_ node:Int)->[Int] {paths.compactMap{$0.next(node)}.filter{$0<7}.sorted()}
    var canReserve:Bool {
        liveRoads && thief.legRide != .subway && booking==nil && !broke && thief.progress>0 && taxiETA<=6.01 &&
        roadClock>=taxiReady && balance>=1000 && exitsAt(targetStop).count>=2
    }
    var tacticalClock:Bool {pursuing || alley != nil || (liveRoads && (booking != nil || (!police && canReserve) || platform != nil || roadClock<checkUntil || sweepSeconds<=5 || gates.values.contains{$0.ready>roadClock}))}
    func reserveTaxi(_ n:Int){
        guard canReserve,exitsAt(targetStop).contains(n) else{return}
        payCash(300);if !police {fares+=300}
        booking=Booking(from:targetStop,to:n,signalAt:roadClock+1)
        attempts+=1
        record("배차 선금 −30만 · "+sites[targetStop].name+" → "+sites[n].name)
    }
    func dropTaxi(_ motor:Int?=nil){
        guard var b=booking,!b.cancelled else{return}
        b.cancelled=true;booking=b;taxiReady=roadClock+15
        if let n=motor,exitsAt(b.from).contains(n),thief.progress>0,targetStop==b.from {
            thief.route=[thief.route[0],n];thief.preferredRide = .motor
        }
        record("예약 취소 · 선금 소멸")
    }
    func setGate(_ i:Int,_ to:Int){
        guard cops.indices.contains(i),cops[i].progress==0,exitsAt(cops[i].at).contains(to) else{return}
        if gates[i]?.to==to {gates[i]=nil;return}
        cops[i].route=[]
        if inspector==i {inspector=nil}
        gates[i]=Gate(from:cops[i].at,to:to,ready:roadClock+3)
        record("형사 "+String(i+1)+" · "+sites[to].name+" 방향 차단 준비")
    }
    func verifyTaxi(){
        guard police,let b=dispatchNote,focus.progress==0,focus.at==b.from,inspector==nil else{return}
        cops[selected].route=[];gates[selected]=nil
        inspector=selected;checkingSince=roadClock
    }
    var checkingTaxi:Bool {inspector != nil}
    func gateVisible(_ g:Gate)->Bool {
        police || (roadClock>=g.ready-2 && (thief.at==g.from || targetStop==g.from))
    }
    private func updateTraffic(_ dt:Double){
        roadClock+=dt*wallSecondsPerMinute
        if roadClock>=noteUntil {dispatchNote=nil;inspector=nil}
        gates=gates.filter{ i,g in
            cops.indices.contains(i) && cops[i].at==g.from && cops[i].route.isEmpty && roadClock<g.ready+8
        }
        if let i=inspector,cops[i].at != dispatchNote?.from || !cops[i].route.isEmpty {inspector=nil}
        if police && canReserve && taxiETA>=4.5 && balance>=2000 && time<arrival-12 {
            let choices=exitsAt(targetStop).filter{$0 != thief.at}
            let onward=thief.route.dropFirst().first
            if let dest=onward.flatMap({choices.contains($0) ? $0:nil}) ?? choices.first {reserveTaxi(dest)}
        }
        guard var b=booking else{return}
        if targetStop != b.from && thief.at != b.from {dropTaxi();b=booking ?? b}
        if !b.disclosed && roadClock>=b.signalAt {
            b.disclosed=true;booking=b
            // The public dispatch feed reports a request, never its private cancellation.
            dispatchNote=Booking(from:b.from,to:b.to,signalAt:b.signalAt)
            noteUntil=roadClock+8
            if police {record("배차 감지 · "+sites[b.from].name+" → "+sites[b.to].name)}
            else if let i=cops.indices.last {
                let dest=attempts%2==0 ? b.from:b.to
                gates[i]=nil
                if cops[i].at==b.from && cops[i].progress==0 && dest==b.to {setGate(i,b.to)}
                else {cops[i]=send(cops[i],dest,true)}
                heldCop=i;holdUntil=roadClock+7
            }
        }
        if police && !b.cancelled && taxiETA<=2.4 &&
            (gates.values.contains{gateVisible($0) && $0.from==b.from && $0.to==b.to} || attempts%3==2) {
            if let other=exitsAt(b.from).first(where:{$0 != b.to && $0 != thief.at}) {dropTaxi(other)}
        }
        if b.from != targetStop && thief.at != b.from && b.disclosed {booking=nil}
    }
    private func resolveTaxi(){
        guard let b=booking,thief.progress==0,thief.at==b.from else{return}
        booking=nil
        let boarded = !b.cancelled && balance>=700
        if boarded {
            payCash(700);if !police {fares+=700}
            if thief.route.first != b.to {thief.route=[b.to]}
            thief.preferredRide = .taxi
            thief.legKind=0;thief.originalKind=0;thief.legRide = .taxi;thief.legFare=700
            thief.duration=seconds(fastest(b.from,b.to,false),false,ride:.taxi)
            thief.progress=0.000001
            record("택시 탑승 · 잔금 −70만")
        }
        if let i=inspector,cops[i].at==b.from,roadClock-checkingSince>=1.99 {
            stopNotice=boarded ? "탑승 확인 → "+sites[b.to].name:"빈 택시 확인 · 우회 의심"
            clue(b.from,stopNotice,time,seen:true)
            dispatchNote=nil;record(stopNotice)
        }
        inspector=nil
    }
    private func encircled(_ near:Set<Int>)->Bool {
        guard !near.isEmpty else{return false}
        if broke {return true}
        if thief.progress==0 && paths.filter({$0.next(thief.at) != nil}).count==1 &&
            passageExit==nil && !(car?.at==thief.at && readyToLeave && canBoard(thief.at)) {return true}
        if platform != nil && near.count>=2 && Set(near.map{cops[$0].at}).count>1 {return true}
        if thief.progress>0,let n=thief.route.first {
            if posts[Corridor(thief.at,n)] != nil && (roadClock<checkUntil || (thief.returning ? thief.progress>0.5:thief.progress<0.5)) {return true}
            if thief.progress<0.08 && gates.values.contains(where:{$0.from==thief.at && $0.to==n && roadClock>=$0.ready && !thief.returning}) {return true}
            for i in cops.indices where gates[i]==nil {
                let c=cops[i]
                let ahead=c.at==targetStop && (c.progress==0 || c.route.first==(thief.returning ? n:thief.at) && c.progress < (thief.returning ? thief.progress:1-thief.progress))
                if ahead && near.contains(where:{$0 != i && cops[$0].at != targetStop}) {return true}
            }
        } else {
            let approaches=Set(near.compactMap{ i -> Int? in
                let c=cops[i]
                return c.at==thief.at ? nil:c.at
            })
            if approaches.count>=2 {return true}
            if near.count>=2 && near.contains(where:{cops[$0].at==thief.at && guardTime[$0,default:0]>=3}) &&
                near.contains(where:{cops[$0].at != thief.at}) {return true}
        }
        return false
    }
    private func roadPressure(_ near:Set<Int>,_ dt:Double){
        let seconds=dt*wallSecondsPerMinute
        if let elapsed=sealAge {sealAge=elapsed+seconds}
        sealedRoad=encircled(near)
        if near.isEmpty {
            unseen+=seconds
            pressure-=seconds*0.20
            if pressure<=0 {endRoadChase();return}
        } else {
            unseen=0
            lastVisibleExit=thief.progress>0 ? targetStop:thief.at;lastVisibleOrigin=thief.at
            let factor=(hidden>time ? 0.55:1.0)*(burstSeconds>0 ? 0.35:1)/(recoveryActive ? 1.3:1)
            if sealedRoad {
                if sealAge==nil {sealAge=0;record("퇴로 차단")}
                pressure=min((sealAge ?? 0)<2 ? 0.99:1,pressure+seconds*0.18*factor)
            } else {
                pressure=pressure>0.8 ? max(0.8,pressure-seconds*0.1):min(0.8,pressure+seconds*0.1*factor)
            }
        }
        contact=pressure
        if pressure>=1 {pursuing=false;finish(true)}
    }
    var alley:Alley?, contact=0.0, evadeUntil=0.0, encounters=0
    private(set) var guardTime=[Int:Double]()
    func guardCorners(_ dt:Double){
        guard chapter && police else{return}
        for i in cops.indices {
            let c=cops[i]
            if c.route.isEmpty && c.progress==0 && !cops.indices.contains(where:{$0 != i && cops[$0].at==c.at && cops[$0].progress==0}) {
                guardTime[i,default:0]+=dt
            } else {guardTime[i]=0}
        }
    }
    private var passedOfficers=Set<Int>()
    var detectionRange:Double {identity>=100 ? 0.37:0.23}

    func encounter(_ dt:Double,previousCops:[Unit]=[],previousThief:Unit?=nil){
        var headOn:Int?
        var approaching=Set<Int>()
        // Project both movements onto the same directed segment, including U-turns and arrivals.
        if let t=previousThief,let end=t.route.first,thief.legRide != .subway {
            func position(_ u:Unit)->Double {u.at==t.at ? u.progress:1-u.progress}
            for i in cops.indices where previousCops.indices.contains(i) {
                let c=previousCops[i]
                guard let dest=c.route.first,Corridor(c.at,dest)==Corridor(t.at,end) else{continue}
                let a=t.progress,b=position(c),x=position(thief),y=position(cops[i])
                guard (x-a)*(y-b)<0,(b-a)*(x-a)>0 else{continue}
                if (a-b)*(x-y)>0 {
                    if hidden>time {approaching.insert(i)}
                    continue
                }
                if hidden>time && market.random(100)<50 {
                    passedOfficers.insert(i)
                    message="변장 성공 · 정면 검문 통과"
                    record(message)
                } else {headOn=i;break}
            }
        }
        if chapter && thief.legRide == .subway && thief.progress>0 {if pursuing {endRoadChase()};contact=0;return}
        let radius=detectionRange
        let nearby=cops.indices.filter { i in
            let c=cops[i]
            if c.at==thief.at {
                if c.route.first==thief.route.first {return abs(c.progress-thief.progress)<radius}
                return c.progress+thief.progress<radius+0.01
            }
            if c.route.first==thief.at && thief.route.first==c.at {return abs(c.progress+thief.progress-1)<radius}
            if c.route.first==thief.at {return 1-c.progress+thief.progress<radius-0.01}
            if thief.route.first==c.at {return 1-thief.progress+c.progress<radius-0.01}
            return false
        }
        passedOfficers.formIntersection(nearby)
        let close=nearby.filter{gates[$0]==nil && !passedOfficers.contains($0) && !approaching.contains($0)}
        if pursuing {
            roadPressure(Set(close + (headOn.map{[$0]} ?? [])),dt)
            return
        }
        guard let lead=headOn ?? close.first else {contact=0;return}
        if headOn==nil {
            guard time>=evadeUntil else{return}
            let threshold=0.95-Double(identity)*0.006+(hidden>time ? 0.75:0)
            if contact==0 {sighting()}
            contact+=dt/threshold*pow(1.45,tacticalPower(true,.mobility)-tacticalPower(false,.mobility))*(night && time>=lampUntil ? 0.55:1)*max(0.6,teamEnergy(time)/100)
            guard contact>=1 else{return}
        }
        passedOfficers.removeAll()
        let backup=cops.indices.contains{$0 != lead && (cops[$0].at==thief.at || self.paths.containsEdge(cops[$0].at,thief.at))}
        let predicted=close.contains{guardTime[$0,default:0]>=3 && cops[$0].route.isEmpty}
        let waiting=predicted || backupReady || (stakeout==thief.at && close.contains{cops[$0].at==thief.at && cops[$0].route.isEmpty})
        if waiting {guardTime.removeAll();stakeout=nil;backupReady=false;record("길목 잠복 성공 · 지원팀 합류")}
        beginPursuit(backup || waiting,waiting ? "길목 잠복":(headOn==nil ? "발견":"정면 조우"),thief.at)
        if waiting {alley?.backupAt=0;alley?.nextPartner=0.3}
    }
    func beginPursuit(_ backup:Bool,_ reason:String,_ place:Int){
        guard !pursuing else{return}
        suggestion=nil
        contact=0;boarding=0;encounters+=1
        message=reason
        clue(place,reason,time,seen:true);expose(10)
        if liveRoads && chapter {
            recoveryActive=recovered;recovered=false
            pursuing=true
            unseen=0;sealAge=nil;sealedRoad=false
            lastVisibleExit=thief.progress>0 ? targetStop:thief.at;lastVisibleOrigin=thief.at
            pressure=rivals.ambush ? 0.4:0.25
            if rivals.sideDoor || shortcut || escapePass {
                pressure*=0.5
                if rivals.sideDoor {rivals.sideDoor=false} else if shortcut {shortcut=false} else {escapePass=false}
            }
            rivals.ambush=false
            contact=pressure;nextPlan=time;nextDecision=time
            record(reason+" · 도로 추격 시작")
            return
        }
        alley=Alley(police:police,layout:thief.at+encounters,nearby:backup || rivals.ambush,immobile:broke,expanded:chapter)
        if chapter,let a=alley {
            let edge=pursuitPace
            if police {a.nextRunner=max(0.1,0.48-0.55*edge)}
            else {a.officerFactor=max(0.40,1+edge*0.50)}
            a.backupAt=max(0,a.backupAt+edge*1.65+(police || keyTaken ? 0:0.4))
            a.nextPartner=a.backupAt+0.3
            a.partnerInterval=max(0.2,0.32+edge*0.19)
            if openingCrowd {a.gates.append(a.rows*a.cols-a.cols)}
        }
        if recovered,let a=alley {a.officerFactor*=1.3;recovered=false}
        if chapter || planChoice != nil {
            alley?.sprintEnabled=true
            let roll=(duelRolls[3]+encounters)%3
            if roll != 0,let a=alley {a.shutter=roll==1 ? 0:a.gates[1]}
        }
        if rivals.ambush {alley?.backupAt=0;alley?.nextPartner=0.3;rivals.ambush=false}
        if rivals.sideDoor,let a=alley {a.gates.append(a.sideExit);rivals.sideDoor=false}
        if shortcut || escapePass {
            if let a=alley {a.gates.append(a.shortcutExit);a.nextRunner=0.18}
            if shortcut {shortcut=false} else {escapePass=false;record("비상금 · 골목 비상구 사용")}
        }
    }
    #if CALIBRATION
    var trialPace:Double?
    #endif
    // In the morning crowd, the runner has more cover until the key handoff.
    var openingCrowd:Bool {chapter && time<52}
    var pursuitPace:Double {
        let base=timingProfile
        return openingCrowd ? max(police ? 0.72:0.35,base+0.75):base
    }
    var timingProfile:Double {
        #if CALIBRATION
        if let trialPace {return trialPace}
        #endif
        guard chapter,let stage else{return 0}
        // Interpolate adjacent AI reaction profiles once per match. This draw only
        // changes pursuit timing and the novice escape plan. A capture or a completed pickup decides the game.
        let pair=profileIndices
        let mix = police
            ? (funded ? [67,61,63,80,48]:[63,28,49,75,52])
            : (funded ? [95,59,67,44,31]:[40,9,31,4,45])
        let index=duelRolls[2]<mix[stage-1]*100 ? pair+1:pair
        return Self.reactions[index]
    }
    static let reactions=[-1.25,-0.50,0.05,0.55,1.47]
    var profileIndices:Int {
        let rank=(stage ?? 3)-1
        if police {return (funded ? [0,1,1,1,2]:[1,2,2,2,3])[rank]}
        return (funded ? [2,2,2,2,2]:[2,2,2,2,1])[rank]
    }
    func advanceAlley(_ a:Alley,_ dt:Double){
        a.immobile=broke
        a.advance(dt,pace:(chapter ? (police ? max(0.55,1.12+0.60*pursuitPace):max(0.6,1.24+0.39*min(0,pursuitPace))):1)*tired*runnerSpeed*pow(1.32,tacticalPower(false,.alley)-tacticalPower(true,.alley)))
        switch a.phase {
        case .captured:
            alley=nil;finish(true)
        case .escaped:
            alley=nil;evadeUntil=time+(chapter ? (police ? 11:Double(12-difficulty)):4)
            let options=self.paths.compactMap{$0.next(thief.at)}.filter{chapter || !exits.contains($0)}.sorted()
            if chapter && readyToLeave && car?.at==thief.at && car?.progress==0 && canBoard(thief.at) {
                thief=Unit(at:thief.at)
                record("골목 탈출 · 승차 지점 확보")
            } else if backDoor && keyTaken && thief.at==5 && time>=arrival && blocked[5]==nil {
                // Winning this chase puts the runner inside the courtyard.
                thief=Unit(at:5)
                record("옥분이네 안뜰 진입 · 뒷문 대기")
            } else if let n=a.runner==0 || a.runner==a.sideExit ? options.first:options.last {
                thief=Unit(at:n);path.append(n)
                footsteps.removeAll();stride=0;clearExposure()
                if echoLeft>0 {echoLeft=1;echoes=[Echo(thief,at:time)]}
                traces.append(Trace(place:n,time:time,mode:"골목길"))
            }
            record("골목 탈출 · "+sites[thief.at].name)
            nextDecision=time;nextPlan=time
            hidden=max(hidden,time+3)
            message=backDoor ? doorHint:police ? "골목에서 놓쳤습니다 · 제보를 확인하세요":"포위망 탈출 · 브로커 차량과 합류하세요"
        default:break
        }
    }
    private(set) var trickUsed=false
    private(set) var lureUntil=0.0
    private var luredOfficer:Int?
    func distract(){
        guard chapter,!police,!trickUsed,!broke,!sleeping,outcome==nil else{return}
        if let alley {
            guard alley.phase == .chase || alley.phase == .surround else{return}
            alley.smoke()
            message="연막 · 1.5초간 추격 중단"
        } else {
            let nodes=JungGu.district.nodes
            func location(_ u:Unit)->CGPoint {
                let a=nodes[u.at],b=nodes[u.route.first ?? u.at]
                return CGPoint(x:a.x+(b.x-a.x)*u.progress,y:a.y+(b.y-a.y)*u.progress)
            }
            let origin=location(thief)
            func distance(_ p:CGPoint)->Double {hypot(p.x-origin.x,p.y-origin.y)}
            guard let i=cops.indices.min(by:{distance(location(cops[$0]))<distance(location(cops[$1]))}) else{return}
            let avoid=Set([thief.at,thief.goal])
            let options=(0...6).filter{!avoid.contains($0) && $0 != cops[i].at}
            let routes=options.map{send(cops[i],$0,true)}
            func score(_ unit:Unit)->Double {
                let first=unit.waypoints.first ?? unit.at
                return distance(nodes[first])*2+distance(nodes[unit.goal])-(avoid.contains(first) ? 10000:0)
            }
            guard let route=routes.max(by:{score($0)<score($1)}) else{return}
            cops[i]=route
            luredOfficer=i
            lureUntil=time+5
            message="가짜 제보 · \(i+1)번 형사 → "+sites[route.goal].name+" · 5분"
        }
        trickUsed=true
        record(message)
    }
    // Sample a recommendation periodically. Only use public leads for police.
    private var nextSuggestion=2.0
    private(set) var suggestion:(node:Int,reason:String)?
    private var suggestionEnd=0.0
    func clearSuggestion(){suggestion=nil}
    private func suggestRoute(){
        guard chapter else{return}
        if time>=suggestionEnd || suggestion?.node==focus.goal || contact>0 {suggestion=nil}
        guard time>=nextSuggestion,contact==0,police || !broke else{return}
        nextSuggestion=time+8
        suggestionEnd=time+3
        func recommend(_ n:Int,_ reason:String){
            if n != focus.goal {suggestion=(n,reason)}
        }
        if police {
            if carKnown,let next=car?.route.first {recommend(next,"픽업 차량이 다음에 서는 곳이에요. 먼저 막으세요.")}
            else if let fix=radar,fix.minute>reportTime {
                let district=Self.neighborhoods[fix.point.nearest]
                recommend(district,fix.coarse ? "변장 전후의 흐릿한 신호예요. 일대를 수색하세요.":"지연 신호가 잡힌 일대예요. 길목을 선점하세요.")
            } else if !lostSight {recommend(last,"마지막 신고가 들어온 곳이에요. 흔적을 수색하세요.")}
            if suggestion==nil, !rewardedStops.contains(18){recommend(18,"상인에게 부탁하면 태평로 일대 제보가 빨라져요.")}
        } else {
            if backDoor {recommend(keyTaken ? 5:6,keyTaken ? "열쇠가 있어요. 옥분 이모네 뒷문으로 가세요.":"뒷문 열쇠를 받으려면 반월당으로 가야 해요.")}
            else if arrival-time<12,let stop=guidance()?.node {recommend(stop,"픽업 차량이 서는 곳이에요. 노란 원에서 기다리세요.")}
            else if !passageUsed && passageExit==nil {
                let guarded=Set(cops.flatMap{[$0.at,$0.goal]})
                let choices=Self.secretExits.keys.sorted().filter{!guarded.contains($0) && !guarded.contains(Self.secretExits[$0]!) && $0 != focus.at}
                if let entrance=choices.min(by:{plan(focus.at,$0,cop:false).count<plan(focus.at,$1,cop:false).count}),let exit=Self.secretExits[entrance] {
                    recommend(entrance,sites[exit].name+"까지 이어지는 비밀 통로가 있어요.")
                }
            }
            if suggestion==nil && passageExit==nil,let n=paths.compactMap({$0.next(focus.at)}).first(where:{n in
                networks[Self.neighborhoods[n]]==nil && !cops.contains{$0.at==n || $0.goal==n}
            }) {recommend(n,"형사가 향하지 않고 주민 제보망도 없는 곳이에요.")}
        }
    }
    private(set) var reinforcementAt:Double?
    private(set) var reinforced=false
    var canRequestOfficer:Bool {
        chapter && police && time>=24 && reinforcementAt==nil && !reinforced && alley==nil && outcome==nil
    }
    func requestOfficer(){
        guard canRequestOfficer else{return}
        reinforcementAt=time+3
        record("지원 요청 · 3분 후 중부경찰서 합류")
    }

    struct RadarFix {
        let point:Echo
        let coarse:Bool
        let minute:Double
    }
    private var pendingFixes=[RadarFix]()
    private var nextScan=0.0
    private(set) var radar:RadarFix?
    private func updateHQ(){
        guard chapter,police else{return}
        if let due=reinforcementAt,time>=due {
            reinforcementAt=nil
            reinforced=true
            cops.append(Unit(at:0))
            stopNotice="지원 형사 합류 · 중부경찰서에서 3번 형사를 선택하세요"
            record(stopNotice)
        }
        if time>=nextScan {
            let coarse=hidden>time
            var point=Echo(thief,at:time)
            if coarse {
                let n=point.nearest
                let district=n<7 ? n:paths.compactMap{$0.next(n)}.first(where:{$0<7}) ?? n
                point=Echo(Unit(at:district),at:time)
            }
            pendingFixes.append(RadarFix(point:point,coarse:coarse,minute:time))
            nextScan=time+2
        }
        while let fix=pendingFixes.first,time-fix.minute >= (fix.coarse ? 6:3) {
            radar=pendingFixes.removeFirst()
        }
    }
    // One-way passages between the five single-access facilities.
    static let secretExits=[8:14,14:11,11:12,12:17,17:8]
    private(set) var passageUsed=false
    var passageExit:Int? {
        guard chapter,!police,!passageUsed,time>=8,!broke,!sleeping,alley==nil,outcome==nil,
              thief.progress==0,thief.route.isEmpty else{return nil}
        return Self.secretExits[thief.at]
    }
    func takePassage(){
        guard let exit=passageExit else{return}
        jump(to:exit)
    }
    private func jump(to exit:Int){
        let entry=thief.at
        passageUsed=true
        if pursuing {endRoadChase()}
        contact=0;boarding=0
        thief=Unit(preferredRide:thief.preferredRide,at:exit)
        path.append(exit)
        echoLeft=0;echoes.removeAll();footsteps.removeAll();stride=0;clearExposure()
        recent.removeAll();lostSight=true
        traces.append(Trace(place:entry,time:time,mode:"비밀 통로 입구"))
        message="비밀 통로 · "+sites[entry].name+" → "+sites[exit].name
        record(message)
        prepare(exit)
        if !police {rewardStop(thief)}
    }
    private(set) var rewardedStops=Set<Int>()
    var stopNotice=""
    static let neighborhoods=[0,1,2,3,4,5,6,0,3,5,3,4,0,2,6,3,4,6,1,6]+JungGu.downtown.map{$0.zone}
    static let gossip=[
        "“신입 친구가 합격 현수막 달아 줬다며?”",
        "“기차표는 한 장인데 국밥은 왜 두 그릇이고?”",
        "“은장식 뒤에 토끼 두 마리 못 봤나?”",
        "“저 현수막 글씨, 옥분이네 메뉴판이랑 똑같네.”",
        "“동구야, 또 친구 기다리나?”",
        "옥분 이모 “한 알은 니 친구 몫이래이.”",
        "“뒷문 열쇠에 토끼가 달렸다 카던데.”",
        "“동구가 달걀 두 알 사 갔는데?”",
        "“둘이 맨날 여기서 커피 한 잔 나눠 마셨지.”",
        "“외상 장부에 순경이랑 동구 이름이 나란히 있네.”",
        "“국밥 두 그릇 값, 입금자명이 ‘다신안본다’?”",
        "“저 둘 어릴 때도 같이 무릎 깨져 왔잖아.”",
        "“현수막 건 사람이 신고도 했다고?”",
        "“토끼 스티커 붙은 카메라, 여기 두고 갔데이.”",
        "“옷장 열쇠랑 식당 열쇠 바꿔 갔다!”",
        "“Q가 올린 영상에 옥분 이모 목소리 아냐?”",
        "“픽업 기사도 국밥은 먹고 가야 한대.”",
        "“토끼 열쇠 주인, 반월당에서 내리이소.”",
        "“은장식? 옥분이가 두 개 맞췄는데.”",
        "“저 양복, 친구 첫 출근 선물이라더니.”"
    ]
    private(set) var networks=[Int:Double]()
    var storyLines=[String]()
    func stopReward(_ n:Int)->String {
        if police {return sites[Self.neighborhoods[n]].name+" 일대 15분간 제보 간격 2분"}
        switch n {
        case 1,6,7,17:return "교통권 · 무료 이동 2구간"
        case 5,9,11:return "다음 포위에 걸리는 시간 +30%"
        case 3,10,14,19:return "인파에 섞여 노출도 −15%p"
        case 0,2,12,15,18:return "다음 추격 시작 포위율 절반"
        default:return "다음 구간 무료 · 이동 시간 35% 단축"
        }
    }
    private func rewardStop(_ u:Unit){
        guard chapter,u.route.isEmpty,rewardedStops.insert(u.at).inserted else{return}
        let n=u.at
        if police {networks[Self.neighborhoods[n]]=time+15}
        else {
            switch n {
            case 1,6,7,17:rivals.freeLegs+=2
            case 5,9,11:recovered=true;energy=min(100,energy+25)
            case 3,10,14,19:identity=max(0,identity-15)
            case 0,2,12,15,18:shortcut=true
            default:rivals.freeLegs+=1;rivals.express+=1
            }
        }
        let text=sites[n].name+" · "+stopReward(n)
        if (7..<20).contains(n) {
            let skill=Facility.all[n-7].offer(self).name
            stopNotice=skill+" 해금 · 내 말의 가방에서 1회 사용"
        }
        storyLines.append(Self.gossip[n<20 ? n:Self.neighborhoods[n]]+"\n"+text)
        record(text)
    }
    private var localTipAt:Double?
    private var watchingArea:Int?
    private func updateWitnesses(){
        guard chapter else{return}
        networks=networks.filter{$0.value>time}
        let zone=Self.neighborhoods[thief.at]
        guard networks[zone] != nil,hidden<=time,!broke else{
            localTipAt=nil;watchingArea=nil;return
        }
        if watchingArea != zone {watchingArea=zone;localTipAt=time+2}
        guard let due=localTipAt,time>=due else{return}
        expose(5)
        clue(thief.at,sites[zone].name+" 주민 제보",time,seen:true)
        nextTip=time+tipInterval
        localTipAt=time+2
        storyLines.append("“아까 그 애, 또 이 길로 왔데이!”\n"+sites[zone].name+" 주민 제보 · 노출도 +5%p")
    }
    func tick(_ dt:Double){
        guard outcome==nil,liveRoads || (card==nil && !restMenu && !kitOpen && !phoneOpen) else{return}
        if liveRoads {updateTraffic(dt);sweep()}
        defer {sampleReplay()}
        updateClock(dt)
        if chapter {
            // Deliver the snapshot three simulated minutes late, without a live trail.
            if time>=9 && time-dt<9 && hidden<=time {
                snapshotDirection()
                videoPoint=thief.progress>0.5 ? (thief.route.first ?? thief.at):thief.at
            }
            if time>=12 && !videoDelivered {
                videoDelivered=true
                if let point=videoPoint,hidden<=time && reportTime<=9 {clue(point,"블랙박스",9)}
                record("Q · 촬영 05:33 / 수신 05:36")
            }
        } else {updateMarket()}
        if restMenu && !liveRoads {return}
        if !posts.isEmpty {posts=posts.filter{$0.value>time}}
        blocked=blocked.filter{$0.value>time}
        if let a=alley {advanceAlley(a,dt);return}
        updateHQ()
        suggestRoute()
        if luredOfficer != nil && time>=lureUntil {luredOfficer=nil;nextPlan=time}
        if police && !hasPhone && !callMade && atBooth && available(0) {askAlly(0)}
        if expert && !sleeping && time>=nextBot {
            directBot(police:!police)
            nextBot=time+(stage.map{Self.reviewIntervals[$0-1]} ?? 4)
        }
        if chapter && !police && difficulty>=4 && time>=arrival-22 && cops.count==2 {
            cops.append(Unit(at:0))
            nextPlan=time
            stopNotice="중부경찰서에서 지원 형사 출동"
            record(stopNotice)
        }
        let held=heldCop.flatMap{roadClock<holdUntil ? ($0,cops[$0]):nil}
        if !expert && !police && time>=nextPlan {
            if pursuing {
                for i in cops.indices where i != luredOfficer {
                    let dest=i==0 ? intercept:(lastVisibleOrigin ?? last)
                    cops[i].preferredRide=dest>=7 ? .policeBike:.patrol
                    cops[i]=send(cops[i],dest,true)
                }
                nextPlan=time+0.45
            } else {if liveRoads {chapterPost()} else {botPost()};dispatch();nextPlan=time+(chapter ? Double(7-difficulty):4)}
        }
        if !expert && police && !sleeping && !broke && thief.progress==0 && (!chapter || thief.route.isEmpty) && time >= (chapter ? 0:4) && time>=nextDecision && boarding==0 {
            botCall()
            botVehicle()
            flee()
            if liveRoads,let n=thief.route.first {
                let rail=departure(thief.at,n).map{$0-roadClock<7} ?? false
                let preferred:Ride=rail && !districtClosed(at:time) ? .subway:pursuing ? (n>=7 ? .motor:.car):.taxi
                thief.preferredRide=balance>=preferred.fare+1000 ? preferred:.bicycle
            }
            if (!chapter || time>14) && hidden<=time && maskWait==0 && cash>=5 && cops.contains(where:{self.paths.containsEdge($0.at,thief.at)}) {
                wearMask();cash-=2;news="시민 신고 · 용의자 인상착의 변경"
            }
        }
        if let (i,u)=held {cops[i]=u}
        let previousCops=cops
        for i in cops.indices {
            let old=cops[i].at
            cops[i]=move(cops[i],dt,true)
            if old != cops[i].at {
                if police {rewardStop(cops[i])}
                else if chapter && cops[i].route.isEmpty && cops[i].at>=7 {
                    networks[Self.neighborhoods[cops[i].at]]=time+15
                }
            }
            if !expert && !police && old != cops[i].at {
                search(cops[i].at)
                if !chapter && support>=2 && time>=adUntil {support-=2; adUntil=time+20; nextTip=min(nextTip,time+3)}
            }
        }
        if sleeping {return}
        guardCorners(dt)
        if let stakeout,!backupReady,cops.contains(where:{$0.at==stakeout && $0.route.isEmpty}) {
            backupReady=true
            message="잠복팀 배치 완료 · 다음 발견 시 즉시 합류"
            record(message)
        }
        let before=thief
        let stopped=liveRoads && !thief.returning && thief.progress<0.08 && gates.values.contains{
            $0.from==thief.at && $0.to==thief.route.first && roadClock>=$0.ready
        }
        let sprint=burstSeconds>0 && thief.progress>0 && !thief.displayedRide(false).transit
        if !rideTrain(dt) && !braking && roadClock>=checkUntil && (!stopped || thief.progress==0) {thief=move(thief,dt*tired*runnerSpeed*(sprint ? 2.2:1),false)}
        burstSeconds=thief.progress==0 ? 0:max(0,burstSeconds-dt*wallSecondsPerMinute)
        if chapter && thief.progress==0 && balance==0 && !broke {insolvent();return}
        followSteps(before)
        checkCrossing(before)
        if alley != nil {return}
        if liveRoads && thief.at==8 && before.at != 8 && !rescued {
            if cops.contains(where:{$0.at==8 && $0.progress==0}) {
                stopNotice="카페 감시 중 · 동료 구출 실패"
            } else {
                rescued=true;coverTicket=true
                stopNotice="동료 구출 · 다음 이동수단 1회 비공개"
            }
            record(stopNotice)
        }
        if thief.at != before.at {
            prepare(thief.at)
            if !chapter {
                if rivals.freeLegs>0 {rivals.freeLegs-=1} else {cash-=1;insolvent();if broke{return}}
            }
            if !police {rewardStop(thief)}
            if chapter && police && time<watchUntil && thief.at==2 {
                clue(2,"모텔 신고망",time,seen:true)
            }
            path.append(thief.at)
            let k=thief.legKind
            let mode=chapter ? (thief.legRide ?? .taxi).rawValue:k != thief.originalKind ? "택시":k==2 || k>=3 ? labels[k]:plate ? "차량":closed && (file.mode=="버스" || file.mode=="지하철") ? "택시":file.mode
            traces.append(Trace(place:thief.at,time:time,mode:mode))
            news="이동 기록 · "+mode+" 이용"
            record(mode+" · "+sites[thief.at].name+" 도착")
        }
        if liveRoads {
            resolveTaxi()
            if thief.progress>0 && (before.progress==0 || before.at != thief.at),let mode=thief.legRide {revealRide(mode)}
        }
        if !chapter {updateRace()};if alley != nil {return}
        encounter(dt,previousCops:previousCops,previousThief:before)
        if alley != nil || pursuing || outcome != nil {return}
        updateWitnesses()
        if !broke && time>=nextTip && time>=hidden {
            expose(10);clue(thief.at,"시민 제보",time,seen:true);nextTip=time+tipInterval
        }
        if backDoor {tryDoor(dt);return}
        if readyToLeave,!broke, let car, car.at==thief.at,car.progress==0,thief.progress==0,canBoard(thief.at) {
            if blocked[thief.at] != nil && rivals.bypass {
                rivals.bypass=false;rivals.bypassInUse=true;announce("우회 계약 · 승차 차단 통과")
            }
            if boarding==0 {clue(thief.at,"브로커 차량 탑승 중",time,seen:true)}
            boarding+=dt
            if boarding>=boardingTime {finish(false)}
        } else {
            boarding=0
        }
        offer()
    }
}
extension Array where Element==Road {
    func containsEdge(_ a:Int,_ b:Int)->Bool {contains{$0.next(a)==b}}
}

enum Incident {
    case crossing,relay,duel,ring,phone,risk,witness,office,rail,crowd,aid
    var title:String {
        switch self {
        case .crossing:return "교차로 혼잡 · 지금 돌파할까요?"
        case .relay:return "현장 지원 · 지금과 다음 추격 중 선택하세요"
        case .rail:return "신호 장애 · 지하철 이동 시간 60% 증가"
        case .crowd:return "도심 축제 · 14분간 시민 제보 증가"
        case .aid:return "긴급 보급 · 한 가지만 선택"
        case .duel:return "심리전"
        case .ring:return "브로커 전화 · 받으면 현재 위치가 공개됩니다"
        case .phone:return "픽업 예약"
        case .risk:return "추가 자금 · 한 번만 선택할 수 있습니다"
        case .witness:return "목격자 등장 · 어떤 진술을 받을까요?"
        case .office:return "본부 지원 · 하나를 선택하세요"
        }
    }
    var options:[(String,Int)] {
        switch self {
        case .crossing,.relay:return []
        case .rail:return [("대체편 확보 · 3분 뒤 정상화",1),("기다리기 · 12분 뒤 정상화",0)]
        case .crowd:return [("현장 대응 · 경찰은 목격 확인, 도둑은 10분 제보 차단",1),("비용 아끼기",0)]
        case .aid:return []
        case .ring:return [("휴대폰으로 받기 · 위치 공개",0),("거절 · ☎ 공중전화에서 직접 걸기",0)]
        case .duel,.phone:return []
        case .risk:return [("추가 범행 · 60% 현금 +\(won(Chase.extraLoot)), 노출 +15 / 실패 시 위치 공개, 노출 +35",0),("가속 장비 처분 · 현금 +\(won(2)), 가속 포기",0),("그대로 도주",0)]
        case .witness:return [("현장 확인 · 특정률 +30, 위치 제보",2),("전화 조사 · 특정률 +10",0)]
        case .office:return []
        }
    }
}

func elapsedText(_ minutes:Int)->String {
    String(format:"%d일 %02d시간 %02d분",minutes/1440,minutes/60%24,minutes%60)
}
// Convert to won only at the UI boundary. Cash and support are in millions,
// while lodging and exact balances are in thousands. Keep the original ledger scale.
enum KRW {
    static func digits(_ n:Int)->String {
        n<1000 ? String(n):digits(n/1000)+String(format:",%03d",n%1000)
    }
    static func format(_ amount:Int)->String {
        guard amount>0 else{return "0원"}
        let eok=amount/100_000_000,man=amount/10_000%10_000,tail=amount%10_000
        var parts=[String]()
        if eok>0 {parts.append(digits(eok)+"억")}
        if man>0 {parts.append(digits(man)+"만")}
        if tail>0 {parts.append(digits(tail)+"원")}
        return parts.joined(separator:" ")+(tail==0 ? " 원":"")
    }
}
func won(_ units:Int)->String {
    if units>Int.max/1_000_000 {
        return KRW.digits(units/100)+"억"+(units%100==0 ? " 원":" "+won(units%100))
    }
    return KRW.format(units*1_000_000)
}
func preciseWon(_ thousands:Int)->String {KRW.format(thousands*1000)}
struct Score:Codable {
    let hadSupport:Bool?
    let wonLedger:Bool?
    var archived:Bool {stage==nil || wonLedger != true}
    var netKRW:Int {(exactNet ?? net*1000)*(wonLedger==true ? 1000:10_000)}
    var grossKRW:Int {(exactGross ?? gross*1000)*(wonLedger==true ? 1000:10_000)}
    let stage:Int?
    let funded:Bool?
    let advanced:Bool?
    let minuteClock:Bool?, exactGross:Int?, exactNet:Int?
    let police:Bool, place:String, file:String, gross:Int, net:Int, minutes:Int, wonRound:Bool
    init(_ g:Chase){
        funded=g.funded || g.coach.paid>0
        hadSupport=g.funded;wonLedger=true;stage=g.stage;advanced=g.expert
        minuteClock=true;exactGross=g.gross*1000;exactNet=g.captured ? 0:g.escapeMoney
        police=g.police;place=g.sites[g.origin].name;file=g.file.name;gross=g.gross
        net=g.captured ? 0:(g.funded && !g.police ? max(0,g.cash-Chase.advance):g.cash);minutes=g.minutes;wonRound=g.police==g.captured
    }
    var result:String {
        if police {return (wonRound ? "검거  ":"미검거  ")+elapsedText(minutes)}
        return "총 "+KRW.format(grossKRW)+(wonRound ? "   탈출 "+KRW.format(netKRW):"   검거 · 0원")
    }
    static let key="daegu.records.v1"
    static func list(_ store:UserDefaults = .standard,key:String=key)->[Score]{
        guard let data=store.data(forKey:key) else{return []}
        return (try? JSONDecoder().decode([Score].self,from:data)) ?? []
    }
    func save(_ store:UserDefaults = .standard,key:String=Self.key){
        store.set(try? JSONEncoder().encode([self]+Self.list(store,key:key)),forKey:key)
    }
}

// The director can only change future in-game quotes, grants and event order.
// No draws from the chase RNG, no writes to outcomes, the wallet or existing contracts.
struct Market {
    var seed:UInt64=1
    var window=0,grant=0,broker=0,gear=0
    var regular=[Bool](),assisted=[Bool]()
    static func target(_ stage:Int,_ assisted:Bool)->Double {
        let rates:[Double] = assisted ? [90,80,70,60,50]:[75,62.5,50,37.5,25]
        return rates[stage-1]/100
    }
    func bias(_ stage:Int,_ funded:Bool)->Int {
        let sample=(funded ? assisted:regular).suffix(20)
        let miss=Self.target(stage,funded)*Double(sample.count)-Double(sample.filter{$0}.count)
        return min(25,max(-25,Int((160*miss/Double(10+sample.count)).rounded())))
    }
    mutating func random(_ bound:Int)->Int {
        seed=seed &* 6364136223846793005 &+ 1442695040888963407
        return Int(seed>>32)%bound
    }
    mutating func change(_ positive:Int)->Int {
        let sign=random(100)<positive ? 1:-1
        // Larger swings are more likely in the corrective direction.
        let helps=(sign>0 && positive>50) || (sign<0 && positive<50)
        let draw=random(100)
        let extra=helps ? abs(positive-50):0
        let size=draw<8+extra ? 30:draw<20+extra ? 25:draw<46+extra ? 20:draw<73+extra/2 ? 15:10
        return sign*size
    }
    static func percent(_ rate:Int)->String {(rate>0 ? "+":"")+String(rate)+"%"}
}

extension Chase {
    func useHistory(_ records:[Score]) {
        let recent=records.lazy.filter{!$0.archived && $0.police==self.police && $0.stage==self.stage}
        market.regular=recent.filter{$0.hadSupport != true}.prefix(20).map{$0.wonRound}.reversed()
        market.assisted=recent.filter{$0.hadSupport == true}.prefix(20).map{$0.wonRound}.reversed()
    }
    var bias:Int {stage.map{market.bias($0,funded)} ?? 0}
    var marketSummary:String {
        guard market.window>0 else{return "2분부터 수사비 보상과 브로커·장비 요금이 12분마다 변경됩니다."}
        let left=Int(ceil(2+12*Double(market.window)-time))
        return "수사비 보상 "+Market.percent(market.grant)+" · 브로커 "+Market.percent(market.broker)+" · 내 작전비 "+Market.percent(market.gear)+" · 남은 "+String(left)+"분"
    }
    func updateMarket(){
        guard stage != nil,time>=2+12*Double(market.window) else{return}
        let correction=bias
        let proPolice=50+(police ? correction:-correction)
        market.window+=1
        market.grant=market.change(proPolice)
        market.broker=market.change(proPolice)
        market.gear=market.change(50-correction)
        if challengeIndex<2 && correction != 0 && market.random(100)<abs(correction)*2 {
            // Rotate the three cards only before their first draw, so each remains available exactly once.
            if correction>0 {eventOffset=2}
            else if eventOffset==2 {eventOffset=market.random(2)}
        }
        record("Q 시세 · "+marketSummary)
    }
    // Amounts below are exact thousands of won. No compounding from previous windows.
    func cost(_ units:Int,broker:Bool=false,side:Bool?=nil)->Int {
        let rate=broker ? market.broker:((side ?? police)==police ? market.gear:-market.gear)
        return units*10*(100+rate)
    }
    func grantValue(_ units:Int)->Int {units*10*(100+market.grant)}
    func quote(_ units:Int,broker:Bool=false)->String {
        let value=cost(units,broker:broker)
        return (value==units*1000 ? "":won(units)+" → ")+preciseWon(value)
    }
    var budget:Int {support*1000+supportChange}
    func credit(_ units:Int){
        let total=budget+grantValue(units)
        support=total/1000;supportChange=total%1000
    }
    func affordable(_ units:Int,_ cop:Bool,broker:Bool=false)->Bool {
        let amount=cost(units,broker:broker,side:cop)
        return cop ? budget>=amount:availableCash>amount
    }
    func debit(_ units:Int,_ cop:Bool,broker:Bool=false) {
        let amount=cost(units,broker:broker,side:cop)
        if cop {
            expense(amount,true)
            let remaining=budget-amount
            precondition(remaining>=0)
            support=remaining/1000;supportChange=remaining%1000
        } else {
            precondition(balance>=amount)
            payCash(amount)
        }
    }
}

// Chapter actions use the same ledger and clock as the chase. A stop can be used once per game.
extension Facility {
    struct Offer {
        let name:String,effect:String,fee:Int
        init(_ name:String,_ effect:String,_ fee:Int=0){self.name=name;self.effect=effect;self.fee=fee}
    }
    static let policeOffers:[Offer]=[
        .init("CCTV 확인","마지막 통과 지점과 방향 확인"),
        .init("목격자 확보","다음 2회 수색 성공 시 추가 수사비"),
        .init("뒷문 잠금","옥분이네 승차·뒷문 18분 차단",1),
        .init("수사비 수령","수사비 300만 원 추가"),
        .init("인상착의 확인","용의자 노출도 +25%p"),
        .init("지원팀 요청","다음 추격 포위율 40%로 시작",1),
        .init("숙박 신고망","20분간 교동 진입 시 즉시 제보",1),
        .init("변장 확인","변장 해제 후 1분 뒤 제보",1),
        .init("차량 조회","픽업 첫 정차지 확인 · 도착 즉시 식별",2),
        .init("신호 우선","15분간 새 도로 이동 시간 30% 단축",1),
        .init("개찰구 통제","반월당 승차 18분 차단",1),
        .init("상인 제보망","20분간 시민 제보 간격 3분",1),
        .init("차량 검문","도둑의 차량 탑승에 2분 추가",2)
    ]
    static let runnerOffers:[Offer]=[
        .init("교통권 구입","무료 이동 3구간 추가",1),
        .init("브로커 협상","위치 노출 · 픽업 6분 앞당김",2),
        .init("뒷문 사전 협의","열쇠 소지 시 뒷문 대기 1분",1),
        .init("비상금 회수","도주비 300만 원 추가 · 즉시 제보"),
        .init("회복 치료","다음 포위에 걸리는 시간 +30%",2),
        .init("위장 신고","경찰에게 동인동 목격 제보 전달",1),
        .init("객실 은신","잔상 삭제 · 8분간 시민 제보 차단",1),
        .init("옷 갈아입기","노출도 −30%p · 잔상 삭제",1),
        .init("골목 지도 확보","다음 추격 시작 포위율 절반",2),
        .init("급행 차량 확보","다음 3구간 이동 시간 35% 단축",2),
        .init("환승 통로 확보","승차 차단 1회 우회",1),
        .init("상인 도움","다음 추격 시작 포위율 절반"),
        .init("탑승 패스","픽업 탑승 시간 1.5분 → 0.3분",2)
    ]
    func offer(_ g:Chase)->Offer {(g.police ? Self.policeOffers:Self.runnerOffers)[node-7]}
    func info(_ g:Chase)->(String,String) {
        let o=offer(g)
        return (o.effect,o.fee==0 ? "무료":preciseWon(g.cost(o.fee)))
    }
    func unavailable(_ g:Chase)->String? {
        if !g.chapter || g.outcome != nil || g.alley != nil {return "추격 지도에서 이용하세요"}
        if g.visited.contains(node) {return "이번 판에 이미 이용했습니다"}
        if !g.rewardedStops.contains(node) && (g.focus.at != node || g.focus.progress != 0 || !g.focus.route.isEmpty) {return "입구 도착 시 기능 해금"}
        if !g.police && (g.broke || g.sleeping) {return "지금은 이용할 수 없습니다"}
        if !g.affordable(offer(g).fee,g.police) {return g.police ? "수사비 부족":"도주비 부족"}
        if !g.police {
            if g.backDoor && [8,17,19].contains(node) {return "차량 합류 작전에서만 이용 가능"}
            if node==8 && g.time+6>=g.arrival {return "픽업까지 6분 이상 필요"}
            if node==9 && g.choiceMade && !g.backDoor {return "뒷문 작전 전용"}
        }
        return nil
    }
}
extension Chase {
    func visit(_ f:Facility){
        if let reason=f.unavailable(self) {message=reason;return}
        let o=f.offer(self)
        debit(o.fee,police)
        visited.insert(f.node)
        var result=o.effect
        if police {
            switch f.node {
            case 7:
                let lastTwo=traces.suffix(2)
                if let t=lastTwo.last {
                    clue(t.place,"편의점 CCTV",t.time)
                    result="영상 · "+lastTwo.map{sites[$0.place].name}.joined(separator:" → ")+" · "+String(Int(time-t.time))+"분 전"
                }
            case 8:rivals.interviews+=2
            case 9:blocked[5]=max(time+18,blocked[5] ?? 0)
            case 10:credit(3)
            case 11:expose(25)
            case 12:rivals.ambush=true
            case 13:watchUntil=time+20
            case 14:hidden=time;nextTip=time+1
            case 15:rivals.identified=true;result="첫 정차 · "+sites[station(0)].name+" · "+arrivalClock
            case 16:rivals.greenUntil=time+15
            case 17:blocked[6]=max(time+18,blocked[6] ?? 0)
            case 18:adUntil=time+20;nextTip=min(nextTip,time+3)
            case 19:rivals.inspection=true
            default:break
            }
        } else {
            switch f.node {
            case 7:rivals.freeLegs+=3
            case 8:arrival-=6;clue(thief.at,"브로커 통화",time,seen:true)
            case 9:doorDeal=true
            case 10:cash+=3;clue(thief.at,"은행 목격",time,seen:true)
            case 11:recovered=true
            case 12:disguise(2);clue(4,"위장 신고",time)
            case 13:disguise(8)
            case 14:identity=max(0,identity-30);disguise(1)
            case 15:shortcut=true
            case 16:rivals.express+=3
            case 17:rivals.bypass=true
            case 18:rivals.sideDoor=true
            case 19:rivals.quick=true
            default:break
            }
        }
        message=f.kind+" · "+result
        record(message)
        adviceUntil=time+3
    }
}

extension Chase {
    // Only use the player's own state and reports already received.
    func streetAdvice()->(Int?,String) {
        if contact>0 {return (nil,police ? "접근 중입니다. 한 명은 다음 길목을 막으세요.":"포위 직전입니다. 빠른 길로 이동하세요.")}
        if !police && networks[Self.neighborhoods[thief.at]] != nil {return (nil,"주민 제보망 안입니다. 2분 안에 벗어나거나 변장하세요.")}
        if let exit=passageExit {return (nil,"비밀 통로로 "+sites[exit].name+"까지 즉시 이동할 수 있어요. 한 판에 한 번입니다.")}
        if adviceUntil>time {return (nil,message)}
        if (7..<20).contains(focus.goal) && !focus.route.isEmpty {
            let f=Facility.all[focus.goal-7]
            return (nil,"\(f.kind) 입구까지 \(focus.waypoints.count)구간 · "+f.offer(self).effect)
        }
        if !police && broke {return (nil,"도주비가 소진됐습니다.")}
        if !police && !readyToLeave {return (nil,prepHint)}
        if police && carKnown,let car {return (nil,"차량 확인! 다음 정차지는 "+sites[car.route[0]].name+"입니다. 승차를 막으세요.")}
        if !police && backDoor && (keyTaken || time>=25) {return (nil,doorHint)}
        if !police && !backDoor && arrival-time<10 {
            return (nil,guidance().map{"노란 원을 따라 "+sites[$0.node].name+"에서 차량을 기다리세요."} ?? "차량이 다음에 설 곳을 확인하세요.")
        }
        if police && time-reportTime<2 && reportTime>0 && !lostSight {
            return (nil,reportLabel+" · "+sites[last].name+"입니다. 한 명은 다음 길목으로 보내세요.")
        }
        if police && stakeout != nil && !backupReady {return (nil,chapterHint)}
        if police && time<2 {return (nil,"1번은 교동, 2번은 동성로로 보내세요. 3분 지키면 잠복입니다.")}
        var options=[Int]()
        if police {
            if budget<2000 {options.append(10)}
            if lostSight {options += [14,7]}
            if time>22 {options += [15,19,17]}
            if !backupReady && !rivals.ambush {options.append(12)}
            options += [7,13,18,16,11,8,9,10]
        } else {
            if balance<4000 {options.append(10)}
            if backDoor {options.append(9)}
            if identity>=30 {options.append(14)}
            if !visibleTrail.isEmpty {options.append(13)}
            if time<7 {options.append(18)}
            options += [15,16,8,19,7,11,17,12]
        }
        if focus.route.isEmpty && (7..<20).contains(focus.at) {options.insert(focus.at,at:0)}
        for n in options where !visited.contains(n) && !rewardedStops.contains(n) {
            let f=Facility.all[n-7],o=f.offer(self)
            if !affordable(o.fee,police) || (!police && backDoor && [8,17,19].contains(n)) {continue}
            return (n-7,f.kind+" · "+o.effect+"  ("+f.info(self).1+")")
        }
        return (nil,chapterHint)
    }
}

extension Chase {
    var itemEffects:[String] {
        var active=[String]()
        func timer(_ name:String,_ until:Double) {
            if until>time {active.append(name+" "+String(Int(ceil(until-time)))+"분")}
        }
        func count(_ name:String,_ left:Int) {
            if left>0 {active.append(name+" ×"+String(left))}
        }
        if police {
            timer("전광판",adUntil)
            timer("감시",watchUntil)
            timer("조명",lampUntil)
            timer("교대 지원",reliefUntil)
            timer("신호 우선",rivals.greenUntil)
            for n in blocked.keys.sorted() {timer(sites[n].name+" 차단",blocked[n] ?? 0)}
            count("탐문",rivals.interviews)
            if rivals.ambush {active.append("매복")}
            if rivals.inspection {active.append("승차 검사")}
            if rivals.identified {active.append("차량 식별")}
        } else {
            timer("유인",lureUntil)
            timer("변장",hidden)
            if cooling {timer("변장 대기",maskReady)}
            timer("가속 ×1.7",boost)
            timer("지구력",staminaUntil)
            timer("승차 패스",passUntil)
            count("급행",rivals.express)
            count("무료 이동",rivals.freeLegs)
            if recovered {active.append("회복")}
            if shortcut {active.append("지름길")}
            if doorDeal {active.append("뒷문 거래")}
            if rivals.sideDoor {active.append("옆문")}
            if rivals.bypass {active.append("차단 우회")}
            if rivals.quick {active.append("빠른 승차")}
        }
        return active
    }
}
