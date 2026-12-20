import XCTest
import StoreKit
import StoreKitTest
@testable import DispatchLab

final class ReserveTests:XCTestCase {
    @MainActor func testReserve() async throws {
        let session=try SKTestSession(configurationFileNamed:"Reserve")
        session.resetToDefaultState()
        session.clearTransactions()
        session.disableDialogs=true
        let account=UUID().uuidString
        let store=ReserveStore(testAccount:account)
        XCTAssertEqual(store.credits,0)
        await store.load()
        let product=try XCTUnwrap(store.product,store.status)
        XCTAssertEqual(product.price,Decimal(string:"0.99"))
        await store.buy()
        XCTAssertEqual(won(store.credits),"1억 원")
        XCTAssertEqual(won(ReserveLedger.draw),"1,000만 원")
        XCTAssertEqual(won(ReserveLedger.hintPrice),"100만 원")
        XCTAssertEqual(store.credits,100,store.status)
        let receipts=ReserveLedger(account:UUID().uuidString)
        XCTAssertTrue(try receipts.grant("test-1",quantity:1))
        try receipts.spend()
        XCTAssertFalse(try receipts.grant("test-1",quantity:1))
        XCTAssertEqual(try receipts.balance(),90)
        let wallet=ReserveStore(testAccount:account)
        for n in 0..<10 {
            let g=Chase(police:n%2==0,level:7,count:3,start:19)
            g.setStage(n%5+1)
            g.startOperation(.alley)
            let initial=g.police ? g.support:g.cash
            let net=g.escapeMoney
            XCTAssertTrue(wallet.apply(to:g))
            XCTAssertFalse(wallet.apply(to:g))
            XCTAssertEqual(g.police ? g.support:g.cash,initial+10)
            XCTAssertEqual(g.escapeMoney,net)
            XCTAssertEqual(wallet.credits,90-n*10)
        }
        let more=Chase(police:false,level:7,count:3,start:19)
        more.startOperation(.mobility)
        XCTAssertFalse(wallet.apply(to:more))
        XCTAssertFalse(more.funded)
        XCTAssertEqual(wallet.credits,0)
        session.failTransactionsEnabled=true
        await store.load()
        await store.buy()
        store.refresh()
        XCTAssertEqual(store.credits,0)
        session.failTransactionsEnabled=false
        let q=Chase(police:true,level:7,count:3,start:19,seed:0)
        q.setStage(3);q.startOperation(.mobility)
        for n in 0..<2 {
            q.time=Double(n)
            XCTAssertTrue(wallet.requestHint(q))
            XCTAssertFalse(wallet.requestHint(q))
            XCTAssertEqual(wallet.credits,0)
        }
        q.time=2
        XCTAssertFalse(wallet.requestHint(q))
        XCTAssertEqual(q.coach.used,2)
        await store.buy()
        wallet.refresh()
        XCTAssertEqual(wallet.credits,100)
        for n in 2..<5 {
            q.time=Double(n)
            XCTAssertTrue(wallet.requestHint(q))
            XCTAssertFalse(wallet.requestHint(q))
            XCTAssertEqual(wallet.credits,101-n)
        }
        q.time=5
        XCTAssertFalse(wallet.requestHint(q))
        XCTAssertEqual(try ReserveLedger(account:account).balance(),97)
        XCTAssertFalse(q.funded)
        XCTAssertEqual(Score(q).funded,true)
    }
}
