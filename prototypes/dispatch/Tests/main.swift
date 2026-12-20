import Foundation
func respond(_ g:Chase){ if let c=g.card { g.choose(g.options(c).count-1) } }
func run(_ g:Chase,_ t:Double){for _ in 0..<Int(t*30){respond(g);g.tick(1.0/30)}}
let g=Chase(police:true,level:7,count:3,start:19,seed:2)
for n in city.indices where n != 0 {precondition(!g.plan(0,n,cop:true).isEmpty)}
g.search(19);g.search(19);precondition(g.support==5)
g.order(14);g.use(2);precondition(g.blocked[14] != nil && g.support==2)
run(g,19);precondition(g.blocked.isEmpty)
let v=Chase(police:false,level:7,count:2,start:13)
v.order(14);v.use(1);run(v,22);print(v.outcome ?? "ongoing",v.time)
let c=Chase(police:true,level:7,count:3,start:19,seed:2)
c.order(13);c.selected=1;c.order(19);c.selected=2;c.order(14);run(c,120);print(c.outcome ?? "ongoing",c.time,c.path)
for l in cases.indices {
    let a=Chase(police:true,level:l,count:3,start:19,seed:2)
    for _ in 0..<96000 where a.outcome==nil && !a.broke {respond(a);a.tick(a.sleeping ? 0.25:0.05)};precondition(a.broke || a.outcome != nil)
}
let b=Chase(police:true,level:1,count:3,start:20,seed:2)
b.cops[0].at=20;b.cops[1].at=19
run(b,0.3);precondition(b.outcome==nil && b.contact>0 && b.alley==nil)
run(b,1.7);precondition(b.alley != nil && b.outcome==nil)
b.alley!.order(22)
run(b,4);precondition(b.outcome?.contains("검거")==true)
print("OK")
let budget=Chase(police:true,level:7,count:2,start:19,seed:2)
budget.nextCount=4;budget.cash=1;budget.time=43199;budget.meal=43200;run(budget,2)
precondition(budget.cops.count==4 && budget.support==8 && budget.broke && budget.cash==0 && budget.thief.route.isEmpty)
budget.selected=3;budget.nextCount=2;budget.time=86399;run(budget,2)
precondition(budget.cops.count==2 && budget.selected==1 && budget.support==14)
let stranded=Chase(police:false,level:7,count:3,start:21)
stranded.cash=1;stranded.meal=8;run(stranded,60)
precondition(stranded.broke && stranded.outcome?.contains("검거")==true)
print("Economy OK")
let m=Chase(police:true,level:7,count:2,start:19,seed:4)
m.callMade=true;m.time=31.99;precondition(m.car==nil)
m.time=32;precondition(m.car?.at==19)
m.nextDecision=80;run(m,2);precondition(m.outcome?.contains("탈출")==true)
let lock=Chase(police:true,level:7,count:2,start:19,seed:4)
lock.callMade=true;lock.time=32;lock.nextDecision=80;lock.blocked[19]=50;run(lock,12)
precondition(lock.outcome==nil && lock.car?.at==18)
for origin in [19,10,16,21,24] {
for count in 2...4 {
    var caught=0,escaped=0,broke=0
    var durations=[Double]()
    for seed in 0..<18 {
        let a=Chase(police:true,level:7,count:count,start:origin,seed:seed)
        var next=0.0
        while a.time<4800 && a.outcome==nil {
            if let chase=a.alley {chase.order(chase.runner)} else if a.time>=next {a.dispatch();next+=4}
            respond(a);a.tick(a.sleeping ? 0.25:0.05)
        }
        if a.outcome?.contains("검거")==true {caught+=1}
        if a.outcome?.contains("탈출")==true {escaped+=1;precondition(a.time>=a.arrival+1.45)}
        if a.broke {broke+=1}
        durations.append(a.time)
    }
    precondition(caught+escaped==18)
    print(city[origin].name,count,caught,escaped,broke,Int((durations.sorted()[8]+durations.sorted()[9])/2))
}

}
let human=Chase(police:false,level:7,count:2,start:19,seed:2)
human.time=10;human.offer();precondition(human.card == .ring && human.signal==nil);human.choose(0)
human.tick(1);precondition(human.time==10)
precondition(human.signal?.option == -1 && human.canCall==false && human.quotes.count==3)
let quote=human.quotes[0],beforeCash=human.cash
human.choose(0)
precondition(human.arrival==10+Double(quote.minutes) && human.cash==beforeCash-quote.fee && human.canCall)
human.time=13;human.offer();human.order(20)
human.tick(0.05);precondition(human.thief.progress>0)
human.time=21;human.offer();let money=human.gross, priorExposure=human.identity
human.choose(0,roll:0);precondition(human.gross==money+Chase.extraLoot && human.identity==priorExposure+15)
human.finish(false)
let suite="DispatchLabTest-"+UUID().uuidString
let store=UserDefaults(suiteName:suite)!
Score(human).save(store);Score(b).save(store)
let books=Score.list(store)
precondition(books.count==2 && books[1].net==human.cash && books[0].wonRound && books[0].police)
store.removePersistentDomain(forName:suite)
let other=Chase(police:false,level:7,count:4,start:18)
other.card = .risk;other.choose(0,roll:99)
precondition(other.identity==40 && other.gross==other.cash)
precondition(elapsedText(1502)=="1일 01시간 02분")
print("Events and records OK")

let nav=Chase(police:true,level:7,count:3,start:19)
let metro=nav.link(17,18), street=nav.link(0,3)
precondition(nav.seconds(metro,true,at:0)==nav.seconds(metro,true,at:12))
precondition(nav.seconds(street,true,at:12)>nav.seconds(street,true,at:0))
precondition(nav.seconds(nav.link(0,5),true)<nav.seconds(nav.link(4,10),true))
nav.discardPhone();nav.clue(11,"시민 제보",4);nav.clue(18,"과거",1)
precondition(nav.guidance()?.node==11 && nav.recent[19] != nil)
nav.order(5);nav.cops[0]=nav.move(nav.cops[0],0.1,true)
precondition(nav.junction==5 && nav.guidance()?.route.first==5)
let ride=Chase(police:false,level:7,count:2,start:19,seed:4)
precondition(ride.guidance()==nil)
ride.callMade=true;ride.time=32;precondition(ride.guidance()?.node==19)
ride.time=38;precondition(ride.guidance()?.node==18)
ride.blocked[18]=60;precondition(ride.guidance()?.node != 18)
print("Navigation OK")
let clockTest=Chase(police:true,level:7,count:3,start:19)
clockTest.witness=true;clockTest.incomingOffered=true;clockTest.nextDecision=999
for rate in [1,2,4,8] {
    precondition(clockTest.rate==rate)
    let start=clockTest.time
    clockTest.advanceWallTime(1)
    precondition(abs(clockTest.time-start-Double(rate))<0.00001)
    clockTest.cycleRate()
}
precondition(clockTest.rate==1)
for layout in 0..<3 {
    let alley=Alley(police:false,layout:layout,nearby:false,immobile:false)
    for gate in alley.gates {precondition(!alley.path(22,gate).isEmpty)}
    alley.order(44)
    for _ in 0..<150 where alley.phase == .chase {alley.advance(0.025,pace:1.7)}
    print("Alley",layout,alley.phase)
}
let held=Alley(police:true,layout:0,nearby:true,immobile:false)
held.officer=21;held.partner=23;held.elapsed=0.41
held.advance(0.01,pace:1);precondition(held.phase == .surround)
held.advance(0.8,pace:1);precondition(held.phase == .captured)
let escapeTest=Chase(police:false,level:7,count:2,start:19)
let escapeAlley=Alley(police:false,layout:0,nearby:false,immobile:false)
escapeTest.alley=escapeAlley;escapeAlley.runner=43;escapeAlley.order(44)
run(escapeTest,0.6)
precondition(escapeTest.alley==nil && escapeTest.outcome==nil && escapeTest.thief.at != 19)
print("Pursuit OK")
let day=Chase(police:false,level:7,count:2,start:19,startMinute:700)
let night=Chase(police:false,level:7,count:2,start:19,startMinute:1420,shifts:3)
precondition(!day.night && night.closed && day.tipInterval<night.tipInterval)
precondition(night.seconds(street,true)<day.seconds(street,true))
precondition(night.transport(metro,at:0)==0 && day.transport(metro,at:0)==2)
precondition(night.shiftIndex==3 && night.untilChange==20)
night.time=19.99;night.updateClock(0.02)
precondition(night.stamp=="2일차 00:00" && night.shiftIndex==1 && night.teamEnergy(night.time)>99)
night.energy=0;night.rest(3,hours:8,roll:99)
for _ in 0..<80 {night.advanceWallTime(0.1)}
precondition(!night.sleeping && night.energy>99.99 && night.pennies==6 && !night.closed)
day.energy=0;day.updateClock(1);precondition(day.restMenu && day.compulsory)
day.rest(5,hours:4,roll:99);precondition(!day.sleeping)
let plainRisk=day.risk(2);day.hidden=20;precondition(day.risk(2)<plainRisk)
day.vehicle();day.rest(5,hours:4,roll:99);day.updateClock(10)
precondition(day.sleeping && day.cameraHits==0);day.wake(true)
day.vehicle();precondition(!day.plate && day.cameraFix==nil)
day.rest(0,hours:2,roll:0);day.updateClock(46);precondition(!day.sleeping && day.reportLabel=="숙소 신고")
print("Clock, shifts, lodging, vehicle OK")

let routing=Chase(police:true,level:7,count:2,start:19,startMinute:700)
for e in roads {
    var u=routing.move(Unit(at:e.a,route:[e.b]),0.5,true)
    let p=u.progress
    u=routing.send(u,e.a,true)
    let actual=routing.fastest(e.a,e.b,true)
    precondition(u.legKind==actual.kind)
    if [2,5,6].contains(actual.kind) {
        precondition(!u.returning && u.waypoints.first==e.b && u.goal==e.a)
        precondition(routing.move(u,0.1,true).progress>p)
    } else {
        precondition(u.returning && u.progress==p && u.waypoints==[e.a])
        precondition(routing.send(u,e.b,true).returning==false)
        precondition(routing.move(u,0.1,true).progress<p)
        let arrived=routing.move(u,0.51,true)
        precondition(arrived.at==e.a && arrived.route.isEmpty && !arrived.returning)
    }
}
precondition(routing.fastest(2,9,true).kind==5 && routing.fastest(12,13,true).kind==2)
let late=Chase(police:false,level:7,count:2,start:17,startMinute:1379)
late.order(18);late.tick(0.25);late.time=2
precondition(!late.send(late.thief,17,false).returning)
let taxi=late.move(Unit(at:17,route:[18]),0.2,false)
precondition(late.send(taxi,17,false).returning)
routing.order(3);routing.tick(0.1);routing.reverse()
precondition(routing.focus.returning && routing.film.last!.event.contains("유턴"))
precondition(b.film.contains{$0.alley != nil} && b.film.last?.event==b.outcome)
let testFilm=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
try ReplayFrame.save(b.film,to:testFilm)
let played=ReplayFrame.load(from:testFilm)
precondition(played.count==b.film.count && played.last?.minute==b.time && played.contains{$0.surrounded})
try FileManager.default.removeItem(at:testFilm)
print("Reversal and replay OK")

let hard=Chase(police:true,level:7,count:4,start:19,seed:0,startMinute:1420)
hard.expert=true
hard.kitOpen=true
hard.advanceWallTime(10);precondition(hard.time==0)
hard.kitOpen=false
hard.equip(0,side:true);hard.equip(0,side:true)
precondition(hard.support==1 && hard.lampUntil==16 && hard.uses==1)
hard.coordinate(TravelTable(hard,true))
let dispatch1=hard.cops.map{$0.goal}
let otherHard=Chase(police:true,level:7,count:4,start:19,seed:11,startMinute:1420)
otherHard.expert=true;hard.discardPhone();otherHard.discardPhone();otherHard.thief.at=1
otherHard.coordinate(TravelTable(otherHard,true))
precondition(dispatch1==otherHard.cops.map{$0.goal} && hard.evaluations>50)
hard.cash=0;hard.insolvent();hard.coordinate(TravelTable(hard,true))
precondition(hard.cops.contains{$0.goal==hard.last})
let gear=Chase(police:false,level:7,count:2,start:19,seed:0)
gear.expert=true;gear.energy=40
for i in 3...5 {gear.equip(i,side:false)}
precondition(gear.energy==75 && gear.staminaUntil==12 && gear.boardingTime==0.6 && gear.uses==3)
gear.time=19;precondition(gear.boardingTime==1.5)
for (i,t) in [11.0,26.0,39.0].enumerated(){
    gear.time=t;gear.offerChallenge();precondition(gear.card != nil)
    gear.choose(1);precondition(gear.challengeIndex==i+1 && gear.card==nil)
}
print("Strategy OK")

let callTest=Chase(police:false,level:7,count:3,start:19,seed:1)
callTest.phoneOpen=true
callTest.advanceWallTime(5)
precondition(callTest.time==0 && callTest.call==nil)
callTest.thief=Unit(at:19,route:[20,21],progress:0.75,duration:6)
callTest.hidden=30
callTest.askAlly(1)
precondition(!callTest.phoneOpen && callTest.last==20 && callTest.signal?.point.route==[20])
precondition(callTest.signal?.point.progress==0.75 && callTest.shortcut)
callTest.thief=Unit(at:21)
callTest.askAlly(1)
precondition(callTest.signal?.point.at==19 && callTest.card==nil)
callTest.time=12
precondition(callTest.signal==nil && callTest.film.last?.signal?.point.progress==0.75)
callTest.cops[0].at=21
callTest.encounter(5)
precondition(callTest.alley?.gates.contains(4)==true && !callTest.shortcut)
let early=Chase(police:false,level:7,count:2,start:19)
early.askAlly(0)
precondition(early.card == .phone && early.signal==nil && early.privateCalls==1 && early.quotes[0].minutes>0)
precondition(early.quotes[0].minutes<early.quotes[1].minutes && early.quotes[1].minutes<early.quotes[2].minutes)
early.cash=1;early.choose(0);precondition(early.card == .phone)
early.choose(3);early.time=60;precondition(!early.callMade && early.car==nil && early.cash==1)
precondition(!early.available(0) && !early.available(1))
precondition(Chase.booths.count==10)
let quiet=Chase(police:false,level:7,count:2,start:18)
quiet.time=10;quiet.offer();quiet.choose(1)
precondition(quiet.signal==nil && quiet.card==nil && !quiet.atBooth)
quiet.thief=Unit(at:19);let wallet=quiet.cash
quiet.askAlly(0);quiet.choose(2)
precondition(quiet.callMade && quiet.signal==nil && quiet.cash==wallet-1)
let original=quiet.arrival
quiet.askAlly(0);quiet.choose(1)
precondition(quiet.arrival<original && quiet.arrival>quiet.time && quiet.cash<wallet-1 && quiet.signal==nil && !quiet.canCall)
let heal=Chase(police:false,level:7,count:2,start:19)
heal.energy=20;let price=heal.cash;heal.askAlly(2);precondition(heal.cash==price-2 && heal.signal==nil)
precondition(heal.energy==20 && heal.therapyUntil==240)
heal.rest(0,hours:2,roll:99);heal.updateClock(120)
precondition(heal.energy==70 && heal.recoveryGain(180,300)==37.5)
let incoming=Chase(police:true,level:7,count:2,start:19,seed:5)
incoming.time=10;incoming.hidden=50
incoming.thief=Unit(at:19,route:[20,21],progress:0.25,duration:6)
incoming.offer()
precondition(incoming.signal?.option == -1 && incoming.signal?.point.route == [20] && incoming.card==nil)
incoming.thief=Unit(at:21);incoming.askAlly(1)
precondition(incoming.signal?.point.at==21 && incoming.shortcut)
print("Ally calls OK")

let mobile=Chase(police:false,level:7,count:2,start:18,seed:5)
precondition(mobile.hasPhone && mobile.phoneZone==18)
mobile.thief=Unit(at:18,route:[19],progress:0.6,duration:6)
precondition(mobile.phoneZone==19 && !mobile.atBooth)
mobile.discardPhone()
mobile.time=10;mobile.offer()
precondition(!mobile.hasPhone && mobile.phoneZone==nil && mobile.card==nil && !mobile.canCall)
mobile.askAlly(0);precondition(mobile.card==nil && mobile.signal==nil)
mobile.thief=Unit(at:19)
mobile.askAlly(0);precondition(mobile.card == .phone && mobile.signal==nil)
mobile.choose(2);precondition(mobile.callMade && !mobile.hasPhone)
mobile.discardPhone();precondition(!mobile.hasPhone && mobile.privateCalls==1)
let tracking=Chase(police:true,level:7,count:2,start:18)
tracking.thief=Unit(at:11);precondition(tracking.guidance()?.node==11)
tracking.discardPhone();tracking.thief=Unit(at:19)
precondition(tracking.guidance()?.node==11 && tracking.phoneZone==nil)
print("Phone tracking OK")
precondition(Chase.cameras.isSubset(of:Chase.streets))
print("Camera coverage",Chase.cameras.count,Chase.streets.count)
let patrol=Chase(police:true,level:7,count:2,start:19,seed:4)
patrol.support=10
precondition(!patrol.placePost(Corridor(17,18)) && patrol.support==10)
precondition(patrol.placePost(Corridor(11,19)))
precondition(!patrol.placePost(Corridor(19,11)) && patrol.support==10-Chase.postFee)
precondition(patrol.placePost(Corridor(9,16)) && patrol.placePost(Corridor(19,24)))
precondition(!patrol.placePost(Corridor(5,11)) && patrol.support==10-3*Chase.postFee)
patrol.time=18;patrol.tick(0.01)
precondition(patrol.posts.isEmpty)
patrol.support=0;precondition(!patrol.placePost(Corridor(5,11)) && patrol.support==0)
let cam=Chase(police:false,level:7,count:2,start:19,seed:3,startMinute:700)
cam.allowPosts=false;cam.vehicle();cam.discardPhone();cam.hidden=100
let streetEdge=cam.link(19,11)
precondition(cam.seconds(streetEdge,false)<cam.seconds(streetEdge,true))
cam.order(11)
for _ in 0..<150 where cam.cameraHits==0 {cam.tick(1.0/30)}
precondition(cam.cameraHits==1 && cam.cameraFix?.point.progress==0.5 && cam.last==11 && cam.alley==nil)
cam.vehicle();precondition(cam.plate)
cam.nextPlan=100
cam.reverse()
for _ in 0..<4 {cam.tick(1.0/30)}
precondition(cam.cameraHits==2 && cam.last==19)
let ambush=Chase(police:false,level:7,count:2,start:19,seed:0,startMinute:700)
ambush.discardPhone();ambush.nextPlan=100;ambush.hidden=99;ambush.evadeUntil=99
ambush.vehicle();ambush.order(24)
precondition(ambush.placePost(Corridor(24,19)))
for _ in 0..<150 where ambush.alley==nil {ambush.tick(1.0/30)}
precondition(ambush.postHits==1 && ambush.alley != nil && ambush.outcome==nil && ambush.cameraHits==0)
let train=Chase(police:false,level:7,count:2,start:12,seed:2,startMinute:700)
train.thief=Unit(at:12,route:[13],progress:0.6,duration:5,legKind:2)
precondition(train.placePost(Corridor(12,13)))
train.checkCrossing(Unit(at:12,route:[13],progress:0.4,duration:5,legKind:2))
precondition(train.alley==nil)
try ReplayFrame.save(ambush.film,to:testFilm)
precondition(ReplayFrame.load(from:testFilm).last?.posts?.count==1)
try ReplayFrame.save(cam.film,to:testFilm)
precondition(ReplayFrame.load(from:testFilm).last?.camera != nil)
try FileManager.default.removeItem(at:testFilm)
print("Road surveillance OK")
let ghost=Chase(police:false,level:7,count:3,start:19,seed:1)
ghost.discardPhone()
ghost.nextPlan=100;ghost.nextTip=0;ghost.order(24)
ghost.tick(0.03)
precondition(ghost.echoLeft==2 && ghost.echoes.last?.b==24)
ghost.tick(1.8)
precondition(ghost.echoes.count>=2 && ghost.echoLeft<2)
let left=ghost.echoLeft
ghost.reverse();ghost.tick(0.2)
precondition(ghost.echoLeft<left)
let ghostCash=ghost.cash
ghost.use(0)
precondition(ghost.echoes.isEmpty && ghost.echoLeft==0 && ghost.lostSight && ghost.cash==ghostCash-2)
precondition(ghost.film.last?.echoes==nil && ghost.film.contains{$0.echoes != nil})
ghost.tick(0.25);precondition(ghost.echoes.isEmpty)
let fade=Chase(police:true,level:7,count:2,start:19,seed:1)
fade.discardPhone()
fade.clue(19,"목격자 확인",0,seen:true)
fade.thief=Unit(at:19,route:[24,25])
precondition(fade.echoes.last?.b==19)
for n in [24,25] {
    let prior=fade.thief
    fade.thief=Unit(at:n,route:n==24 ? [25]:[])
    fade.followSteps(prior)
    if n==24 {precondition(fade.echoLeft==1 && fade.guidance()?.node==24)}
}
precondition(fade.echoes.isEmpty && fade.echoLeft==0)
fade.clue(25,"시민 제보",0,seen:true)
fade.disguise(14)
precondition(fade.guidance()==nil && fade.recent.isEmpty)
fade.clue(19,"탐문 결과",0)
precondition(fade.echoes.isEmpty)
let exact=Chase(police:false,level:7,count:3,start:18,seed:4)
exact.askAlly(1)
exact.clue(18,"목격자 확인",0,seen:true);exact.use(0)
precondition(exact.echoes.isEmpty && exact.signal != nil && exact.phoneZone==18)
try ReplayFrame.save(ghost.film,to:testFilm)
let ghostFrames=ReplayFrame.load(from:testFilm)
precondition(ghostFrames.contains{$0.echoes != nil} && ghostFrames.last?.echoes==nil)
try FileManager.default.removeItem(at:testFilm)
print("Sighting trail OK")

for humanPolice in [true,false] {
    for stage in 0...2 {
        for cop in 0...1 {
            for runner in 0...1 {
                let g=Chase(police:humanPolice,level:7,count:3,start:19,seed:3)
                g.startOperation(.mobility)
                g.time=30;g.rivals.round=stage;g.offerShowdown()
                precondition(g.card == .duel && g.options(.duel).count==2)
                g.rivals.opponent=humanPolice ? runner:cop
                g.tick(1);precondition(g.time==30)
                g.choose(humanPolice ? cop:runner)
                precondition(g.card==nil && g.rivals.round==stage+1)
                let policeWin=cop==runner
                precondition(g.rivals.wins==(policeWin==humanPolice ? 1:0))
                switch (stage,policeWin,runner) {
                case (0,true,0):precondition(g.rivals.greenUntil==40)
                case (0,true,_):g.beginPursuit(false,"시험",19);precondition(g.alley!.activeBackup)
                case (0,false,0):
                    precondition(g.rivals.express==3)
                    _=g.move(Unit(at:19,route:[24]),0.1,false)
                    precondition(g.rivals.express==2)
                case (0,false,_):g.beginPursuit(false,"시험",19);precondition(g.alley!.gates.contains(8))
                case (1,true,0):precondition(g.identity==25 && g.echoLeft==2)
                case (1,true,_):
                    let prior=g.support;g.search(19);precondition(g.support==prior+3 && g.rivals.interviews==1)
                case (1,false,0):precondition(g.identity==0)
                case (1,false,_):precondition(g.rivals.freeLegs==4)
                case (2,true,0):precondition(g.boardingTime==3.5)
                case (2,true,_):g.callMade=true;g.time=g.arrival;precondition(g.carKnown)
                case (2,false,0):precondition(g.boardingTime==0.3)
                default:g.blocked[19]=50;precondition(g.canBoard(19))
                }
            }
        }
    }
    let r=Chase(police:humanPolice,level:7,count:3,start:19,seed:4)
    r.startOperation(.alley);r.time=3;r.offerShowdown()
    let initial=r.cash+r.support
    r.scout();r.scout()
    precondition(r.rivals.scanned && r.cash+r.support==initial-(humanPolice ? 1:2))
    r.choose(r.recommendedLane)
    precondition(r.rivals.wins==1 && r.rivals.scoutUsed && !r.rivals.scanned)
    r.time=8;r.updateRace()
    let prize=r.rivals.token!
    if humanPolice {r.cops[0].at=prize} else {r.thief.at=prize}
    r.updateRace();precondition(r.rivals.token==nil && r.rivals.tokenWinner==humanPolice)
    r.beginPursuit(false,"시험",prize)
    let a=r.alley!
    precondition(a.canSprint);r.sprint();precondition(a.sprinting && !a.canSprint)
    a.shutter=0;a.elapsed=1.5
    precondition(!a.openGates.contains(0) && a.openGates.contains(44))
    a.elapsed=3.61;precondition(a.openGates.contains(0) && !a.sprinting && !a.canSprint)
}
print("Rivals OK")

do {
    for police in [true,false] {
        let g=Chase(police:police,level:7,count:3,start:19,seed:0)
        g.startOperation(.mobility)
        let team=g.cops.map{$0.waypoints},runner=g.thief.route, cash=g.cash, budget=g.support
        let tip=g.previewQ()!
        precondition(g.requestQ(pay:{fatalError("free hint charged")}))
        precondition(!g.requestQ(pay:{true}))
        precondition(team==g.cops.map{$0.waypoints} && runner==g.thief.route)
        precondition(g.applyQ() && !g.applyQ())
        precondition((police ? g.cops:[g.thief]).map{$0.waypoints}==tip.units.map{$0.waypoints})
        precondition(g.cash==cash && g.support==budget && g.time==0 && g.evaluations==0)
        precondition(Score(g).funded==false)
        g.time=2
        precondition(g.previewQ()==nil)
    }
    let g=Chase(police:true,level:7,count:3,start:19,seed:0)
    g.discardPhone()
    let a=g.previewQ()!.directions
    g.thief=Unit(at:3)
    precondition(g.previewQ()!.directions==a)
    precondition(g.requestQ(pay:{false}))
    g.time+=1
    precondition(!g.applyQ())
    print("PASS Q preview, visibility, orders and expiry")
}

do {
    func fingerprint(_ t:Mediator.Tip)->String {
        [t.outlook,t.first.directions,t.second.directions,String(t.first.contact),String(t.second.contact)].joined(separator:"/")
    }
    for police in [true,false] {
        for seed in 0..<18 {
            let g=Chase(police:police,level:7,count:2+seed%3,start:19,seed:seed)
            g.startOperation(.mobility)
            g.callMade=true;g.arrival=10;g.time=20
            let film=g.film.count,energy=g.energy,cash=g.cash,budget=g.support
            guard let t=g.previewQ() else {continue}
            precondition(!t.outlook.isEmpty && fingerprint(t)==fingerprint(g.previewQ()!))
            precondition(t.first.units.map{$0.waypoints} != t.second.units.map{$0.waypoints})
            for p in [t.first,t.second] {
                precondition((0...100).contains(p.contact))
                for unit in p.units {
                    var from=unit.at
                    for n in unit.route {precondition(roads.containsEdge(from,n));from=n}
                }
            }
            precondition(g.film.count==film && g.energy==energy && g.cash==cash && g.support==budget && g.time==20)
            precondition(g.requestQ(pay:{fatalError()}))
            precondition(g.applyQ(second:true))
            precondition((police ? g.cops:[g.thief]).map{$0.waypoints}==t.second.units.map{$0.waypoints})
            precondition(!g.applyQ() && g.coach.used==1 && g.film.count==film+1)
        }
    }
    let g=Chase(police:true,level:7,count:3,start:19,seed:0)
    g.discardPhone()
    let original=fingerprint(g.previewQ()!)
    g.thief=Unit(at:3,route:[10]);g.callMade=true;g.arrival=45
    precondition(original==fingerprint(g.previewQ()!))
    print("PASS Q256 deterministic comparison, alternative, public information and preview isolation")
}

do {
    for police in [true,false] {
        var previous=0.0
        for stage in 1...5 {
            let g=Chase(police:police,level:0,count:3,start:19,seed:1)
            g.setStage(0);g.setStage(6);precondition(g.stage==nil)
            g.setStage(stage);g.startOperation(.mobility);g.setStage(1)
            precondition(g.stage==stage && g.expert && g.rivals.freeLegs==3)
            let strength=g.tacticalPower(!police,.alley)
            precondition(strength>previous);previous=strength
            let base=g.tacticalPower(police,.mobility)
            g.activateReserve()
            precondition(g.tacticalPower(police,.mobility)>base && g.tacticalPower(!police,.alley)==strength)
            let data=try! JSONEncoder().encode(Score(g))
            let saved=try! JSONDecoder().decode(Score.self,from:data)
            precondition(saved.stage==stage && saved.funded==true)
            g.time=9;g.offerChallenge()
            precondition(g.card == .crossing)
            let support=g.support,cash=g.cash
            _=g.ruling(.duel);_=g.ruling(.crossing)
            precondition(g.support==support && g.cash==cash && !g.rivals.scoutUsed && g.coach.used==0)
            g.tick(1);precondition(g.time==9)
            g.choose(0)
            precondition(g.cityEvents==1 && g.card==nil)
            if police {precondition(g.support==support-1 && g.rivals.greenUntil==17)}
            else {precondition(g.cash==cash-1 && g.rivals.express==2)}
            g.time=14;g.offerChallenge();g.choose(1)
            g.time=20;g.offerChallenge();precondition(g.card == .relay)
            g.choose(0)
            precondition(g.cityEvents==2 && (police ? g.rivals.ambush:g.rivals.sideDoor))
            g.beginPursuit(false,"test",19)
            precondition(police ? g.alley!.backupAt==0:g.alley!.gates.contains(8))
            let b=Chase(police:police,level:7,count:4,start:19,seed:1)
            b.setStage(stage);b.startOperation(.alley)
            precondition(b.rivals.freeLegs==0)
            b.time=9;b.support=0;b.cash=1;b.offerChallenge()
            b.choose(0);precondition(b.card == .crossing && b.cityEvents==0)
            b.choose(1)
            precondition(police ? b.nextTip<=11:b.hidden>=15)
            b.card = .relay;b.choose(1)
            precondition(police ? b.adUntil>=24:b.rivals.freeLegs==3)
            precondition(Score(b).funded==false)
        }
    }
    print("PASS ranks, difficulty, Q arbitration, city events, funding, stage records")
}

do {
    precondition(won(0)=="0원" && won(1)=="100만 원" && won(10)=="1,000만 원" && won(100)=="1억 원")
    precondition(preciseWon(1200)=="120만 원" && preciseWon(6)=="6,000원")
    var high=0
    for n in city.indices where n != 0 && !exits.contains(n) {
        for c in cases.indices {
            let g=Chase(police:false,level:c,count:3,start:n,seed:0)
            g.setStage(3);g.startOperation(.mobility)
            let base=g.gross
            precondition(base<=40 && base==Chase.reward(n,cases[c]))
            g.activateReserve();g.card = .risk;g.choose(0,roll:0)
            high=max(high,g.gross)
            precondition(g.gross==base+10 && g.gross<=50 && g.escapeMoney==g.gross*1000)
        }
    }
    precondition(high==50)
    for pct in [-30,-25,-20,-15,-10,10,15,20,25,30] {
        let g=Chase(police:false,level:7,count:3,start:19,seed:0)
        g.market.broker=pct;g.market.gear=pct;g.market.grant=pct
        let before=g.balance
        g.quotes=[(minutes:9,fee:3)];g.bookPickup(0)
        let price=3*10*(100+pct)
        precondition(g.balance==before-price && g.callMade)
        g.use(0)
        precondition(g.balance==before-price-20*(100+pct))
        let total=g.budget
        g.credit(2);g.debit(1,true)
        precondition(g.budget==total+20*(100+pct)-10*(100-pct))
        let priceNow=g.balance
        g.setStage(2);g.time=14;g.updateMarket()
        precondition(g.balance==priceNow && g.arrival==9)
    }
    let g=Chase(police:true,level:7,count:3,start:19,seed:0)
    g.setStage(3);g.startOperation(.mobility)
    precondition(g.bias==0)
    g.market.regular=Array(repeating:false,count:20)
    precondition(g.bias==25)
    g.market.regular=Array(repeating:true,count:20)
    precondition(g.bias == -25)
    g.activateReserve();precondition(g.bias==0)
    g.time=1.99;g.updateMarket();precondition(g.market.window==0)
    g.time=2;g.updateMarket();g.updateMarket();precondition(g.market.window==1)
    let start=g.budget
    for n in 1...50 {
        g.time=Double(n*12+2);g.updateMarket()
        precondition([g.market.gear,g.market.broker,g.market.grant].allSatisfy{[10,15,20,25,30].contains(abs($0))})
        precondition(g.budget==start && g.market.window==n+1)
    }
    let r=Score(g)
    var legacy=try! JSONSerialization.jsonObject(with:JSONEncoder().encode(r)) as! [String:Any]
    legacy.removeValue(forKey:"wonLedger");legacy.removeValue(forKey:"hadSupport")
    let old=try! JSONDecoder().decode(Score.self,from:JSONSerialization.data(withJSONObject:legacy))
    precondition(old.archived && old.grossKRW==10*r.grossKRW)
    let formGame=Chase(police:true,level:7,count:3,start:19,seed:0)
    formGame.setStage(3)
    formGame.useHistory(Array(repeating:old,count:10)+Array(repeating:r,count:21))
    precondition(formGame.market.regular.isEmpty && formGame.market.assisted.count==20)
    print("PASS KRW caps, archive, adaptive rate bounds, booking, grants and payment isolation")
}

do {
    var normal=Market(seed:2026),up=normal,down=normal
    var seen=Set<Int>(),regularExtreme=0,upExtreme=0,downExtreme=0
    for _ in 0..<10000 {
        let n=normal.change(50),a=up.change(75),b=down.change(25)
        seen.insert(n)
        if abs(n)==30 {regularExtreme+=1}
        if a==30 {upExtreme+=1}
        if b == -30 {downExtreme+=1}
    }
    precondition(seen==Set([-30,-25,-20,-15,-10,10,15,20,25,30]))
    precondition((650...950).contains(regularExtreme))
    precondition(upExtreme>regularExtreme && downExtreme>regularExtreme)
    let g=Chase(police:true,level:7,count:3,start:19,seed:0)
    for rate in [-30,30] {
        g.market.gear=rate;g.market.broker=rate;g.market.grant=rate
        precondition(g.cost(2)+g.cost(2,side:false)==4000)
        precondition(g.grantValue(1)==1000+rate*10)
        precondition(g.quote(2,broker:true)==(rate==30 ? "200만 원 → 260만 원":"200만 원 → 140만 원"))
    }
    print("PASS ±30% price range and corrective direction",regularExtreme,upExtreme,downExtreme)
}

do {
    for stage in 1...5 {
        let free=0.75-0.125*Double(stage-1)
        let paid=0.90-0.10*Double(stage-1)
        precondition(abs(Market.target(stage,false)-free)<1e-9)
        precondition(abs(Market.target(stage,true)-paid)<1e-9)
        for police in [true,false] {
            for plan in Chase.Plan.allCases {
                let g=Chase(police:police,level:7,count:3,start:19,seed:0)
                g.setStage(stage);g.startOperation(plan)
                let initial=g.escapeMoney
                let normal=Chase.Plan.allCases.map{g.tacticalPower(police,$0)}
                g.market.regular=Array(repeating:true,count:20)
                precondition(g.bias<0)
                g.activateReserve()
                precondition(g.bias==0 && !g.escapePass && g.escapeMoney==initial)
                for (i,tactic) in Chase.Plan.allCases.enumerated() {
                    precondition(g.tacticalPower(police,tactic)>normal[i])
                }
                g.beginPursuit(false,"test",19)
                precondition(g.alley?.gates.contains(4)==false)
            }
        }
    }
    print("PASS common stage targets, reserve effects and independent broker exit")
}

// Story map, delayed clues, chapter-only scores, and all 12 getaway patterns.
do {
    let key="JungGuTests."+UUID().uuidString
    let store=UserDefaults(suiteName:key)!
    defer { store.removePersistentDomain(forName:key) }
    let sample=JungGu.game(police:true,seed:0)
    precondition(sample.cops.allSatisfy{$0.at==0} && sample.sites[0].name=="대구중부경찰서")
    precondition(sample.sites[1].y < sample.sites[0].y && sample.sites[6].y > sample.sites[0].y)
    for e in sample.paths {
        let points=JungGu.street(e.a,e.b)
        precondition(points.first==JungGu.district.nodes[e.a] && points.last==JungGu.district.nodes[e.b])
        precondition(points==Array(JungGu.street(e.b,e.a).reversed()))
        precondition(points.count>2 && JungGu.lengths[e.corridor]!>0)
    }
    for i in JungGu.route.indices {
        precondition(sample.paths.containsEdge(sample.station(i),sample.station(i+1)))
    }
    precondition(sample.seconds(sample.link(0,3),true)<sample.seconds(sample.link(0,2),true))

    for a in sample.sites.indices {
        for b in sample.sites.indices where a != b {
            let route=sample.plan(a,b,cop:true)
            precondition(route.last==b && route.allSatisfy(sample.sites.indices.contains))
        }
    }
    for correct in [true,false] {
        let patrol=JungGu.game(police:true,seed:2)
        for _ in 0..<245 {patrol.tick(0.05)}
        guard let lead=patrol.filmLead,patrol.caseOpen else {fatalError("missing film")}
        let wrong=lead.options.first{$0 != lead.to}!
        precondition(lead.arrow(wrong) != lead.arrow(lead.to))
        patrol.chooseCase(correct ? lead.to:wrong)
        patrol.chooseCase(lead.to)
        precondition(!patrol.caseOpen && patrol.stakeout==(correct ? lead.to:nil))
        patrol.thief=Unit(at:lead.to);patrol.cops[0]=Unit(at:lead.to)
        patrol.contact=0.99;patrol.encounter(0.5)
        precondition(patrol.alley != nil && patrol.stakeout==nil)
        if correct {precondition(patrol.alley?.backupAt==0)}
    }
    let door=JungGu.game(police:false,seed:0)
    door.setStage(2) // Stage 3+ AI may set its own blockade before the manual blockade below.
    door.nextPlan=999
    for _ in 0..<245 {door.tick(0.05)}
    door.chooseCase(1);door.chooseCase(0)
    precondition(door.backDoor && door.guidance()?.node==6)
    door.thief=Unit(at:2,route:[3],progress:0.99,duration:1);door.tick(0.05)
    precondition(!door.readyToLeave)
    door.thief=Unit(at:3,route:[6],progress:0.99,duration:1);door.time=51;door.tick(0.05)
    precondition(door.readyToLeave)
    precondition(!door.keyTaken)
    door.time=52;door.tick(0.05)
    precondition(door.keyTaken && door.last==6 && door.guidance()?.node==5)
    door.thief=Unit(at:5);door.time=71;door.tick(0.05)
    precondition(door.boarding==0)
    door.time=72;door.tick(0.05)
    precondition(door.boarding>0 && door.car==nil && !door.carKnown)
    door.blocked[5]=74;door.tick(0.05)
    precondition(door.boarding==0)
    door.time=75
    for _ in 0..<61 {door.tick(0.05)}
    precondition(door.outcome != nil && !door.captured)
    let snapshot=JungGu.game(police:false,seed:0)
    snapshot.order(4)
    snapshot.tick(0.02)
    for _ in 1...450 {snapshot.tick(0.02)}
    precondition(!snapshot.videoDelivered && snapshot.videoPoint==4)
    snapshot.thief=Unit(at:5)
    for _ in 1...150 {snapshot.tick(0.02)}
    precondition(snapshot.videoDelivered && snapshot.videoPoint==4 && snapshot.last==4)
    precondition(snapshot.reportTime==9 && snapshot.echoNode==nil)
    let url=FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
    try ReplayFrame.save(snapshot.film,to:url)
    precondition(ReplayFrame.load(from:url).first?.chapter==true)
    try FileManager.default.removeItem(at:url)
    for police in [true,false] {
        for stage in 1...5 {
            let match=JungGu.game(police:police,seed:1123)
            match.setStage(stage)
            precondition(match.stage==stage && !match.expert && !match.funded)
            let free=match.pursuitPace
            let before=match.escapeMoney
            match.activateReserve()
            precondition(match.funded && !match.canFund && match.escapeMoney==before)
            precondition(police ? match.pursuitPace<=free:match.pursuitPace>=free)
            let score=Score(match)
            precondition(score.stage==stage && score.hadSupport==true)
        }
    }
    for usePlan in [false,true] {
        for police in [true,false] {
            var durations=[Double](),wins=0
            let samples=48
            for seed in 0..<samples {
                let match=JungGu.game(police:police,seed:seed)
                guard match.cops.count==2 && match.callMade && match.phoneZone==nil else{fatalError()}
                var wall=0.0
                for step in 0..<9000 {
                    if match.outcome != nil {break}
                    if usePlan && match.caseOpen && match.alley==nil {match.chooseCase(police ? match.filmLead!.to:1)}
                    precondition(match.card==nil && match.market.window==0 && match.rivals.token==nil)
                    if match.canRequestOfficer {match.requestOfficer()}
                    if let a=match.alley {
                        if !police && a.phase == .surround {
                            if !match.trickUsed {match.distract()}
                            else {_=match.disguisedTurn()}
                        }
                        if police {a.order(a.runner)}
                        else if let gate=a.openGates.min(by:{a.path(a.runner,$0).count<a.path(a.runner,$1).count}){a.order(gate)}
                        if a.canSprint {a.sprint(police)}
                    } else if step%120==0 {
                        if police {
                            if match.reinforced {match.selected=2;match.order(6)}
                            match.selected=0;match.order(match.echoNode ?? match.last)
                            match.selected=1;match.order(match.carKnown ? match.car!.route.first!:(match.backupReady ? 3:match.stakeout ?? 3))
                        } else if let dest=match.guidance()?.node {match.order(dest)}
                    }
                    wall+=match.wallSecondsPerMinute*Chase.chapterStep
                    match.tick(Chase.chapterStep)
                }
                precondition(match.outcome != nil && match.path.allSatisfy(match.sites.indices.contains))
                let score=Score(match)
                if score.wonRound {wins+=1}
                if !usePlan && seed<12 {score.save(store,key:JungGu.recordKey)}
                durations.append(wall)
            }
            precondition(wins>0 && wins<samples,"stage 3 \(police) \(usePlan) wins \(wins)/\(samples)")
            let ordered=durations.sorted()
            print("JungGu",usePlan ? "Q":"standard",police ? "police":"thief",wins,"wins, median seconds",(ordered[samples/2-1]+ordered[samples/2])/2)
        }
    }
    precondition(Score.list(store).isEmpty && Score.list(store,key:JungGu.recordKey).count==24)
}
