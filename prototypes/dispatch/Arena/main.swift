import Foundation
let shard=Int(CommandLine.arguments[1])!,shards=Int(CommandLine.arguments[2])!
#if BOOTHS
let strategy=CommandLine.arguments[3]
let sites=Set(CommandLine.arguments[4].split(separator:",").map{Int($0)!})
precondition(sites.isSubset(of:Chase.booths))
Chase.booths=sites
#endif
var form=[Bool:[Bool]]()
for origin in city.indices where origin != 0 && !exits.contains(origin) && origin%shards==shard {
for hour in [700,1420] {
for count in 2...4 {
for seat in [true,false] {
#if STAGES
let trials=Int(CommandLine.arguments[7])!
#else
let trials=18
#endif
for trial in 0..<trials {
    #if STAGES
    let crime=trial%10
    let seed=(origin*7+hour+count*3+crime*5+trial/10*11)%18
    let stage=Int(CommandLine.arguments[6])!
    let g=Chase(police:seat,level:crime,count:count,start:origin,seed:seed,startMinute:hour)
    g.setStage(stage)
    g.market.regular=form[seat] ?? [];g.market.assisted=g.market.regular
    #else
    let seed=trial
    let g=Chase(police:seat,level:7,count:count,start:origin,seed:seed,startMinute:hour)
    #endif
    #if BOOTHS
    if strategy=="drop" {g.discardPhone()}
    if strategy=="keep" {g.allowDiscard=false}
    #endif
    #if FUNDS
    let mode=CommandLine.arguments[3]
    #if STAGES
    g.startOperation((origin+count+crime+hour/60+trial/10)%2==0 ? .alley:.mobility)
    #else
    g.startOperation(mode=="alley" ? .alley:.mobility)
    #endif
    if mode=="funded" || mode=="support" {g.activateReserve()}
    #endif
    #if ROADTEST && !FUNDS
    g.allowPosts=CommandLine.arguments[3]=="posts"
    g.allowCar=CommandLine.arguments[3] != "plain"
    #endif
    #if DROP
    g.discardPhone()
    #endif
    #if KEEP
    g.allowDiscard=false
    #endif
    #if !ALLY
    g.allowCalls=false
    #endif
    #if CLOCK
    // Zero = hold during planning. At 1/2/4/8x the same two seconds elapse live.
    let liveRate=Int(CommandLine.arguments[4])!
    var reviews=0, sleepSeconds=0.0
    #if JITTER
    // A separate generator keeps gameplay rolls identical across timing policies.
    var timing=UInt64(1+origin*4096+hour*32+count*19+seed)
    #endif
    #endif
    #if HINTS
    let limit=Int(CommandLine.arguments[4])!
    let late=CommandLine.arguments[5]=="late"
    var nextHint=2.0
    #endif
    var next=0.0,wall=0.0,cards=0,items=0
    #if EXPERT
    g.expert=true
    #endif
    while g.outcome==nil && g.time<4320 {
        while let card=g.card {
            cards+=1
            var pick=0
            switch card {
            case .ring:pick=g.allowCalls && g.atBooth ? 1:0
            case .phone:pick=g.botPickup
            case .risk:pick=g.cash<7 ? 0:2
            case .office:pick=1
            case .witness:pick=0
            default:pick=g.challengeDecision(card)
            }
            if !g.affordable(g.options(card)[pick].1,seat,broker:card == .phone){pick=g.options(card).count-1}
            g.choose(pick);precondition(g.card==nil || card == .ring)
        }
        if g.restMenu {g.rest(g.balance>18 ? 4:0,hours:4)}
        if let a=g.alley {
            a.autoSprint(seat)
            if seat {a.order(a.runner)}
            else if a.target==nil || a.target==a.closedGate || a.planned.isEmpty {
                let routes=a.openGates.map{a.path(a.runner,$0,avoiding:a.occupied)}.filter{!$0.isEmpty}
                if let dest=routes.min(by:{$0.count<$1.count})?.last {a.order(dest)}
            }
        } else if g.time>=next && !g.sleeping {
            next=g.time+4
            #if CLOCK
            #if JITTER
            timing=timing &* 6364136223846793005 &+ 1442695040888963407
            next+=Double(Int((timing>>32)%61)-30)/30
            #endif
            next+=2*Double(liveRate)/Chase.secondsPerMinute
            reviews+=1
            #endif
            #if EXPERT
            g.directBot(police:seat)
            #else
            if seat {
                for c in g.cops where c.progress==0 {g.search(c.at)}
                if g.support>=2 && g.time>=g.adUntil {g.use(4);items+=1}
                g.dispatch()
            } else if !g.broke {
                if g.thief.progress==0 && g.boarding==0 {g.flee()}
                if g.cash>=7 && g.time>=g.hidden && g.cops.contains(where:{roads.containsEdge($0.at,g.thief.at)}) {g.use(0);items+=1}
                else if g.car != nil && g.cash>=6 && g.time>=g.boost {g.use(1);items+=1}
            }
            #endif
        }
        #if HINTS
        if g.time>=nextHint && g.coach.used<limit {
            nextHint=g.time+4
            if (!late || (seat ? g.carKnown:g.car != nil)) && g.requestQ(pay:{true}) {precondition(g.applyQ())}
        }
        #endif
        let dt=g.sleeping ? min(g.sleepLeft,0.25):1.0/30
        #if CLOCK
        if g.sleeping {sleepSeconds+=dt/60}
        #endif
        wall+=g.sleeping ? dt/60:dt*Chase.secondsPerMinute
        g.tick(dt)
    }
    var evaluations=0
    #if EXPERT
    evaluations=g.evaluations;items=g.uses
    #endif
    let value=g.outcome==nil ? "timeout":g.captured ? "police":"thief"
    let fields=[String(origin),city[origin].name,String(hour),String(count),seat ? "police":"thief",String(seed),value,String(g.minutes),String(format:"%.2f",wall+0.65*Double(g.encounters)),String(g.encounters),String(cards),String(items),String(evaluations)]
    #if STAGES
    form[seat,default:[]].append(g.captured==seat)
    if form[seat]!.count>20 {form[seat]!.removeFirst()}
    let metadata=[mode,String(limit),String(g.coach.used),String(g.coach.paid),String(stage),String(crime),String(g.cityEvents),String(trial),g.planChoice!.rawValue,String(g.market.window),String(g.bias)]
    print((fields+metadata).joined(separator:","))
    #elseif HINTS
    print((fields+[mode,String(limit),String(g.coach.used),String(g.coach.paid)]).joined(separator:","))
    #elseif CLOCK
    let stats=[mode,String(liveRate),String(reviews),String(format:"%.4f",sleepSeconds),String(format:"%.4f",g.time),String(g.rivals.round),String(g.rivals.wins),String(g.postHits),String(g.cameraHits),String(g.privateCalls)]
    print((fields+stats).joined(separator:","))
    #elseif FUNDS
    let extra=[g.rivals.round,g.rivals.wins,g.rivals.scoutUsed ? 1:0,g.rivals.tokenWinner.map{$0 ? 1:2} ?? 0]
    print((fields+[g.cameraHits,g.postsBuilt,g.postHits,g.vehicleTaken ? 1:0].map(String.init)+extra.map(String.init)).joined(separator:","))
    #elseif ROADTEST
    print((fields+[String(g.cameraHits),String(g.postsBuilt),String(g.postHits),g.vehicleTaken ? "1":"0"]).joined(separator:","))
    #elseif ALLY
    print((fields+[String(g.call?.option ?? -1),String(g.privateCalls),g.hasPhone ? "1":"0"]).joined(separator:","))
    #else
    print(fields.joined(separator:","))
    #endif
}
}
}
}
}
