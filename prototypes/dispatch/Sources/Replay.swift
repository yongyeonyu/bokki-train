import Foundation

struct ReplayFrame:Codable {
    let chapter:Bool?
    let closedGate:Int?
    let alleyColumns:Int?
    let prize:Int?,sideDoor:Bool?
    let echoes:[Chase.Echo]?
    let posts:[Corridor:Double]?,camera:Chase.Call?
    let signal:Chase.Call?,shortcut:Bool?
    let minute:Double, stamp:String, night:Bool, cops:[Unit], thief:Unit, car:Unit?
    let clue:Int, event:String, bed:Int?, alley:[Int]?, surrounded:Bool
    init(_ g:Chase,_ text:String){
        chapter=g.chapter ? true:nil
        closedGate=g.alley?.closedGate;alleyColumns=g.alley?.cols
        prize=g.rivals.token;sideDoor=g.alley.map{$0.gates.contains($0.sideExit)}
        let trail=g.visibleTrail;echoes=trail.isEmpty ? nil:trail
        posts=g.posts;camera=g.cameraFix
        signal=g.signal;shortcut=g.alley.map{$0.gates.contains($0.shortcutExit)}
        minute=g.time;stamp=g.stamp;night=g.night;clue=g.last;event=text;bed=g.bed
        cops=g.cops;thief=g.thief;car=g.car
        alley=g.alley.map {[$0.officer,$0.runner,$0.activeBackup ? $0.partner : -1,g.thief.at+g.encounters]}
        surrounded=g.alley?.phase == .surround
    }
    static var url:URL {
        FileManager.default.urls(for:.documentDirectory,in:.userDomainMask)[0].appendingPathComponent("last-daegu-replay.plist")
    }
    static func save(_ frames:[ReplayFrame],to url:URL=Self.url)throws{
        let encoder=PropertyListEncoder()
        encoder.outputFormat = .binary
        try encoder.encode(frames).write(to:url,options:.atomic)
    }
    static func load(from url:URL=Self.url)->[ReplayFrame] {
        guard let data=try? Data(contentsOf:url) else{return []}
        return (try? PropertyListDecoder().decode([ReplayFrame].self,from:data)) ?? []
    }
}

extension Chase {
    func record(_ event:String){film.append(ReplayFrame(self,event))}
    func sampleReplay(){
        guard let frame=film.last else{return}
        if let result=outcome {record(result);return}
        if let a=alley {
            if frame.alley==nil {record("골목 추격 시작");return}
            if !frame.surrounded && a.phase == .surround {record("포위 성공");return}
        }
        if frame.car==nil && car != nil {record("브로커 차량 등장");return}
        if frame.bed != bed || (frame.alley != nil && alley==nil) || time-frame.minute >= (sleeping ? 8:0.12) {
            record("")
        }
    }
}
