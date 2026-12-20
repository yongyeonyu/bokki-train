import Foundation

// Each match has three simultaneous decisions. The opponent commits before the card opens.
enum Showdown:Int,CaseIterable {
    case junction, crowd, pickup
    var title:String {
        switch self {
        case .junction:return "갈림길에서 사라진 용의자"
        case .crowd:return "야시장에 쏠린 시선"
        case .pickup:return "브로커의 마지막 연락"
        }
    }
    var lanes:[String] {
        switch self {
        case .junction:return ["큰길","골목"]
        case .crowd:return ["광장","상가"]
        case .pickup:return ["승차장","회차로"]
        }
    }
    func reward(_ police:Bool,_ lane:Int)->String {
        switch (self,police) {
        case (.junction,true):return lane==0 ? "신호 우선 · 10분간 형사 도로 이동 시간 −30%":"매복 · 다음 골목 지원 즉시 합류"
        case (.junction,false):return lane==0 ? "급행 · 다음 도로 3구간 이동 시간 −35%":"샛길 · 다음 골목에 옆문 추가"
        case (.crowd,true):return lane==0 ? "공개 수배 · 특정률 +20, 현장 목격":"탐문망 · 다음 수색 성공 2회에 기본 수사비 각 +\(won(2))"
        case (.crowd,false):return lane==0 ? "인파 · 특정률 −20, 기존 잔상 제거":"보관함 · 다음 이동 4구간 비용 면제"
        case (.pickup,true):return lane==0 ? "승차 검사 · 다음 승차에 2분 추가":"차량 식별 · 브로커 등장 즉시 경로 공개"
        case (.pickup,false):return lane==0 ? "빠른 합류 · 승차까지 0.3분":"우회 계약 · 첫 승차 차단 지점 통과"
        }
    }
}
struct RivalState {
    var round=0,opponent=0,hint=0,wins=0
    var greenUntil=0.0,express=0,freeLegs=0,interviews=0
    var ambush=false,sideDoor=false,inspection=false,identified=false,quick=false,bypass=false
    var token:Int?,tokenEnds=0.0,tokenWinner:Bool?
    var flash="",flashUntil=0.0
    var scoutUsed=false,scanned=false
    var raceStarted=false,bypassInUse=false
    var match:Showdown {Showdown(rawValue:min(round,2))!}
}

extension Chase {
    func announce(_ text:String){
        rivals.flash=text;rivals.flashUntil=time+3
        message=text;record(text)
    }
    func offerShowdown(){
        guard planChoice != nil,card==nil,rivals.round<3,boarding==0,contact==0,
              time >= [3.0,16,29][rivals.round] else{return}
        let round=rivals.round
        // Unrelated to the hidden direction and pickup station in live play.
        let roll=duelRolls[round]
        rivals.opponent=roll%2
        rivals.hint=roll/2%10<6 ? rivals.opponent:1-rivals.opponent
        card = .duel
    }
    var canScout:Bool {card == .duel && !rivals.scoutUsed && affordable(police ? 1:2,police)}
    func scout(){
        guard canScout else{return}
        debit(police ? 1:2,police)
        rivals.scanned=true;rivals.scoutUsed=true
        record("정보원 확인 · "+rivals.match.lanes[rivals.opponent])
    }
    var recommendedLane:Int {
        let lane=rivals.scanned ? rivals.opponent:rivals.hint
        return police ? lane:1-lane
    }
    func resolveShowdown(_ pick:Int){
        let scene=rivals.match
        let cop=police ? pick:rivals.opponent
        let runner=police ? rivals.opponent:pick
        let policeWin=cop==runner
        let won=policeWin==police
        if won {rivals.wins+=1}
        rivals.scanned=false
        rivals.round+=1
        switch (scene,policeWin,runner) {
        case (.junction,true,0):rivals.greenUntil=time+10
        case (.junction,true,_):rivals.ambush=true
        case (.junction,false,0):rivals.express=3
        case (.junction,false,_):rivals.sideDoor=true
        case (.crowd,true,0):
            expose(20);clue(thief.at,"광장 목격",time,seen:true)
        case (.crowd,true,_):rivals.interviews=2
        case (.crowd,false,0):
            identity=max(0,identity-20);disguise(max(0,hidden-time))
        case (.crowd,false,_):rivals.freeLegs=4
        case (.pickup,true,0):rivals.inspection=true
        case (.pickup,true,_):rivals.identified=true
        case (.pickup,false,0):rivals.quick=true
        case (.pickup,false,_):rivals.bypass=true
        }
        let effect=scene.reward(policeWin,runner)
        announce((won ? "승부 성공":"승부 실패")+" · 상대 "+scene.lanes[rivals.opponent]+" · "+effect)
    }
    func duelDecision()->Int {
        // No access to the committed opponent pick. Weigh the public hint and situational value.
        if canScout && (rivals.round==2 || rivals.round==1 && (police ? support>=3:cash>10)) {
            scout()
            return recommendedLane
        }
        switch rivals.match {
        case .junction:
            if !police && energy<45 {return 1}
            if police && encounters>0 {return 1}
        case .crowd:
            if !police && cash<=6 {return 1}
            if police && support==0 {return 1}
        case .pickup:
            if !police && !blocked.isEmpty {return 1}
            if police && carKnown {return 0}
        }
        return recommendedLane
    }
    func updateRace(){
        guard planChoice != nil,!broke else{return}
        if !rivals.raceStarted && time>=8 {
            rivals.raceStarted=true
            let sites=[3,5,9,10,11,16,17,18,19,23,24].filter{$0 != origin}
            rivals.token=sites[duelRolls[3]%sites.count]
            rivals.tokenEnds=time+12
            announce("분실 가방 · "+city[rivals.token!].name+" 먼저 도착하면 보상")
        }
        guard let n=rivals.token else{return}
        if time>=rivals.tokenEnds {rivals.token=nil;announce("가방 회수 시간 종료");return}
        let found=cops.contains{$0.at==n && $0.progress==0}
        let grabbed=thief.at==n && thief.progress==0 && !sleeping
        guard found || grabbed else{return}
        rivals.token=nil
        if found && grabbed {
            announce("가방 동시 도착 · 추격 개시")
            beginPursuit(true,"가방 쟁탈",n)
        } else if found {
            rivals.tokenWinner=true;credit(2)
            announce("경찰 가방 회수 · 수사비 +\(preciseWon(grantValue(2)))")
        } else {
            rivals.tokenWinner=false
            energy=min(100,energy+30);boost=max(boost,time+5)
            clue(n,"가방 회수 목격",time)
            announce("도둑 가방 회수 · 체력 +30, 가속 5분 · 위치 노출")
        }
    }
    func canBoard(_ n:Int)->Bool {blocked[n]==nil || rivals.bypass || rivals.bypassInUse}
    func sprint(){
        guard let a=alley,a.canSprint else{return}
        a.sprint(police)
        record(police ? "형사 전력 질주":"도둑 전력 질주")
    }
    var rivalStatus:String {
        if time<rivals.flashUntil {return rivals.flash}
        if let n=rivals.token {return "◆ "+city[n].name+" 가방 · "+String(Int(ceil(rivals.tokenEnds-time)))+"분 · "+(police ? "수사비 +\(preciseWon(grantValue(2)))":"체력 +30 · 가속 5분")}
        var list=[String]()
        if rivals.greenUntil>time {list.append("신호 우선 "+String(Int(ceil(rivals.greenUntil-time)))+"분")}
        if rivals.ambush {list.append("매복")}
        if rivals.express>0 {list.append("급행 ×"+String(rivals.express))}
        if rivals.sideDoor {list.append("옆문")}
        if rivals.freeLegs>0 {list.append("무료 이동 ×"+String(rivals.freeLegs))}
        if rivals.interviews>0 {list.append("탐문 ×"+String(rivals.interviews))}
        if rivals.inspection {list.append("승차 검사 +2분")}
        if rivals.identified {list.append("차량 식별")}
        if rivals.quick {list.append("승차 0.3분")}
        if rivals.bypass {list.append("차단 우회")}
        return list.joined(separator:" · ")
    }
}

extension Chase {
    // Free rulings never invoke duelDecision(), which may pay an informant.
    func ruling(_ event:Incident)->String {
        switch event {
        case .crossing:
            if police {return challengeDecision(event)==0 ? "우선 신호로 제보 지점과의 거리를 좁히세요.":"무전으로 제보 시점을 앞당기고 수사비를 남기세요."}
            return challengeDecision(event)==0 ? "급행으로 픽업 시간을 맞추세요.":"변장하면 잔상이 지워집니다. 휴대폰 신호는 남습니다."
        case .relay:
            if police {return challengeDecision(event)==0 ? "골목에서 놓치기 전에 지원 형사를 확보하세요.":"전광판으로 시민 제보를 늘리세요. 골목 지원은 중복되지 않습니다."}
            return challengeDecision(event)==0 ? "골목에 옆문을 열어 탈출 경로를 늘리세요.":"이동비를 아끼세요. 옆문은 중복되지 않습니다."
        case .duel:return "별표는 공개 단서에 따른 추천입니다. 정보원은 한 판에 한 번만 쓸 수 있습니다."
        case .phone:return "빠른 픽업과 잔액을 비교하세요. 남은 돈이 탈출 기록이 됩니다."
        case .ring:return "휴대폰 통화는 위치가 공개됩니다. 공중전화는 위치를 숨길 수 있습니다."
        case .risk:return "실패하면 위치가 공개됩니다. 장비를 처분하면 가속을 잃습니다."
        case .witness:return !affordable(2,true) ? "수사비가 부족합니다. 전화 조사로 인상착의를 확보하세요.":"현장 확인은 현재 위치까지 알려 줍니다."
        case .office:return support<2 ? "검문소에 쓸 수사비를 보충하세요.":"제보가 끊겼다면 전광판으로 목격자를 모으세요."
        case .rail:return "지하철을 이용할 계획이 없다면 비용을 아끼세요."
        case .crowd:return police ? "현장 대응을 선택하면 즉시 목격 정보를 얻습니다.":"현장 대응은 시민 제보를 막지만 휴대폰 신호는 남습니다."
        case .aid:return challengeDecision(event)==0 ? "체력이 떨어졌습니다. 회복을 권합니다.":"체력에 여유가 있습니다. 기동 지원을 권합니다."
        }
    }
    var debrief:String {
        if broke {return police ? "도주비 소진이 결정적이었습니다.":"다음에는 이동비와 픽업 요금을 먼저 남기세요."}
        if police {
            if captured {return "검거 성공 · 다시보기에서 첫 접촉과 포위 시점을 확인하세요."}
            return encounters>0 ? "골목에서 놓쳤습니다. 지원 형사를 옆 길목에 두세요.":"차량 공개 시 Q로 다음 정차지를 선점하세요."
        }
        if !captured {return "탈출 성공 · 이동 구간을 줄이면 남은 돈이 늘어납니다."}
        if postHits>0 {return "검문에 걸렸습니다. 다음에는 Q의 우회로를 비교하세요."}
        if cameraHits>0 {return "번호판이 남았습니다. 차량과 대중교통을 바꿔 보세요."}
        return "골목에서는 지원 형사가 도착하기 전에 출구를 고르세요."
    }
}
