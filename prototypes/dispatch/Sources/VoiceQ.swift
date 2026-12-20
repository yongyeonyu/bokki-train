import UIKit
import Speech
import AVFAudio
import BOKKIBYOA

// A short-lived local grant per question. No credential, recording or transcript is persisted.
enum QIntent:String {
    case route="q.route", status="q.status", item="q.item", help="q.help"
    init(_ text:String) {
        let t=text.replacingOccurrences(of:" ",with:"")
        func has(_ words:[String])->Bool {words.contains{t.contains($0)}}
        if has(["아이템","변장","가속","장비","가방","능력","수색"]) {self = .item}
        else if has(["어디","길","도망","위치","경로","방향","가야","갈까","추천","할까","해야","잡","위험","살려","도와","탈출","목적지","다음","추격","피해","픽업"]) {self = .route}
        else if has(["상황","얼마","남았","잔액","돈","수사비","노출","시간","상태"]) {self = .status}
        else {self = .help}
    }
}

struct QAnswer {
    let text:String
    let node:Int?
}

struct QReader {
    let scope=AgentScope(owner:UUID(),product:UUID(),room:UUID(),agent:UUID())

    func authorize(_ intent:QIntent) async throws {
        let service=AgentWorkflow(owner:scope.owner)
        let end=Date().addingTimeInterval(30)
        let token=try await service.issue(by:scope.owner,scope:scope,permissions:[.read],
                                          tools:[intent.rawValue],exchangeBy:end,expires:end)
        let session=try await service.exchange(token,scope:scope)
        let allowed=try await service.tools(session:session,scope:scope,requiring:.read)
        try await service.revoke(token,by:scope.owner)
        guard allowed.contains(intent.rawValue) else {throw AgentFailure.forbidden}
    }

    @MainActor func answer(_ intent:QIntent, game g:Chase) async throws -> QAnswer? {
        try await authorize(intent)
        guard g.chapter,g.outcome==nil,g.alley==nil else{return nil}
        switch intent {
        case .help:
            return QAnswer(text:"어디로 갈까, 지금 상황은, 어떤 아이템을 쓸까 중에서 물어보세요.",node:nil)
        case .status:
            let money=preciseWon(g.police ? g.budget:g.balance)
            let line=g.police ? "수사비는 "+money+". 형사 "+String(g.cops.count)+"명이 출동 중이에요." :
                "도주비는 "+money+". 노출도는 "+String(g.identity)+"퍼센트예요."
            return QAnswer(text:line,node:nil)
        case .item:
            if let n=g.readyFacilities.first {
                let f=Facility.all[n-7]
                return QAnswer(text:"가방에 "+f.offer(g).name+" 기능이 있어요. "+f.offer(g).effect,node:nil)
            }
            if g.police {return QAnswer(text:"현장에 도착해서 수색하세요. 행동 메뉴에서 쓸 수 있어요.",node:g.focus.goal)}
            let text=g.hidden>g.time ? "이미 변장 중이에요." : g.cooling ? "변장까지 "+String(g.maskWait)+"분 기다리세요." : "행동 메뉴에서 변장할 수 있어요. 비용은 "+preciseWon(g.cost(2))+"이에요."
            return QAnswer(text:text,node:nil)
        case .route:
            if g.contact>0 || (!g.police && g.broke) {return QAnswer(text:g.streetAdvice().1,node:nil)}
            var node:Int?
            var reason:String
            if let tip=g.suggestion {node=tip.node;reason=tip.reason}
            else if g.police,g.carKnown,let next=g.car?.route.first {node=next;reason="차량이 다음에 서는 곳이에요. 승차를 막으세요."}
            else if let guide=g.guidance() {
                node=guide.node
                if g.police {reason="마지막 단서가 가리키는 곳이에요. 현장을 수색하세요."}
                else if g.backDoor {reason=g.doorHint}
                else {reason=g.readyToLeave ? "픽업 차량과 만날 지점이에요." : "도주 준비를 위해 서로 다른 지점 두 곳을 지나야 해요."}
            } else {
                let hint=g.streetAdvice()
                node=hint.0.map{Facility.all[$0].node}
                reason=hint.1
            }
            guard let n=node,g.sites.indices.contains(n) else{return QAnswer(text:reason,node:nil)}
            let start=g.focus.at==n && g.focus.route.isEmpty ? "지금 있는 곳이에요. " : g.sites[n].name+" 쪽으로 가세요. "
            return QAnswer(text:start+reason,node:n)
        }
    }
}

@MainActor final class VoiceQ {
    private let speaker=AVSpeechSynthesizer()
    private let reader=QReader()
    private var pair:QPair? {QPair.load()}
    private(set) var cloud=false
    private var asked=false
    private var pending:Task<Void,Never>?
    private var conversation=QConversation()
    func newMatch(){
        cancel();conversation=QConversation();cloud=false;asked=false
    }
    private func settings(_ presenter:UIViewController,game g:Chase) {
        let alert=UIAlertController(title:"Azure OpenAI 직접 연결",message:"리소스 이름과 배포 이름, API 키를 입력하세요. 키는 이 iPad의 키체인에만 저장됩니다.",preferredStyle:.alert)
        let current=pair
        for (i,title) in ["리소스 이름 (주소 제외)","배포 이름","API 키"].enumerated() {
            alert.addTextField{field in
                field.placeholder=title;field.autocapitalizationType = .none;field.autocorrectionType = .no
                field.isSecureTextEntry=i==2
                if i==0 {field.text=current?.resource}
                if i==1 {field.text=current?.model ?? "gpt-4o"}
            }
        }
        alert.addAction(UIAlertAction(title:"취소",style:.cancel))
        if current != nil {
            alert.addAction(UIAlertAction(title:"이 기기의 키 삭제",style:.destructive){[weak self] _ in
                self?.newMatch()
                self?.show(QPair.remove() ? "Azure 설정을 지웠어요.":"삭제하지 못했어요.")
            })
        }
        alert.addAction(UIAlertAction(title:"저장",style:.default){[weak self,weak alert] _ in
            guard let fields=alert?.textFields,fields.count==3 else{return}
            let parts=fields.map{($0.text ?? "").trimmingCharacters(in:.whitespacesAndNewlines)}
            let config=QPair(resource:parts[0].lowercased(),model:parts[1],token:parts[2])
            self?.show(config.save() ? "키 저장 완료 · AI를 눌러 대화를 켜세요.":"리소스 이름, 배포 이름, 키를 확인하세요.")
        })
        presenter.present(alert,animated:true)
    }
    func configure(_ g:Chase,presenter:UIViewController?,thenListen:Bool=false){
        cancel();game=g
        if cloud {
            cloud=false;conversation=QConversation()
            show("기본 Q로 전환 · 대화 기록을 지웠어요.");return
        }
        guard let presenter,presenter.presentedViewController==nil else{return}
        guard pair != nil else {settings(presenter,game:g);return}
        let id=serial
        let alert=UIAlertController(title:"Q와 자유 대화",message:"이번 판에서 마이크로 질문하면 인식한 글과 최근 대화 3회, 공개 게임 정보를 이 기기에서 Azure OpenAI로 직접 보냅니다. API 요금이 발생할 수 있어요. 개인정보는 말하지 마세요. AI 버튼을 다시 누르면 연결을 끕니다.",preferredStyle:.alert)
        func select(_ enabled:Bool) {
            guard id==serial,g.outcome==nil,g.alley==nil else{return}
            asked=true;cloud=enabled
            if thenListen {tap(g,presenter:presenter)}
            else {show(enabled ? "AI 대화 사용 · 마이크를 눌러 질문하세요.":"기본 Q를 사용합니다.")}
        }
        alert.addAction(UIAlertAction(title:"기본 Q만 사용",style:.cancel){_ in select(false)})
        alert.addAction(UIAlertAction(title:"이번 판 AI 대화 허용",style:.default){_ in select(true)})
        alert.addAction(UIAlertAction(title:"Azure 설정",style:.default){[weak self,weak presenter] _ in
            if let presenter {self?.settings(presenter,game:g)}
        })
        presenter.present(alert,animated:true)
    }
    private var engine:AVAudioEngine?
    private var request:SFSpeechAudioBufferRecognitionRequest?
    private var recognition:SFSpeechRecognitionTask?
    private var timeout:DispatchWorkItem?
    private var serial=0
    private var expires=0.0
    private var partial=""
    private(set) var listening=false
    private(set) var answer:QAnswer?
    private var message:String?
    var subtitle:String? {message ?? answer?.text}
    var active:Bool {subtitle != nil}
    private weak var game:Chase?
    private var lost=false
    private var selected=0
    private var recordingSession=false

    init(){
        NotificationCenter.default.addObserver(self,selector:#selector(cancel),name:UIApplication.didEnterBackgroundNotification,object:nil)
        NotificationCenter.default.addObserver(self,selector:#selector(interrupted(_:)),name:AVAudioSession.interruptionNotification,object:nil)
    }
    @objc private func interrupted(_ event:Notification){
        if event.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt == AVAudioSession.InterruptionType.began.rawValue {cancel()}
    }
    func refresh(_ g:Chase){
        if g.outcome != nil && (cloud || asked) {newMatch();return}
        guard active else{return}
        if game !== g || g.alley != nil || g.outcome != nil || CACurrentMediaTime()>expires ||
            (answer != nil && (selected != g.selected || (g.police && g.lostSight && !lost && answer?.node != nil))) {
            cancel()
        }
    }
    private func stopInput(){
        timeout?.cancel();timeout=nil
        engine?.stop();engine?.inputNode.removeTap(onBus:0);engine=nil
        request?.endAudio();request=nil
        recognition?.cancel();recognition=nil
        if recordingSession {
            let audio=AVAudioSession.sharedInstance()
            try? audio.setActive(false,options:.notifyOthersOnDeactivation)
            try? audio.setCategory(.ambient,mode:.default)
            try? audio.setActive(true)
            recordingSession=false
        }
        listening=false
    }
    @objc func cancel(){
        serial+=1
        pending?.cancel();pending=nil
        stopInput()
        speaker.stopSpeaking(at:.immediate)
        message=nil;answer=nil;partial="";lost=false
    }
    private func show(_ text:String,seconds:Double=5){
        message=text
        expires=CACurrentMediaTime()+seconds
    }
    func tap(_ g:Chase,presenter:UIViewController?){
        if !asked && pair != nil {configure(g,presenter:presenter,thenListen:true);return}
        if listening {
            if partial.isEmpty {cancel()} else {finish(partial)}
            return
        }
        cancel()
        game=g
        let id=serial
        show("마이크와 음성 인식 권한 확인 중…",seconds:90)
        Task { [self] in
            let mic=await AVAudioApplication.requestRecordPermission()
            guard id==serial else{return}
            guard mic else {show("설정에서 마이크를 허용한 뒤 다시 눌러 주세요.");return}
            let permission=await withCheckedContinuation { continuation in
                SFSpeechRecognizer.requestAuthorization{continuation.resume(returning:$0)}
            }
            guard id==serial else{return}
            guard permission == .authorized else {show("설정에서 음성 인식을 허용한 뒤 다시 눌러 주세요.");return}
            guard let recognizer=SFSpeechRecognizer(locale:Locale(identifier:"ko-KR")),recognizer.isAvailable else {
                show("한국어 음성 인식을 사용할 수 없어요. 잠시 후 다시 시도하세요.");return
            }
            if recognizer.supportsOnDeviceRecognition {start(recognizer,local:true);return}
            guard let presenter,presenter.presentedViewController==nil else {cancel();return}
            let alert=UIAlertController(title:"한국어 음성 인식",message:"이 기기에서는 질문 음성을 Apple에 보내야 인식할 수 있습니다. 이번 질문에만 허용할까요?",preferredStyle:.alert)
            alert.addAction(UIAlertAction(title:"음성 전송 없이 길 안내",style:.cancel){[weak self] _ in
                if self?.serial==id {self?.finish("어디",localOnly:true)}
            })
            alert.addAction(UIAlertAction(title:"이번만 허용",style:.default){[weak self] _ in
                if self?.serial==id {self?.start(recognizer,local:false)}
            })
            presenter.present(alert,animated:true)
        }
    }
    private func start(_ recognizer:SFSpeechRecognizer,local:Bool){
        let audio=AVAudioSession.sharedInstance()
        do {
            try audio.setCategory(.playAndRecord,mode:.default,options:[.defaultToSpeaker,.mixWithOthers])
            recordingSession=true
            try audio.setActive(true)
            let e=AVAudioEngine(), input=e.inputNode
            let format=input.outputFormat(forBus:0)
            guard format.sampleRate>0,format.channelCount>0 else {throw VoiceFailure.noInput}
            let req=SFSpeechAudioBufferRecognitionRequest()
            req.requiresOnDeviceRecognition=local
            req.shouldReportPartialResults=true
            req.contextualStrings=["어디로 가야 돼","도주 경로","수사비","변장","동성로"]
            request=req
            Self.attach(input,format,req)
            engine=e
            try e.start()
            listening=true
            show("듣고 있어요 · 어디로 갈까?  다시 누르면 종료",seconds:12)
            let id=serial
            recognition=recognizer.recognitionTask(with:req){[weak self] result,error in
                let text=result?.bestTranscription.formattedString ?? ""
                let done=result?.isFinal==true || error != nil
                DispatchQueue.main.async {
                    guard let self,self.serial==id,self.listening else{return}
                    if !text.isEmpty {self.partial=text;self.message="듣는 중 · "+text}
                    if done {self.finish(self.partial)}
                    else if !text.isEmpty {self.armTimer(0.85)}
                }
            }
            armTimer(7)
        } catch {cancel();show("마이크를 시작할 수 없어요. 다른 녹음이 끝난 뒤 다시 시도하세요.")}
    }
    private enum VoiceFailure:Error {case noInput}
    nonisolated private static func attach(_ input:AVAudioInputNode,_ format:AVAudioFormat,_ req:SFSpeechAudioBufferRecognitionRequest){
        input.installTap(onBus:0,bufferSize:1024,format:format){buffer,_ in req.append(buffer)}
    }
    private func armTimer(_ seconds:Double){
        timeout?.cancel()
        let id=serial
        let work=DispatchWorkItem{[weak self] in
            guard let self,self.serial==id,self.listening else{return}
            self.finish(self.partial)
        }
        timeout=work
        DispatchQueue.main.asyncAfter(deadline:.now()+seconds,execute:work)
    }
    private func finish(_ text:String,localOnly:Bool=false){
        serial+=1
        let id=serial
        stopInput()
        guard !text.isEmpty else {show("잘 못 들었어요. 마이크를 눌러 다시 말씀해 주세요.");return}
        guard let game else {cancel();return}
        show("Q가 확인 중이에요",seconds:20)
        pending=Task {
            do {
                let intent=QIntent(text)
                let reply=try await reader.answer(intent,game:game)
                guard serial==id,let reply else{return}
                answer=reply;message=nil;selected=game.selected;lost=game.lostSight
                var line=reply.text
                var prefix=""
                if cloud,!localOnly,let pair {
                    let role=game.police ? "형사":"도둑"
                    let position=game.sites[game.focus.at].name
                    let fact=intent == .help ? "" : reply.text
                    let context="역할 "+role+" · 기준 지점 "+position+" · "+game.stamp+" · "+fact
                    message="AI Q · "+(reply.node == nil ? "답변을 기다리는 중…":reply.text)
                    do {
                        let output=try await conversation.ask(text,context:context,pair:pair)
                        guard serial==id,game.alley==nil,game.outcome==nil else{return}
                        if reply.node != nil {
                            let current=try await reader.answer(intent,game:game)
                            guard serial==id,let current else{return}
                            if current.node != reply.node {
                                answer=current;line=current.text;prefix="상황 변경 · "
                            } else {line=output}
                        } else {line=output}
                        conversation.remember(text,line)
                    } catch {
                        guard serial==id else{return}
                        prefix="AI 응답 실패 · 기본 Q · "
                        if (error as? URLError)?.code == .userAuthenticationRequired {prefix="Azure 권한 확인 필요 · "}
                        if intent == .help {line="인터넷 연결과 Azure 설정을 확인해 주세요."}
                    }
                }
                guard serial==id else{return}
                message=prefix+line
                expires=CACurrentMediaTime()+max(9,Double(line.count)*0.25)
                guard TrainQSettings.enabled(TrainQSettings.speech) else{return}
                let speech=AVSpeechUtterance(string:line)
                speech.voice=AVSpeechSynthesisVoice(language:"ko-KR")
                speech.rate=0.51
                speaker.speak(speech)
            } catch {if serial==id {show("Q 읽기 권한을 확인할 수 없어요.")}}
        }
    }
}
