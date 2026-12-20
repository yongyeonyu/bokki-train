import SwiftUI
import BOKKIBYOA

// Only an authenticated product login may supply this context. There is currently
// no product account server. Azure credentials and local player names never qualify.
struct PracticeIdentity:Sendable {
    let account:UUID
    let connection:AgentConnection
    static var authenticated:Self? {nil}
    func restore() async throws -> BYOAHub? {
        try await Task.detached {try HubKeychain.load(connection,account:account)}.value
    }
    func forgetExpired() async throws {
        try await Task.detached {try HubKeychain.forget(connection,account:account)}.value
    }
}

protocol PracticePort {
    func publish(_ offers:[AgentProposal]) async throws
    func inbox() async throws -> [AgentStatus]
    func recover(_ saved:AgentProposal,receipt:UUID?) async throws -> AgentStatus
    func begin(_ job:AgentStatus,confirm:(AgentProposal) async throws -> Bool,
               isCurrent:(AgentProposal) throws -> Bool) async throws -> AgentStatus
    func report(_ job:AgentStatus,_ update:BYOAHub.Update) async throws -> AgentStatus
}
extension BYOAHub:PracticePort {}

@MainActor final class PracticeTool:ObservableObject {
    static let tool="practice_card"
    static let revision=1
    private struct Ledger:Codable {
        var offer:AgentProposal?
        var receipts=[UUID:UUID]()
    }
    private let defaults:UserDefaults
    private let key:String
    private var ledger:Ledger
    private var port:PracticePort?
    @Published private(set) var job:AgentStatus?
    @Published private(set) var result:String?
    @Published private(set) var preview:String?
    @Published private(set) var published=false
    var proposal:AgentProposal? {ledger.offer}
    init(port:PracticePort?,scope:String,defaults:UserDefaults = .standard){
        self.port=port;self.defaults=defaults
        key="dispatch.practice."+scope
        if let data=defaults.data(forKey:key),let saved=try? JSONDecoder().decode(Ledger.self,from:data) {
            ledger=saved
        } else {ledger=Ledger()}
    }
    private func store() throws {defaults.set(try JSONEncoder().encode(ledger),forKey:key)}
    private func valid(_ p:AgentProposal)->Bool {
        p==proposal && p.tool==Self.tool && p.revision==Self.revision
    }
    func select(_ enabled:Bool) async throws {
        guard let port else {throw BYOAHub.Failure.blocked}
        if !enabled {
            ledger.offer=nil;job=nil;preview=nil;result=nil;published=false
            try store();try await port.publish([]);return
        }
        if proposal.map(valid) != true {
            ledger.offer=AgentProposal(conversation:UUID(),command:UUID(),target:UUID(),options:UUID(),revision:Self.revision,tool:Self.tool)
            try store()
        }
        guard let p=proposal else{return}
        try await port.publish([p]);published=true
        try await refresh()
    }
    func refresh() async throws {
        guard let port else {throw BYOAHub.Failure.blocked}
        guard let p=proposal,valid(p) else{return}
        let jobs=try await port.inbox()
        guard valid(p) else{return}
        let receipt=ledger.receipts[p.command]
        if let receipt {
            preview=nil;result=nil
            if let running=jobs.first(where:{$0.proposal==p && $0.phase == .running}) {
                _=try await port.report(running,.complete(receipt))
            }
            try await verify(port,p,receipt)
            return
        }
        guard let incoming=jobs.first(where:{$0.proposal==p}) else {job=nil;preview=nil;return}
        switch incoming.phase {
        case .accepted,.pending:
            preview=Casebook.files[0].name+" · 첫 번째 단서를 이 화면에 표시합니다. 게임은 시작하지 않습니다."
            job=incoming
        case .running:
            job=incoming
        default: job=incoming
        }
    }
    private func verify(_ port:PracticePort,_ p:AgentProposal,_ receipt:UUID) async throws {
        let status=try await port.recover(p,receipt:receipt)
        guard valid(p),status.proposal==p,status.phase == .completed,status.result==receipt,
              status.progress==100 else{throw BYOAHub.Failure.invalidResponse}
        job=status
        result=Casebook.files[0].leads[0]
    }
    // The live view calls this only after drawing the preview.
    func previewShown() async throws {
        guard let port,let job,job.phase == .accepted,valid(job.proposal),preview != nil else{return}
        self.job=try await port.report(job,.previewReady)
    }
    func decide(_ approved:Bool) async throws {
        guard let port,let job,job.phase == .pending,preview != nil,
              valid(job.proposal),ledger.receipts[job.proposal.command]==nil else{throw BYOAHub.Failure.blocked}
        if !approved {self.job=try await port.report(job,.reject);return}
        let running=try await port.begin(job,confirm:{ candidate in
            approved && candidate==job.proposal
        },isCurrent:{ [self] candidate in
            valid(candidate) && candidate==job.proposal && self.job==job && preview != nil
                && ledger.receipts[candidate.command]==nil && !Task.isCancelled
        })
        try Task.checkCancellation()
        guard running.phase == .running,valid(running.proposal),self.job==job,
              ledger.receipts[running.proposal.command]==nil else{throw BYOAHub.Failure.blocked}
        self.job=running
        let receipt=UUID()
        ledger.receipts[running.proposal.command]=receipt
        try store()
        _=try await port.report(running,.complete(receipt))
        try await verify(port,running.proposal,receipt)
    }
}

import CommonCrypto
import CryptoKit
import LocalAuthentication
import Security
import DeviceCheck

struct TrainVault {
    var read:(String)throws->Data?
    var write:(String,Data)throws->Void
    static func local() throws ->Self {
        let fm=FileManager.default
        var folder=try fm.url(for:.applicationSupportDirectory,in:.userDomainMask,appropriateFor:nil,create:true)
            .appendingPathComponent("TrainDevice",isDirectory:true)
        try fm.createDirectory(at:folder,withIntermediateDirectories:true)
        var flags=URLResourceValues();flags.isExcludedFromBackup=true
        try folder.setResourceValues(flags)
        let marker=folder.appendingPathComponent("installation")
        if !fm.fileExists(atPath:marker.path) {
            try Data(UUID().uuidString.utf8).write(to:marker,options:[.withoutOverwriting,.completeFileProtection])
        }
        guard let id=UUID(uuidString:try String(contentsOf:marker,encoding:.utf8)) else{throw BYOAHub.Failure.blocked}
        func query(_ name:String)->[String:Any] {
            [kSecClass as String:kSecClassGenericPassword,
             kSecAttrService as String:"com.bokki.train.byoa."+id.uuidString,
             kSecAttrAccount as String:name,kSecAttrSynchronizable as String:false]
        }
        return Self(read:{ name in
            var q=query(name);q[kSecReturnData as String]=true
            var item:CFTypeRef?
            let status=SecItemCopyMatching(q as CFDictionary,&item)
            if status==errSecItemNotFound {return nil}
            guard status==errSecSuccess,let data=item as? Data else{throw BYOAHub.Failure.blocked}
            return data
        },write:{ name,data in
            let q=query(name)
            let fields=[kSecValueData as String:data as Any,kSecAttrAccessible as String:kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
            let code=SecItemAdd(q.merging(fields){_,v in v} as CFDictionary,nil)
            if code==errSecDuplicateItem {
                guard SecItemUpdate(q as CFDictionary,fields as CFDictionary)==errSecSuccess else{throw BYOAHub.Failure.blocked}
            } else if code != errSecSuccess {throw BYOAHub.Failure.blocked}
        })
    }
}

@MainActor final class TrainLock:ObservableObject {
    enum Problem:Error {case format,mismatch,delay,denied}
    private struct Record:Codable {
        let salt,proof:Data
        var face:Data?
        var failures=0
        var retry=Date.distantPast
    }
    private let vault:TrainVault
    private let clock:()->Date
    @Published private(set) var open=false
    @Published private(set) var configured=false
    @Published private(set) var faceEnabled=false
    @Published private(set) var epoch=UUID()
    init(_ vault:TrainVault,clock:@escaping ()->Date=Date.init) throws {
        self.vault=vault;self.clock=clock
        let saved=try record()
        configured=saved != nil;faceEnabled=saved?.face != nil
    }
    private func record() throws ->Record? {
        guard let data=try vault.read("gate") else{return nil}
        return try JSONDecoder().decode(Record.self,from:data)
    }
    private func store(_ value:Record)throws {
        try vault.write("gate",JSONEncoder().encode(value))
        configured=true;faceEnabled=value.face != nil
    }
    private(set) var checkingFace=false
    func lock(){epoch=UUID();open=false}
    static func digits(_ value:String)->Bool {
        value.utf8.count==6 && value.utf8.allSatisfy{(48...57).contains($0)}
    }
    private nonisolated static func derive(_ value:String,_ salt:Data)throws->SymmetricKey {
        var out=[UInt8](repeating:0,count:32)
        let code=value.withCString{ ptr in salt.withUnsafeBytes{ bytes in
            CCKeyDerivationPBKDF(CCPBKDFAlgorithm(kCCPBKDF2),ptr,6,bytes.bindMemory(to:UInt8.self).baseAddress,salt.count,
                                CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256),600_000,&out,32)
        }}
        guard code==kCCSuccess else{throw Problem.denied}
        return SymmetricKey(data:out)
    }
    func verify(_ value:String,repeatValue:String?=nil) async throws {
        guard Self.digits(value) else{throw Problem.format}
        let previous=try record(),stamp=epoch
        guard (previous != nil)==configured else{throw Problem.denied}
        if let previous {
            guard clock()>=previous.retry else{throw Problem.delay}
        } else if repeatValue != value {throw Problem.mismatch}
        let salt=previous?.salt ?? SymmetricKey(size:.bits256).withUnsafeBytes{Data($0)}
        let key=try await Task.detached{try Self.derive(value,salt)}.value
        try Task.checkCancellation()
        guard epoch==stamp else{throw Problem.denied}
        epoch=UUID()
        if var saved=previous {
            guard HMAC<SHA256>.isValidAuthenticationCode(saved.proof,authenticating:salt,using:key) else{
                saved.failures+=1
                if saved.failures>=5 {saved.retry=clock().addingTimeInterval(30*pow(2.0,Double(min(6,saved.failures-5))))}
                try store(saved);throw Problem.denied
            }
            saved.failures=0;saved.retry = .distantPast
            try store(saved)
        } else {
            try store(Record(salt:salt,proof:Data(HMAC<SHA256>.authenticationCode(for:salt,using:key))))
        }
        open=true
    }
    func face(enroll:Bool,authenticate:() async throws->Data) async throws {
        guard open==enroll,var saved=try record(),enroll || saved.face != nil else{throw Problem.denied}
        let stamp=epoch
        checkingFace=true;defer{checkingFace=false}
        let state=try await authenticate()
        try Task.checkCancellation()
        guard epoch==stamp,!state.isEmpty else{throw Problem.denied}
        if enroll {saved.face=state;try store(saved)}
        else {guard saved.face==state else{throw Problem.denied};open=true}
    }
    func disableFace() throws {
        guard open,var saved=try record() else{throw Problem.denied}
        saved.face=nil;try store(saved)
    }
    struct Binding:Codable {let owner:UUID;let keyID:String}
    func binding(_ host:AgentConnection,generate:() async throws->String) async throws ->Binding {
        guard open else{throw Problem.denied}
        let slot="train."+host.host.lowercased(),stamp=epoch
        if let data=try vault.read(slot) {return try JSONDecoder().decode(Binding.self,from:data)}
        let key=try await generate()
        try Task.checkCancellation()
        guard stamp==epoch,open,try vault.read(slot)==nil else{throw Problem.denied}
        let binding=Binding(owner:UUID(),keyID:key)
        try vault.write(slot,JSONEncoder().encode(binding))
        return binding
    }
    func connect(_ host:AgentConnection) async throws ->(PracticeIdentity,BYOAHub) {
        guard open,DCAppAttestService.shared.isSupported else{throw Problem.denied}
        let stamp=epoch
        let b=try await binding(host){try await BYOAHub.makeDeviceKey()}
        let identity=PracticeIdentity(account:b.owner,connection:host)
        if let hub=try await identity.restore(){
            guard stamp==epoch,open else{throw Problem.denied}
            return (identity,hub)
        }
        let ticket=try await BYOAHub.deviceTicket(to:host,product:"train",keyID:b.keyID){
            await MainActor.run{self.open && self.epoch==stamp}
        }
        guard stamp==epoch,open else{throw Problem.denied}
        let hub=try await BYOAHub.connect(to:host,ticket:ticket)
        guard stamp==epoch,open else{throw Problem.denied}
        try HubKeychain.save(hub,account:b.owner)
        return (identity,hub)
    }
}

enum TrainQSettings {
    static let speech = "train.q.speech"
    static let guidance = "train.q.guidance"
    static func enabled(_ key:String, in store:UserDefaults = .standard)->Bool {
        store.object(forKey:key) as? Bool ?? true
    }
}

// Public, player-facing contract for the first BYOA game tools. The app chooses
// the candidate; an agent never receives hidden opponent coordinates.
enum TrainGuideContract {
    static let stateTool="train.game_state"
    static let routeTool="train.route_suggestion"
    static let highlightTool="train.map_highlight"
    struct State:Codable,Equatable {
        let police:Bool
        let minute:Int
        let playerNode:Int
        let playerPlace:String
        let reportedPlace:String?
    }
    struct Offer:Equatable {
        let command:UUID
        let gameID:ObjectIdentifier
        let state:State
        let target:Int
        let reason:String
        let issuedAt:Double
    }
    struct Preview:Codable,Equatable {
        let command:UUID
        let state:State
        let targetNode:Int
        let targetPlace:String
        let reason:String
    }
    static func state(_ g:Chase)->State? {
        guard g.chapter,g.outcome==nil,g.alley==nil,g.sites.indices.contains(g.focus.at) else{return nil}
        let report=g.police && !g.lostSight && g.sites.indices.contains(g.last) ? g.sites[g.last].name:nil
        return State(police:g.police,minute:Int(g.time),playerNode:g.focus.at,
                     playerPlace:g.sites[g.focus.at].name,reportedPlace:report)
    }
    static func offer(_ g:Chase)->Offer? {
        guard let state=state(g) else{return nil}
        let target=g.suggestion?.node ?? g.guidance()?.node
        guard let target,g.sites.indices.contains(target),target != g.focus.at else{return nil}
        let reason=g.suggestion?.node==target ? g.suggestion!.reason :
            g.police ? "접수된 단서에서 갈 수 있는 길목입니다." : "현재 도주 준비에 필요한 길목입니다."
        return Offer(command:UUID(),gameID:ObjectIdentifier(g),state:state,
                     target:target,reason:reason,issuedAt:g.time)
    }
    static func current(_ offer:Offer,in g:Chase)->Bool {
        guard let state=state(g),ObjectIdentifier(g)==offer.gameID,
              state.police==offer.state.police,state.playerNode==offer.state.playerNode,
              g.time>=offer.issuedAt,g.time<=offer.issuedAt+3 else{return false}
        return g.suggestion?.node==offer.target || g.guidance()?.node==offer.target
    }
    static func preview(_ offer:Offer,in g:Chase)->Preview? {
        guard current(offer,in:g),g.sites.indices.contains(offer.target) else{return nil}
        return Preview(command:offer.command,state:offer.state,targetNode:offer.target,
                       targetPlace:g.sites[offer.target].name,reason:offer.reason)
    }
}

// Train keeps its installation key; the BYOA manager owns PIN and Face ID.
private struct TrainDeviceConnector {
    let host:AgentConnection
    private let vault:TrainVault
    init?() {
        guard let name=Bundle.main.object(forInfoDictionaryKey:"TrainApprovedDeviceHub") as? String,
              let host=AgentConnection(host:name),let vault=try? TrainVault.local() else{return nil}
        self.host=host
        self.vault=vault
    }
    func connect() async throws ->(PracticeIdentity,BYOAHub) {
        guard DCAppAttestService.shared.isSupported else{throw BYOAHub.Failure.blocked}
        let slot="train."+host.host.lowercased()
        let binding:TrainLock.Binding
        if let data=try vault.read(slot) {
            binding=try JSONDecoder().decode(TrainLock.Binding.self,from:data)
        } else {
            let keyID=try await BYOAHub.makeDeviceKey()
            binding=TrainLock.Binding(owner:UUID(),keyID:keyID)
            try vault.write(slot,JSONEncoder().encode(binding))
        }
        let identity=PracticeIdentity(account:binding.owner,connection:host)
        if let existing=try await identity.restore(){return (identity,existing)}
        let ticket=try await BYOAHub.deviceTicket(to:host,product:"train",keyID:binding.keyID){
            await MainActor.run { !Task.isCancelled && UIApplication.shared.applicationState == .active }
        }
        try Task.checkCancellation()
        guard await MainActor.run(body:{UIApplication.shared.applicationState == .active}) else{throw BYOAHub.Failure.blocked}
        let hub=try await BYOAHub.connect(to:host,ticket:ticket)
        try HubKeychain.save(hub,account:binding.owner)
        return (identity,hub)
    }
}

@MainActor struct PracticePanel:View {
    @AppStorage(TrainQSettings.speech) private var speech = true
    @AppStorage(TrainQSettings.guidance) private var guidance = true
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var identity:PracticeIdentity?
    @State private var session:BYOAHub?
    @State private var connectConfirm=false
    @State private var connecting=false
    @State private var connectionMessage=""
    init(identity:PracticeIdentity?){_identity=State(initialValue:identity)}
    var body:some View {
        NavigationStack {
            Form {
                BYOAAppSettings(product:"train",hub:session) {
                    Toggle("Q 답변 음성으로 듣기",isOn:$speech)
                    Toggle("Q 추천 경로 지도에 표시",isOn:$guidance)
                    Text("기본 Q와 Azure Q의 다음 답변부터 적용됩니다. 자막은 계속 표시되며 이동은 직접 결정합니다.").font(.footnote)
                    Text("BYOA 등록과 연결 수는 현재 접속이나 실행 승인을 뜻하지 않습니다. PIN과 Face ID는 BOKKI BYOA에서 관리합니다.").font(.footnote)
                }
                if session == nil {
                    Section("이 기기 연결") {
                        if TrainDeviceConnector() != nil && DCAppAttestService.shared.isSupported {
                            Button("BYOA에 이 게임 연결하기"){connectConfirm=true}.disabled(connecting)
                        } else {
                            Text("Train 기기 인증 발급자가 준비되면 여기에서 연결할 수 있습니다. 게임과 기본 Q는 계속 이용할 수 있습니다.")
                        }
                        if !connectionMessage.isEmpty {Text(connectionMessage).font(.footnote)}
                    }
                }
                if let identity,let session {
                    PracticeJobs(hub:session,identity:identity){self.session=nil}
                }
                Section("게임 내 승인"){
                    Text("연습 카드 요청은 이 앱에서 미리 보고 직접 승인해야 합니다.")
                }
            }.navigationTitle("AI 연결").navigationBarTitleDisplayMode(.inline)
            .confirmationDialog("이 기기의 게임 연결을 BYOA에 등록할까요?",isPresented:$connectConfirm,titleVisibility:.visible){
                Button("이 기기 연결") {
                    guard let connector=TrainDeviceConnector(),!connecting else{return}
                    connecting=true;connectionMessage=""
                    Task {
                        defer{connecting=false}
                        do {
                            let (identity,hub)=try await connector.connect()
                            self.identity=identity;session=hub
                        } catch {
                            connectionMessage="연결을 확인할 수 없습니다. Train 발급자와 앱 서명을 확인해 주세요."
                        }
                    }
                }
            }
            .toolbar {ToolbarItem(placement:.confirmationAction){Button("닫기"){dismiss()}}}
        }.task(id:phase){
            session=nil
            guard phase == .active,let identity else{return}
            let restored=try? await identity.restore()
            if !Task.isCancelled {session=restored}
        }
    }
}

// Retained for isolated regression tests only. The game opens PracticePanel.
@MainActor private struct LegacyPracticePanel:View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.scenePhase) private var phase
    @State private var gate:TrainLock?
    @State private var failed=false
    let identity:PracticeIdentity?
    var body:some View {
        Group {
            if let gate {TrainDevicePanel(gate:gate,existing:identity)}
            else if failed {ContentUnavailableView("기기 잠금 확인 필요",systemImage:"lock.fill",description:Text("기기 잠금을 해제한 후 다시 열어 주세요."))}
            else {ProgressView()}
        }
        .task {do {gate=try TrainLock(.local())} catch {failed=true}}
        .opacity(phase == .active ? 1:0)
        .allowsHitTesting(phase == .active)
        .onChange(of:phase){_,value in
            if value == .background || (value == .inactive && gate?.checkingFace != true) {gate?.lock()}
        }
        .onDisappear{gate?.lock()}
    }
}

@MainActor private struct TrainDevicePanel:View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var gate:TrainLock
    let existing:PracticeIdentity?
    @State private var linked:(PracticeIdentity,BYOAHub)?
    @State private var first=""
    @State private var second=""
    @State private var message=""
    @State private var busy=false
    @State private var work:Task<Void,Never>?
    // Provision only in a product build after Train's issuing policy is registered.
    private var host:AgentConnection? {
        guard let name=Bundle.main.object(forInfoDictionaryKey:"TrainApprovedDeviceHub") as? String else{return nil}
        return AgentConnection(host:name)
    }
    private var faceAvailable:Bool {
        let context=LAContext()
        return context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,error:nil) && context.biometryType == .faceID
    }
    private func run(_ action:@escaping () async throws->Void){
        guard !busy else{return}
        busy=true;message=""
        work=Task { @MainActor in
            defer {first="";second="";busy=false}
            do {try await action()}
            catch TrainLock.Problem.delay {message="여러 번 틀렸습니다. 잠시 후 다시 시도해 주세요."}
            catch TrainLock.Problem.mismatch {message="두 입력이 다릅니다. 다시 설정해 주세요."}
            catch {message="확인할 수 없습니다. 잠금을 확인하고 다시 시도해 주세요."}
        }
    }
    private func useFace(_ enroll:Bool){
        run {
            try await gate.face(enroll:enroll){
                let context=LAContext()
                context.localizedFallbackTitle=""
                guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,error:nil),
                      context.biometryType == .faceID,
                      try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,localizedReason:"BYOA 연결 잠금 확인"),
                      let state=context.evaluatedPolicyDomainState else{throw TrainLock.Problem.denied}
                return state
            }
        }
    }
    var body:some View {
        NavigationStack {
            Form {
                if !gate.open {
                    Section(gate.configured ? "BYOA 잠금 해제":"BYOA 전용 PIN 설정"){
                        SecureField("숫자 6자리",text:$first).keyboardType(.numberPad).privacySensitive()
                        if !gate.configured {SecureField("한 번 더 입력",text:$second).keyboardType(.numberPad).privacySensitive()}
                        Button(gate.configured ? "잠금 해제":"PIN 설정"){
                            run {try await gate.verify(first,repeatValue:second)}
                        }.disabled(!TrainLock.digits(first) || (!gate.configured && !TrainLock.digits(second)))
                        if gate.faceEnabled && faceAvailable {Button("Face ID로 열기"){useFace(false)}}
                    }
                    Text("회원가입 없이 이 기기에서만 확인합니다. 게임과 Q의 Azure 설정은 그대로 유지됩니다.")
                } else {
                    Section("기기 보안"){
                        if gate.faceEnabled {Button("Face ID 끄기"){run {try gate.disableFace()}}}
                        else if faceAvailable {Button("Face ID 사용하기"){useFace(true)}}
                        Button("다시 잠그기"){gate.lock()}
                    }
                    if let (identity,hub)=linked {
                        NavigationLink("서비스 연결 및 코드 발급"){BYOAConnectView(hub:hub)}
                        PracticeJobs(hub:hub,identity:identity){
                            gate.lock()
                            Task {try? await identity.forgetExpired()}
                        }
                    } else if let existing {
                        Button("기존 연결 열기"){run {
                            let stamp=gate.epoch
                            guard let hub=try await existing.restore(),gate.open,gate.epoch==stamp else{throw TrainLock.Problem.denied}
                            linked=(existing,hub)
                        }}
                    } else if let host,DCAppAttestService.shared.isSupported {
                        Button("이 기기로 익명 연결"){run {linked=try await gate.connect(host)}}
                    } else {
                        Text("기기 잠금 설정 완료 · Train 익명 연결은 아직 지원되지 않습니다.")
                    }
                }
                if !message.isEmpty {Text(message).foregroundStyle(.red)}
            }.disabled(busy).navigationTitle("AI 연결 · BYOA").navigationBarTitleDisplayMode(.inline)
            .toolbar {ToolbarItem(placement:.confirmationAction){Button("닫기"){gate.lock();dismiss()}}}
        }
        .id(gate.epoch)
        .onChange(of:gate.epoch){_,_ in linked=nil;first="";second="";work?.cancel()}
    }
}

@MainActor private struct PracticeJobs:View {
    @Environment(\.scenePhase) private var phase
    @StateObject private var tool:PracticeTool
    @State private var busy=false
    @State private var failed=false
    private let expired:()->Void
    init(hub:BYOAHub,identity:PracticeIdentity,expired:@escaping ()->Void){
        self.expired=expired
        _tool=StateObject(wrappedValue:PracticeTool(port:hub,scope:identity.connection.host+"."+identity.account.uuidString))
    }
    private func perform(_ action:() async throws -> Void) async {
        guard !busy else{return}
        busy=true;failed=false;defer{busy=false}
        do {try await action()}
        catch BYOAHub.Failure.expired {expired()}
        catch BYOAHub.Failure.server(401) {expired()}
        catch {failed=true}
    }
    var body:some View {
        Section("중구 추리 연습 카드"){
            Button(tool.published ? "후보 갱신":"5분간 후보로 등록"){Task{await perform{try await tool.select(true)}}}
            if tool.proposal != nil {
                Button("후보 해제"){Task{await perform{try await tool.select(false)}}}
            }
            Button("요청 및 결과 조회"){Task{await perform{try await tool.refresh()}}}
            if let job=tool.job {
                if let preview=tool.preview,job.phase == .accepted || job.phase == .pending {
                    Text(preview).task(id:job.phase.rawValue){
                        if job.phase == .accepted {await perform{try await tool.previewShown()}}
                    }
                    if job.phase == .pending {
                        Button("승인하고 카드 열기"){Task{await perform{try await tool.decide(true)}}}
                        Button("거절",role:.destructive){Task{await perform{try await tool.decide(false)}}}
                    }
                } else {Text(job.phase == .completed ? "완료":job.phase == .running ? "실행 기록 확인 중":"요청 종료")}
            }
            if let result=tool.result {Text(result)}
            if failed {Text("처리 결과를 확인하지 못했습니다. 다시 조회해 주세요.")}
        }.disabled(busy)
        .task(id:phase){if phase == .active {await perform{try await tool.refresh()}}}
    }
}

extension Board {
    func presentPracticeHub(){
        guard let controller=window?.rootViewController,controller.presentedViewController==nil else{return}
        controller.present(UIHostingController(rootView:PracticePanel(identity:PracticeIdentity.authenticated)),animated:true)
    }
}
