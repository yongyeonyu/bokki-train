import Foundation
func play(_ police:Bool,_ seed:Int,_ pace:Double?,stage:Int=3,paid:Bool=false) -> (Int,Double) {
    let g=JungGu.game(police:police,seed:seed)
    g.setStage(stage)
    if paid {g.activateReserve()}
    precondition(g.funded==paid)
    g.trialPace=pace
    var wall=0.0
    let dt=Chase.chapterStep
    for step in 0..<9000 {
        if g.outcome != nil {return (g.captured==police ? 1:0,wall)}
        if g.caseOpen && g.alley==nil {g.chooseCase(police ? g.filmLead!.to:1)}
        if let a=g.alley {
            if police {a.order(a.runner)}
            else if let gate=a.openGates.min(by:{a.path(a.runner,$0).count<a.path(a.runner,$1).count}){a.order(gate)}
            if a.canSprint {a.sprint(police)}
        } else if step%120==0 {
            if police {
                g.selected=0;g.order(g.last)
                g.selected=1;g.order(g.carKnown ? g.car!.route.first!:(g.backupReady ? 3:g.stakeout ?? 3))
            } else if let dest=g.guidance()?.node {g.order(dest)}
        }
        wall+=g.wallSecondsPerMinute*dt
        g.tick(dt)
    }
    return (-1,wall)
}
var seen=Set<Int>()
let seeds=(0..<500).filter {s in
    let g=JungGu.game(police:true,seed:s)
    return seen.insert(s%12*3+g.duelRolls[3]%3).inserted
}
precondition(seeds.count==36)
if CommandLine.arguments.count==1 {
DispatchQueue.concurrentPerform(iterations:2*401){i in
    let cop=i<401, pace=Double(i%401-200)/200
    let x=seeds.map{play(cop,$0,pace).0}
    print(cop ? 1:0,Int((pace*200).rounded()),x.filter{$0==1}.count,x.filter{$0<0}.count)
}
} else {
    let first=Int(CommandLine.arguments[1])!, n=Int(CommandLine.arguments[2])!
    precondition(first>500 && n>0)
    print("stage,role,paid,target_pct,games,wins,win_pct,delta_pp,median_seconds,timeouts")
    DispatchQueue.concurrentPerform(iterations:20){i in
        let cop=i%2==0, paid=(i/2)%2==1, stage=i/4+1
        var times=[Double](),wins=0,failed=0
        for s in first..<(first+n) {
            let (w,t)=play(cop,s,nil,stage:stage,paid:paid)
            if w<0 {failed+=1} else {wins+=w;times.append(t)}
        }
        times.sort()
        let target=Market.target(stage,paid)*100, pct=100*Double(wins)/Double(n)
        let median=times.isEmpty ? 0:(times[(times.count-1)/2]+times[times.count/2])/2
        func f(_ x:Double)->String {String(format:"%.2f",x)}
        print([String(stage),cop ? "police":"thief",paid ? "yes":"no",f(target),String(n),String(wins),f(pct),f(pct-target),f(median),String(failed)].joined(separator:","))
    }
}
