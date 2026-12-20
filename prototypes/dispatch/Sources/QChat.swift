import Foundation
import CryptoKit
import Security

struct QPair:Codable {
    let resource:String
    let model:String
    let token:String
    var valid:Bool {
        func matches(_ s:String,_ pattern:String)->Bool {
            s.range(of:pattern,options:.regularExpression).map{String(s[$0])==s} ?? false
        }
        return matches(resource,"^[a-z0-9][a-z0-9-]{0,61}[a-z0-9]$") &&
            matches(model,"^[a-zA-Z0-9][a-zA-Z0-9_.-]{0,127}$") && matches(token,"^[!-~]{16,512}$")
    }
    private static func query(_ name:String)->[String:Any] {
        [kSecClass as String:kSecClassGenericPassword,
         kSecAttrService as String:"com.bokki.train.dispatchlab.q",kSecAttrAccount as String:name]
    }
    private static func get(_ name:String)->Data? {
        var result:CFTypeRef?
        let q=query(name).merging([kSecReturnData as String:true]){a,_ in a}
        guard SecItemCopyMatching(q as CFDictionary,&result)==errSecSuccess else{return nil}
        return result as? Data
    }
    private static func put(_ data:Data,_ name:String)->Bool {
        let q=query(name)
        let attrs:[String:Any]=[kSecValueData as String:data,
            kSecAttrAccessible as String:kSecAttrAccessibleWhenUnlockedThisDeviceOnly]
        let result=SecItemUpdate(q as CFDictionary,attrs as CFDictionary)
        return result==errSecSuccess || (result==errSecItemNotFound &&
            SecItemAdd(q.merging(attrs){a,_ in a} as CFDictionary,nil)==errSecSuccess)
    }
    static func load()->QPair? {
        guard let data=get("azure"),let pair=try? JSONDecoder().decode(Self.self,from:data),pair.valid else{return nil}
        return pair
    }
    func save()->Bool {
        guard valid,let data=try? JSONEncoder().encode(self) else{return false}
        return Self.put(data,"azure")
    }
    static func remove()->Bool {
        let status=SecItemDelete(query("azure") as CFDictionary)
        return status==errSecSuccess || status==errSecItemNotFound
    }

    #if DEBUG && !targetEnvironment(simulator)
    // Provision the owner's development iPad over the paired device channel.
    // Only encrypted bytes and a single-use public key travel via the container.
    static func prepareDevice(){
        let dir=URL.cachesDirectory
        let envelope=dir.appending(path:"q-setup.bin")
        let pub=dir.appending(path:"q-public.bin")
        let marker=dir.appending(path:"q-setup.status")
        let fm=FileManager.default
        SecItemDelete(query("relay") as CFDictionary)
        try? fm.removeItem(at:URL.libraryDirectory.appending(path:"QPair.json"))
        do {
            if fm.fileExists(atPath:envelope.path) {
                defer {try? fm.removeItem(at:envelope)}
                guard let bytes=get("setup") else{return}
                let secret=try P256.KeyAgreement.PrivateKey(rawRepresentation:bytes)
                let sealed=try Data(contentsOf:envelope)
                let peer=try P256.KeyAgreement.PublicKey(x963Representation:sealed.prefix(65))
                let shared=try secret.sharedSecretFromKeyAgreement(with:peer)
                let key=shared.hkdfDerivedSymmetricKey(using:SHA256.self,salt:secret.publicKey.x963Representation,sharedInfo:Data("dispatch-q".utf8),outputByteCount:32)
                let clear=try AES.GCM.open(AES.GCM.SealedBox(combined:sealed.dropFirst(65)),using:key)
                let settings=try JSONDecoder().decode(Self.self,from:clear)
                guard settings.save(),let pair=load() else{return}
                SecItemDelete(query("setup") as CFDictionary)
                try? fm.removeItem(at:pub)
                try Data("saved".utf8).write(to:marker,options:.atomic)
                Task {
                    do {
                        var q=QConversation()
                        let question="내 별명은 달토끼입니다. 짧게 인사해 주세요."
                        let first=try await q.ask(question,context:"연결 확인",pair:pair)
                        q.remember(question,first)
                        let second=try await q.ask("방금 말한 내 별명은 뭐예요?",context:"연결 확인",pair:pair)
                        try Data((second.contains("달토끼") ? "direct-history-ok":"direct-ok").utf8).write(to:marker,options:.atomic)
                    } catch {
                        let code=(error as? URLError)?.errorCode ?? 0
                        try? Data("failed-\(code)".utf8).write(to:marker,options:.atomic)
                    }
                }
            } else if load()==nil {
                let secret=P256.KeyAgreement.PrivateKey()
                if put(secret.rawRepresentation,"setup") {
                    try secret.publicKey.x963Representation.write(to:pub,options:.atomic)
                }
            }
        } catch {try? Data("import-error".utf8).write(to:marker,options:.atomic)}
    }
    #endif
}

private final class NoQRedirect:NSObject,URLSessionTaskDelegate {
    func urlSession(_ session:URLSession,task:URLSessionTask,willPerformHTTPRedirection response:HTTPURLResponse,
                    newRequest request:URLRequest,completionHandler:@escaping (URLRequest?)->Void){completionHandler(nil)}
}

struct QConversation {
    private(set) var history=[String]()
    mutating func remember(_ question:String,_ response:String) {
        history=Array((history+["나: "+String(question.prefix(145)),"Q: "+String(response.prefix(145))]).suffix(6))
    }
    func makeRequest(_ text:String,context:String,pair:QPair)throws->URLRequest {
        struct Input:Encodable {let question,context:String;let history:[String]}
        struct Body:Encodable {
            let model,input,instructions:String
            let store=false
            let max_output_tokens=256
        }
        guard pair.valid,text.utf16.count<=600,context.utf16.count<=550,!text.isEmpty,
              let url=URL(string:"https://"+pair.resource+".openai.azure.com/openai/v1/responses") else {throw URLError(.badURL)}
        let input=try JSONEncoder().encode(Input(question:text,context:context,history:history))
        let prompt=String(decoding:input,as:UTF8.self)
        let privateData=#"(?i)\bsk-[\w-]{15,}|[\w.+-]+@[\w.-]+\.[a-z]+|01[016789][- ]?\d{3,4}[- ]?\d{4}|\d{6}-?\d{7}|bearer\s|https?:|file:|data:|-?\d{1,3}\.\d+\s*[,; ]\s*-?\d{1,3}\.\d+"#
        guard !prompt.contains(pair.token),prompt.range(of:privateData,options:.regularExpression)==nil else {throw URLError(.dataNotAllowed)}
        let instructions="너는 대구 중구 추리 게임 가가 가가?의 중재자 Q야. 유쾌한 대구 말투의 존댓말로 잡담과 후속 질문에도 자연스럽게 답해. 음성으로 읽을 짧은 한두 문장, 75자 이내로 말해. 공개 정보와 추천 경로만 사용해. 숨은 위치나 미래 사건을 지어내거나 직접 조작했다고 말하지 마."
        var request=URLRequest(url:url,timeoutInterval:16)
        request.httpMethod="POST"
        request.setValue("application/json",forHTTPHeaderField:"Content-Type")
        request.setValue(pair.token,forHTTPHeaderField:"api-key")
        request.httpBody=try JSONEncoder().encode(Body(model:pair.model,input:prompt,instructions:instructions))
        return request
    }
    static func decode(_ data:Data)throws->String {
        struct Reply:Decodable {
            struct Block:Decodable {
                struct Part:Decodable {let type:String;let text:String?}
                let type:String;let content:[Part]?
            }
            let status:String;let output:[Block]
        }
        let response=try JSONDecoder().decode(Reply.self,from:data)
        let text=response.output.filter{$0.type=="message"}.flatMap{$0.content ?? []}
            .filter{$0.type=="output_text"}.compactMap{$0.text}.joined().trimmingCharacters(in:.whitespacesAndNewlines)
        guard response.status=="completed",!text.isEmpty else {throw URLError(.cannotDecodeContentData)}
        return String(text.prefix(150))
    }
    func ask(_ text:String,context:String,pair:QPair) async throws -> String {
        let request=try makeRequest(text,context:context,pair:pair)
        let config=URLSessionConfiguration.ephemeral
        config.urlCache=nil;config.urlCredentialStorage=nil;config.httpCookieStorage=nil
        let session=URLSession(configuration:config,delegate:NoQRedirect(),delegateQueue:nil)
        defer{session.invalidateAndCancel()}
        let (data,response)=try await session.data(for:request)
        guard let http=response as? HTTPURLResponse else {throw URLError(.badServerResponse)}
        if [401,403].contains(http.statusCode) {throw URLError(.userAuthenticationRequired)}
        guard http.statusCode==200,data.count<65536 else{throw URLError(.badServerResponse)}
        return try Self.decode(data)
    }
}
