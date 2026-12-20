import Foundation

// Operate the player's controls. The opposing side always uses the shipped AI.
func play(_ cop:Bool,_ paid:Bool,_ stage:Int,_ seed:Int,_ offset:Int=0)->[Int] {
    let g=JungGu.game(police:cop,seed:seed)
    g.setStage(stage)
    if paid {g.activateReserve()}
    precondition(g.funded==paid)
    #if CALIBRATION
    if CommandLine.arguments.last=="pair" {
        g.trialPace=Chase.reactions[g.profileIndices+offset]
    } else if CommandLine.arguments.last=="sweep" {
        g.trialPace=[-1.25,-0.50,0.05,0.55,1.47][g.duelRolls[2]%5]
    }
    #endif
    var rng=UInt64(seed)
    func roll(_ limit:Int)->Int {
        rng &+= 0x9e3779b97f4a7c15
        var z=rng
        z=(z ^ (z>>30)) &* 0xbf58476d1ce4e5b9
        z=(z ^ (z>>27)) &* 0x94d049bb133111eb
        return Int((z ^ (z>>31)) % UInt64(limit))
    }
    let shop=7+roll(13),door=roll(2)==0
    let useQ=roll(3)>0,react=6+roll(7),plan=45+roll(61)
    let decoy=roll(2)==0,earlyMask=roll(2)==0
    var advice=0,signal=0,slips=0,smoke=0,lure=0,turns=0,blocks=0
    var wall=0.0,decision=0,alleyAction=0,attempted=false
    let dt=Chase.chapterStep
    for step in 0..<36000 {
        if g.outcome != nil {break}
        if let a=g.alley {
            if step>=alleyAction {
                alleyAction=step+react
                if cop {a.order(a.runner)}
                else {
                    let danger=a.phase == .surround || a.neighbors(a.runner).contains(where:a.occupied.contains)
                    if danger && !g.trickUsed {g.distract();smoke+=1}
                    else if danger && a.retreatTile != nil && a.smokeLeft==0 && g.disguisedTurn(){slips+=1}
                    let exits=a.openGates.map{($0,a.path(a.runner,$0,avoiding:a.occupied))}.filter{!$0.1.isEmpty}
                    if let gate=exits.min(by:{$0.1.count<$1.1.count}){a.order(gate.0)}
                }
                if a.canSprint {a.sprint(cop)}
            }
        } else if step>=decision {
            decision=step+plan
            if g.caseOpen {
                if cop,let lead=g.filmLead {g.chooseCase(roll(4)==0 ? lead.options[0]:lead.to)}
                if !cop && (g.thief.goal<7 || g.thief.route.isEmpty || g.time>=27) {g.chooseCase(door ? 1:0)}
            }
            for n in g.readyFacilities {
                let f=Facility.all[n-7]
                if f.unavailable(g)==nil {g.visit(f)}
            }
            if cop {
                if g.canRequestOfficer {g.requestOfficer()}
                for i in g.cops.indices {
                    g.selected=i
                    if g.focus.progress==0 {g.use(0)}
                    var dest=g.echoNode ?? g.last
                    if g.echoNode==nil,let fix=g.radar,fix.minute>g.reportTime {
                        dest=fix.point.nearest;signal+=1
                    }
                    if i==1 {
                        if g.carKnown,let car=g.car {dest=car.goal}
                        else if let stake=g.stakeout,!g.backupReady {dest=stake}
                        else if g.time<19 && !g.rewardedStops.contains(shop) {dest=shop}
                        else {dest=3}
                    } else if i==2 {dest=g.carKnown ? 5:6}
                    else if useQ,let tip=g.suggestion {dest=tip.node;g.clearSuggestion();advice+=1}
                    if g.focus.goal != dest {g.order(dest)}
                    if i>0 && g.time>g.arrival-11 && g.blocked[dest]==nil && g.pickupRoute.contains(dest) && g.affordable(3,true) {
                        g.use(2);blocks+=1
                    }
                }
            } else if !g.broke {
                var reversed=false
                let near=g.contact>0 || g.cops.contains{$0.at==g.thief.at || $0.goal==g.thief.at || $0.at==g.thief.goal}
                if g.passageExit != nil && g.time<g.arrival-12 {g.takePassage()}
                if (g.thief.goal==shop && g.time<25 && g.boost<=g.time && g.balance>9000) {g.use(1)}
                if near && (earlyMask || g.contact>0 || g.cops.contains(where:{$0.at==g.thief.goal})) && g.balance>5000 && g.hidden<=g.time && !g.cooling {
                    if g.thief.canReverse && g.cops.contains(where:{$0.at==g.thief.goal}) && g.disguisedTurn(){turns+=1;attempted=true;reversed=true}
                    else {g.use(0)}
                }
                if near && !g.trickUsed && decoy {g.distract();lure+=1}
                if g.time>g.arrival-19 && g.boost<=g.time && g.balance>7000 && g.thief.progress>0 {g.use(1)}
                if !reversed && g.time<20 && !attempted {
                    if useQ && g.time<2 {decision=step+15}
                    else {
                        var dest=shop
                        if useQ,let tip=g.suggestion {dest=tip.node;advice+=1;g.clearSuggestion()}
                        g.order(dest);attempted=true
                    }
                } else if !reversed && (g.time>=27 || g.thief.route.isEmpty || g.thief.goal<7) {
                    if let dest=g.guidance()?.node,g.thief.goal != dest {g.order(dest)}
                }
            }
        }
        let map=g.alley==nil
        wall+=g.wallSecondsPerMinute*dt
        g.tick(dt)
        if map && g.alley != nil {wall+=0.65;alleyAction=step+react}
    }
    let result=g.outcome==nil ? -1:(g.captured==cop ? 1:0)
    let mode=g.captured ? 0:(g.backDoor ? 2:1)
    let skillMask=g.visited.reduce(0){$0 | (1 << ($1-7))}
    return [seed,result,Int((wall*1000).rounded()),g.encounters,g.visited.count,g.reinforced ? 1:0,
            g.passageUsed ? 1:0,lure,smoke,slips,turns,advice,signal,blocks,mode,g.backDoor ? 1:0,skillMask,g.duelRolls[2],Int(g.timingProfile*1000)]
}

let count=Int(CommandLine.arguments[1])!
let first=CommandLine.arguments.count>2 ? Int(CommandLine.arguments[2])!:28001
print("stage,role,reserve,seed,win,wall_ms,alleys,skills,reinforcement,passage,lure,smoke,slips,masked_turns,q,radar,blocks,ending,door,skill_mask,roll,profile_milli")
// A numeric fourth argument rechecks one condition on fresh seeds.
let selected=CommandLine.arguments.count>3 ? Int(CommandLine.arguments[3]):nil
if let selected {precondition((0..<20).contains(selected))}
let lanes=selected==nil ? 1:6
DispatchQueue.concurrentPerform(iterations:selected==nil ? 20:lanes){ lane in
    let i=selected ?? lane
    let cop=i%2==0,paid=i%4>=2,stage=i/4+1
    let start=first+(selected==nil ? 0:lane)
    for seed in stride(from:start,to:first+count,by:lanes) {
        let count=CommandLine.arguments.last=="pair" ? 2:1
        for offset in 0..<count {
            let data=play(cop,paid,stage,seed,offset)
            print(([String(stage),cop ? "police":"thief",paid ? "yes":"no"]+data.map{String($0)}).joined(separator:","))
        }
    }
}
