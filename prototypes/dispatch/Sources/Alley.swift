import Foundation

/// Local encounter. All durations use the same simulated days as the city.
final class Alley {
    enum Phase { case chase, surround, captured, escaped }
    static let layouts=[
        [".........",".##.#.##.",".........",".#.###.#.","........."],
        [".........",".#.#.#.#.","...#.....",".#...#.#.","...#....."],
        [".........",".###.###.",".........","..#...#..","....#...."]
    ]
    let walls:Set<Int>, police:Bool
    var partnerInterval=0.32, officerFactor=1.0
    var backupAt:Double
    static let cityLayouts=[
        ["...........",".##.#.##.#.","....#......","...........",".#.##.##.#.","...#...#...","..........."],
        ["...........",".###.#.###.","...#...#...","...........",".##.#.#.##.","....#.#....","..........."],
        ["...........",".#.#.###.#.",".#.......#.","...........","..##.#.##..",".#...#...#.","..........."]
    ]
    let cols:Int,rows:Int
    var gates:[Int]
    var sideExit:Int {cols-1}
    var shortcutExit:Int {cols/2}
    var shutter:Int?
    var closedGate:Int? {elapsed>=1.4 && elapsed<3.6 ? shutter:nil}
    var openGates:[Int] {gates.filter{$0 != closedGate}}
    var sprintEnabled=false
    private var officerUsed=false,runnerUsed=false
    private var officerUntil=0.0,runnerUntil=0.0
    var canSprint:Bool {sprintEnabled && phase == .chase && (police ? !officerUsed:!runnerUsed && !immobile)}
    var sprinting:Bool {elapsed<(police ? officerUntil:runnerUntil)}
    func sprint(_ cop:Bool){
        guard sprintEnabled,phase == .chase else{return}
        if cop && !officerUsed {
            officerUsed=true;officerUntil=elapsed+0.72
            nextOfficer=min(nextOfficer,elapsed+0.12)
        } else if !cop && !runnerUsed && !immobile {
            runnerUsed=true;runnerUntil=elapsed+0.72
            nextRunner=min(nextRunner,elapsed+0.15)
        }
    }
    func autoSprint(_ cop:Bool){
        guard sprintEnabled,elapsed>0.38,phase == .chase else{return}
        if cop {
            if !officerUsed && path(officer,runner).count>=3 {sprint(true)}
        } else if !runnerUsed && (neighbors(runner).contains(officer) || elapsed>=1.0) {sprint(false)}
    }
    var officer=20, runner=22, partner=26
    var phase=Phase.chase, elapsed=0.0, held=0.0
    var nextOfficer=0.25, nextRunner=0.48, nextPartner=0.0
    var target:Int?, follow=false, immobile:Bool
    var activeBackup:Bool {elapsed>=backupAt}
    var player:Int {police ? officer:runner}
    var deadline:Double {cols==11 ? 8:6}
    init(police:Bool,layout:Int,nearby:Bool,immobile:Bool,expanded:Bool=false){
        self.police=police;self.immobile=immobile
        let maps=expanded ? Self.cityLayouts:Self.layouts
        let lines=maps[layout%maps.count]
        cols=lines[0].count;rows=lines.count
        let cells=Array(lines.joined())
        gates=[0,cells.count-1]
        runner=cells.count/2;officer=runner-2
        walls=Set(cells.indices.filter{cells[$0]=="#"})
        partner=layout%maps.count==0 ? runner+cols/2:cols/2-2
        backupAt=nearby ? 0.4:1.35
        nextPartner=backupAt+0.3
    }
    func neighbors(_ n:Int)->[Int] {
        [n-cols,n+cols,n-1,n+1].filter{(0..<cols*rows).contains($0) && abs($0%cols-n%cols)<=1 && !walls.contains($0)}
    }
    func path(_ from:Int,_ to:Int,avoiding:Set<Int>=[])->[Int] {
        var queue=[from], parent=[from:from], i=0
        while i<queue.count {
            let n=queue[i];i+=1
            if n==to {
                var p=[Int](), v=n
                while v != from {p.append(v);v=parent[v]!}
                return p.reversed()
            }
            for m in neighbors(n) where parent[m]==nil && !avoiding.contains(m) {
                parent[m]=n;queue.append(m)
            }
        }
        return []
    }
    var occupied:Set<Int> {activeBackup ? [officer,partner]:[officer]}
    var planned:[Int] {
        guard let dest=follow ? runner:target else{return []}
        return path(player,dest,avoiding:police ? []:occupied)
    }
    func order(_ n:Int){
        guard (0..<cols*rows).contains(n),!walls.contains(n),phase == .chase else{return}
        follow=police && n==runner
        target=n
    }
    private var smokeUntil=0.0
    var smokeLeft:Double {max(0,smokeUntil-elapsed)}
    func smoke(){
        phase = .chase
        held=0
        smokeUntil=elapsed+1.5
        nextOfficer=max(nextOfficer,smokeUntil)
        nextPartner=max(nextPartner,smokeUntil)
    }
    private var previousTile:Int?
    private(set) var slipped=false
    private var slipUntil=0.0
    var slipping:Bool {elapsed<slipUntil}
    var retreatTile:Int? {
        guard !police,!immobile,!slipped,phase == .chase || phase == .surround else{return nil}
        return previousTile ?? neighbors(runner).first(where:occupied.contains)
    }
    func slipBack(){
        guard let back=retreatTile else{return}
        // Trade places with a pursuer blocking the return path.
        if officer==back {officer=runner}
        else if activeBackup && partner==back {partner=runner}
        runner=back
        target=nil
        phase = .chase
        held=0
        slipped=true
        slipUntil=elapsed+0.75
        nextOfficer=max(nextOfficer,slipUntil)
        nextPartner=max(nextPartner,slipUntil)
        nextRunner=elapsed
    }
    func advance(_ dt:Double,pace:Double){
        if !slipping && smokeLeft==0 {autoSprint(!police)}
        let joining = !activeBackup && elapsed+dt>=backupAt
        elapsed+=dt
        if joining && (partner==runner || partner==officer) {
            partner=neighbors(partner).first{$0 != runner && $0 != officer} ?? partner
        }
        if phase == .surround {
            held+=dt
            if held>=0.75 {phase = .captured}
            return
        }
        if elapsed>=nextOfficer {
            nextOfficer += (elapsed<officerUntil ? 0.12:0.24)*officerFactor
            let route=police ? planned:path(officer,runner)
            if let step=route.first,step != runner, !activeBackup || step != partner {officer=step}
        }
        if elapsed>=nextPartner {
            nextPartner+=partnerInterval
            let route=path(partner,runner,avoiding:[officer])
            if let step=route.first,step != runner {partner=step}
        }
        let adjacent=neighbors(runner)
        let pinned=adjacent.contains(officer) || (activeBackup && adjacent.contains(partner))
        let backed=activeBackup && officer != partner && path(officer,runner).count<=2 && path(partner,runner).count<=2
        if !slipping && smokeLeft==0 && pinned && (backed || immobile || adjacent.allSatisfy(occupied.contains)) {
            phase = .surround;return
        }
        if !immobile && openGates.contains(runner) {phase = .escaped;return}
        if !immobile && elapsed>=nextRunner {
            nextRunner += (elapsed<runnerUntil ? 0.155:0.31)/max(0.5,pace)
            var route=planned
            if police {
                route=openGates.map{path(runner,$0,avoiding:occupied)}.filter{!$0.isEmpty}.min{$0.count<$1.count} ?? []
            }
            if let step=route.first {previousTile=runner;runner=step}
        }
        if openGates.contains(runner) || (elapsed>=deadline && !immobile) {phase = .escaped}
    }
}
