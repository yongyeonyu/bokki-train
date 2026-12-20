import Foundation
import Security
import StoreKit

// Balance and delivered transaction IDs are committed in a single Keychain item.
@MainActor
final class ReserveLedger {
    private struct State:Codable {
        var credits=0
        var delivered=Set<String>()
    }
    enum Failure:Error {case unavailable,empty}
    static let pack=100,draw=Chase.advance,hintPrice=1
    private let query:[String:Any]
    init(account:String){
        query=[kSecClass as String:kSecClassGenericPassword,
               kSecAttrService as String:"com.bokki.train.dispatchlab.reserve.v1",
               kSecAttrAccount as String:account]
    }
    private func read() throws ->State {
        var request=query
        request[kSecReturnData as String]=true
        var item:CFTypeRef?
        let status=SecItemCopyMatching(request as CFDictionary,&item)
        if status==errSecItemNotFound {return State()}
        guard status==errSecSuccess,let data=item as? Data else{throw Failure.unavailable}
        return try JSONDecoder().decode(State.self,from:data)
    }
    private func save(_ state:State)throws {
        let value=[kSecValueData as String:try JSONEncoder().encode(state)]
        let status=SecItemUpdate(query as CFDictionary,value as CFDictionary)
        if status==errSecSuccess {return}
        guard status==errSecItemNotFound else{throw Failure.unavailable}
        var attrs=query.merging(value){_,new in new}
        attrs[kSecAttrAccessible as String]=kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        guard SecItemAdd(attrs as CFDictionary,nil)==errSecSuccess else{throw Failure.unavailable}
    }
    func balance()throws->Int {try read().credits}
    @discardableResult func grant(_ key:String,quantity:Int)throws->Bool {
        var state=try read()
        guard state.delivered.insert(key).inserted else{return false}
        guard quantity>0,quantity<=(Int.max-state.credits)/Self.pack else{throw Failure.unavailable}
        state.credits+=Self.pack*quantity
        try save(state)
        return true
    }
    func spend()throws {try spend(Self.draw)}
    func spend(_ amount:Int)throws {
        var state=try read()
        guard amount>0,state.credits>=amount else{throw Failure.empty}
        state.credits-=amount
        try save(state)
    }
}

@MainActor
final class ReserveStore {
    static let shared=ReserveStore()
    static let productID="com.bokki.train.dispatchlab.reserve100"
    private let ledger:ReserveLedger
    private(set) var product:Product?
    private(set) var credits=0
    private(set) var status=""
    private(set) var busy=false
    var changed:(()->Void)?
    private var listener:Task<Void,Never>?
    init(testAccount:String?=nil){
        #if DEBUG
        let account=testAccount ?? "development"
        #else
        let account="release"
        #endif
        ledger=ReserveLedger(account:account)
        refresh()
    }
    func refresh(){
        do {credits=try ledger.balance()}
        catch {status="비상금 저장소를 열지 못했습니다"}
        changed?()
    }
    func listen(){
        guard listener==nil else{return}
        listener=Task { [weak self] in
            for await update in Transaction.updates {await self?.deliver(update)}
        }
        Task {for await item in Transaction.unfinished {await deliver(item)}}
    }
    func load() async {
        guard !busy else{return}
        busy=true;status="상품 확인 중";changed?()
        defer {busy=false;changed?()}
        do {
            product=try await Product.products(for:[Self.productID]).first{$0.id==Self.productID && $0.type == .consumable}
            status=product==nil ? "스토어에서 상품을 찾지 못했습니다":""
        } catch {status="스토어 연결을 확인해 주세요"}
    }
    func buy() async {
        guard !busy,let product else{return}
        busy=true;status="구매 확인 중";changed?()
        defer {busy=false;changed?()}
        do {
            switch try await product.purchase() {
            case .success(let result):await deliver(result)
            case .pending:status="승인 대기 중 · 승인 후 지급됩니다"
            case .userCancelled:status="구매 취소"
            @unknown default:status="구매를 확인할 수 없습니다"
            }
        } catch {status="구매를 완료하지 못했습니다"}
    }
    func deliver(_ result:VerificationResult<Transaction>) async {
        guard case .verified(let tx)=result else{status="거래 검증 실패 · 미지급";changed?();return}
        guard tx.productID==Self.productID,tx.productType == .consumable else{return}
        guard tx.revocationDate==nil else{await tx.finish();return}
        do {
            let key=tx.environment.rawValue+"-"+String(tx.id)
            let added=try ledger.grant(key,quantity:tx.purchasedQuantity)
            status=added ? "비상금 +"+won(ReserveLedger.pack*tx.purchasedQuantity):"지급 완료"
            refresh()
            await tx.finish()
        } catch {status="저장 실패 · 다음 실행 시 지급 재시도";changed?()}
    }
    func requestHint(_ game:Chase)->Bool {
        game.requestQ {
            do {try ledger.spend(ReserveLedger.hintPrice);refresh();return true}
            catch {refresh();return false}
        }
    }
    func apply(to game:Chase)->Bool {
        guard game.canFund else{return false}
        do {try ledger.spend();game.activateReserve();status="";refresh();return true}
        catch {status="비상금 잔액 또는 저장 상태를 확인하세요";refresh();return false}
    }
}
