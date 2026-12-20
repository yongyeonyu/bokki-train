import XCTest
import UIKit
import AVFAudio
@testable import DispatchLab

final class ChapterTests:XCTestCase {
    @MainActor func testTrainQSettings() throws {
        let suite = UUID().uuidString
        let store = try XCTUnwrap(UserDefaults(suiteName:suite))
        defer {store.removePersistentDomain(forName:suite)}
        for key in [TrainQSettings.speech,TrainQSettings.guidance] {
            XCTAssertTrue(TrainQSettings.enabled(key,in:store))
            store.set(false,forKey:key)
            XCTAssertFalse(TrainQSettings.enabled(key,in:try XCTUnwrap(UserDefaults(suiteName:suite))))
            XCTAssertTrue(TrainQSettings.enabled(key == TrainQSettings.speech ? TrainQSettings.guidance : TrainQSettings.speech,in:store))
            store.set(true,forKey:key)
        }
        XCTAssertNil(PracticeIdentity.authenticated)
        let panel = UIHostingController(rootView:PracticePanel(identity:nil))
        panel.view.frame = CGRect(x:0,y:0,width:390,height:844)
        panel.view.layoutIfNeeded()
    }
    @MainActor func testCueAssetsAndTransitions() throws {
        for cue in GameCue.allCases {
            let data=try XCTUnwrap(NSDataAsset(name:cue.rawValue)?.data)
            let player=try AVAudioPlayer(data:data)
            XCTAssertTrue((0.2...0.8).contains(player.duration))
            XCTAssertEqual(player.numberOfChannels,1)
        }
        let board=Board(frame:.zero)
        var heard=[GameCue]()
        board.playCue={heard.append($0)}
        board.activate(.story(false));board.activate(.playChapter)
        let g=try XCTUnwrap(board.game)
        board.activate(.action(0))
        XCTAssertGreaterThan(g.hidden,g.time)
        board.activate(.action(0))
        XCTAssertEqual(heard,[.item])
        for _ in 0..<2 {
            g.alley=Alley(police:false,layout:0,nearby:false,immobile:false,expanded:true)
            board.updateSceneAudio();board.updateSceneAudio()
            g.alley=nil;board.updateSceneAudio()
        }
        g.finish(true)
        board.updateSceneAudio();board.updateSceneAudio()
        XCTAssertEqual(heard,[.item,.chase,.chase,.cuffs])
        board.activate(.retry)
        board.game?.finish(false)
        board.updateSceneAudio()
        XCTAssertEqual(heard.count,4)
    }
    func testQConversationWindow(){
        var chat=QConversation()
        for n in 0...4 {chat.remember("질문 "+String(n),"대답 "+String(n))}
        XCTAssertEqual(chat.history.count,6)
        XCTAssertEqual(chat.history.first,"나: 질문 2")
        XCTAssertEqual(chat.history.last,"Q: 대답 4")
    }
    func testDirectAzureRequest() throws {
        let pair=QPair(resource:"test-q",model:"gpt-4o",token:"mockcredential123456789")
        var chat=QConversation()
        chat.remember("이전 질문","이전 답변")
        let request=try chat.makeRequest("지금 어디야",context:"형사",pair:pair)
        XCTAssertEqual(request.url?.absoluteString,"https://test-q.openai.azure.com/openai/v1/responses")
        XCTAssertEqual(request.value(forHTTPHeaderField:"api-key"),pair.token)
        let body=try XCTUnwrap(request.httpBody)
        let payload=try XCTUnwrap(JSONSerialization.jsonObject(with:body) as? [String:Any])
        XCTAssertEqual(payload["store"] as? Bool,false)
        XCTAssertTrue((payload["input"] as? String)?.contains("이전 답변")==true)
        XCTAssertFalse(String(decoding:body,as:UTF8.self).contains(pair.token))
        XCTAssertThrowsError(try chat.makeRequest("테스트",context:"",pair:QPair(resource:"bad.invalid/",model:pair.model,token:pair.token)))
        XCTAssertThrowsError(try chat.makeRequest("010-0000-0000",context:"",pair:pair))
    }
    func testAzureReply() throws {
        let json=#"{"status":"completed","output":[{"type":"message","content":[{"type":"output_text","text":"동성로예요."}]}]}"#
        XCTAssertEqual(try QConversation.decode(Data(json.utf8)),"동성로예요.")
        XCTAssertThrowsError(try QConversation.decode(Data(json.replacingOccurrences(of:"completed",with:"incomplete").utf8)))
    }
    @MainActor func testQVoiceReadOnly() async throws {
        XCTAssertEqual(QIntent("큐야 어디로 가야 돼"),.route)
        XCTAssertEqual(QIntent("돈 얼마나 남았어"),.status)
        XCTAssertEqual(QIntent("변장 할까"),.item)
        XCTAssertEqual(QIntent("안녕"),.help)
        for police in [false,true] {
            let g=JungGu.game(police:police,seed:3)
            let reader=QReader()
            let funds=g.balance, budget=g.budget, before=g.focus.goal, clock=g.time
            let destination=g.guidance()?.node
            let route=try await reader.answer(.route,game:g)
            XCTAssertNotNil(route?.node)
            XCTAssertEqual(route?.node,destination)
            let status=try await reader.answer(.status,game:g)
            XCTAssertTrue(status?.text.contains(police ? "수사비":"도주비")==true)
            let item=try await reader.answer(.item,game:g)
            XCTAssertTrue(item?.text.contains(police ? "수색":"변장")==true)
            XCTAssertEqual(g.balance,funds);XCTAssertEqual(g.budget,budget)
            XCTAssertEqual(g.focus.goal,before);XCTAssertEqual(g.time,clock)
            g.finish(false)
            let expired=try await reader.answer(.route,game:g)
            XCTAssertNil(expired)
        }
    }
    func testAllLeads(){
        XCTAssertEqual(Casebook.files.count,10)
        for i in Casebook.files.indices {
            for police in [true,false] {
                for v in 0...1 {
                    var b=Casebook(index:i,police:police,variant:v)
                    XCTAssertFalse(b.file.leads[v].isEmpty)
                    XCTAssertFalse(b.file.reasons[v].isEmpty)
                    for p in 0...1 {
                        b.pick=p
                        XCTAssertTrue(b.result.contains(b.options[p]))
                        XCTAssertEqual(b.result.hasPrefix("검거"),police == (p==b.answer))
                    }
                }
            }
        }
    }
    @MainActor func testBoard() throws {
        for size in [CGSize(width:844,height:390),CGSize(width:1024,height:768)] {
            let board=Board(frame:CGRect(origin:.zero,size:size))
            func draw(_ name:String) {
                let image=UIGraphicsImageRenderer(size:size).image { _ in board.draw(board.bounds) }
                let attachment=XCTAttachment(image:image)
                attachment.name=name
                attachment.lifetime = .keepAlways
                add(attachment)
            }
            draw("title")
            for police in [true,false] {
                let start=CGPoint(x:size.width*0.65,y:size.height*(police ? 0.48:0.65))
                XCTAssertEqual(board.hit(start),.story(police))
                board.activate(.story(police));draw("intro")
                XCTAssertEqual(board.hit(CGPoint(x:size.width*0.16,y:size.height*0.08)),.difficulty)
                XCTAssertEqual(board.hit(CGPoint(x:size.width*0.84,y:size.height*0.08)),.reserve)
                board.activate(.difficulty);board.activate(.rank(4))
                board.activate(.nextScene)
                if police {board.activate(.nextScene)}
                draw("brief")
                board.activate(.playChapter);draw("map")
                let g=try XCTUnwrap(board.game)
                XCTAssertEqual(g.stage,4);XCTAssertFalse(g.funded);XCTAssertTrue(g.chapter);XCTAssertEqual(g.police,police)
                for i in 0..<7 {XCTAssertEqual(board.hit(board.point(i)),.node(i))}
                XCTAssertEqual(g.sites[0].name,"대구중부경찰서")
                XCTAssertTrue(g.cops.allSatisfy{$0.at==0})
                board.activate(.node(3))
                XCTAssertEqual(g.focus.goal,3)
                // Exercise the footage choice without a random pursuit interrupting the clock.
                g.nextDecision=999;g.nextPlan=999
                g.cops=[Unit(at:0),Unit(at:0)]
                g.thief=Unit(at:2,route:[3],progress:0.1,duration:20)
                g.advanceWallTime(12.2*g.wallSecondsPerMinute)
                XCTAssertTrue(g.videoDelivered)
                board.activate(.chapterHelp);draw("Q")
                let pick=try XCTUnwrap(board.hit(CGPoint(x:size.width*0.7,y:size.height*0.62)))
                guard case .casePlan(let n)=pick else {return XCTFail("missing case choice")}
                board.activate(pick)
                XCTAssertTrue(g.choiceMade)
                if police {XCTAssertEqual(g.focus.goal,n)}
                else {XCTAssertTrue(g.backDoor);XCTAssertEqual(g.focus.goal,6)}
                board.activate(.chapterHelp)
                board.activate(.chapterChoice(1))
                XCTAssertEqual(g.focus.goal,1)
                g.finish(police);draw("ending")
                board.activate(.review(0));draw("replay");board.activate(.review(5))
                board.activate(.home);draw("back")
            }
            board.activate(.bookPage(1));draw("casebook")
            board.activate(.bookRole);board.activate(.bookPick(0));draw("deduction")
            board.activate(.bookPage(-1))
            board.activate(.free);draw("free");board.activate(.start);draw("free setup")
        }
    }
}

extension ChapterTests {
    @MainActor func testFacilities() throws {
        XCTAssertEqual(Facility.all.count,13)
        let cityKit=try XCTUnwrap(UIImage(named:"FacilityMap")?.cgImage)
        XCTAssertEqual(cityKit.width,4608)
        XCTAssertEqual(cityKit.height,2732)
        for size in [CGSize(width:844,height:390),CGSize(width:1024,height:768)] {
            for police in [true,false] {
                let board=Board(frame:CGRect(origin:.zero,size:size))
                func draw() {
                    _=UIGraphicsImageRenderer(size:size).image{_ in board.draw(board.bounds)}
                }
                board.activate(.story(police));board.activate(.playChapter);draw()
                let g=try XCTUnwrap(board.game)
                let frame=board.cityFrame
                for i in 0..<7 {XCTAssertEqual(board.hit(board.point(i)),.node(i))}
                for (i,f) in Facility.all.enumerated() {
                    let target=f.target(frame)
                    XCTAssertEqual(board.hit(CGPoint(x:target.midX,y:target.midY)),.facility(i))
                    board.activate(.facility(i))
                    XCTAssertTrue(g.sites.indices.contains(f.node))
                    XCTAssertFalse(f.info(g).0.isEmpty)
                }
                let hospital=try XCTUnwrap(Facility.all.firstIndex{$0.kind=="병원"})
                board.activate(.facility(hospital));draw()
                func check(_ h:Hit) throws {
                    let area=try XCTUnwrap(board.hits.last(where:{$0.1==h})?.0)
                    XCTAssertTrue(board.bounds.contains(area))
                    XCTAssertEqual(board.hit(CGPoint(x:area.midX,y:area.midY)),h)
                }
                try check(.facilityGo)
                XCTAssertFalse(board.hits.contains{$0.1 == .facilityUse})
                board.activate(.dismissFacility);draw()
                board.activate(.facility(hospital));draw()
                let before=g.balance
                board.activate(.facilityUse)
                XCTAssertEqual(g.balance,before)
                XCTAssertEqual(g.boost,0)
                let index=try XCTUnwrap(Facility.all.firstIndex{$0.kind==(police ? "경찰서":"모텔")})
                let stop=Facility.all[index]
                board.activate(.facility(index))
                board.activate(.facilityUse)
                XCTAssertTrue(g.visited.isEmpty)
                board.activate(.facilityGo)
                XCTAssertEqual(g.focus.goal,stop.node)
                for _ in 0..<180 where !g.focus.route.isEmpty {g.tick(1.0/30)}
                board.checkArrival(g);draw()
                XCTAssertEqual(g.focus.at,stop.node)
                XCTAssertTrue(g.rewardedStops.contains(stop.node))
                if !police {XCTAssertEqual(g.rivals.express,1)}
                XCTAssertFalse(g.visited.contains(stop.node))
                try check(.facilityUse)
                let money=police ? g.budget:g.balance
                board.activate(.facilityUse)
                XCTAssertTrue(g.visited.contains(stop.node))
                XCTAssertTrue(police ? g.rivals.ambush:g.hidden>g.time)
                let remaining=police ? g.budget:g.balance
                XCTAssertLessThan(remaining,money)
                board.activate(.facilityUse);XCTAssertEqual(police ? g.budget:g.balance,remaining)
                let paused=g.time
                board.activate(.facility(hospital));board.activate(.facilityGo);draw()
                XCTAssertEqual(g.focus.goal,Facility.all[hospital].node)
                XCTAssertEqual(g.time,paused)
            }
        }
    }
}

extension ChapterTests {
    func testDistrictExposure(){
        let g=JungGu.game(police:true,seed:1)
        g.liveRoads=true;g.identity=100
        g.thief=Unit(at:2,route:[3])
        for _ in 0..<14 {
            let before=g.thief
            g.thief.progress+=0.065
            g.followSteps(before)
            g.sighting()
        }
        for (level,count) in [(0,0),(24,0),(25,2),(49,2),(50,5),(74,5),(75,9),(99,9),(100,14)] {
            g.identity=level
            XCTAssertEqual(g.visibleTrail.count,count)
            XCTAssertEqual(g.seesRunner,level==100)
        }
        g.identity=25;g.time+=0.7
        XCTAssertTrue(g.visibleTrail.isEmpty)
        g.identity=50;XCTAssertEqual(g.visibleTrail.count,5)
        g.disguise(1);g.time+=2
        XCTAssertTrue(g.visibleTrail.isEmpty)
        g.identity=100;XCTAssertTrue(g.seesRunner)
    }
    @MainActor func testEchoDirection() {
        XCTAssertTrue(Board.echoDots([],scale:1).isEmpty)
        let samples=(0...6).map { CGPoint(x:$0*20,y:30) }
        for points in [samples,Array(samples.reversed())] {
            let end=points.last!
            let dots=Board.echoDots(points+[end,end],scale:1.6)
            XCTAssertEqual(dots.map{$0.point},points)
            XCTAssertEqual(dots.last?.point,end)
            XCTAssertTrue(zip(dots,dots.dropFirst()).allSatisfy{$0.radius < $1.radius && $0.opacity < $1.opacity})
        }
        let aged=Board.echoDots(samples,scale:1,ages:[15,12,10,8,5,3,0])
        XCTAssertEqual(aged.first?.opacity,0)
        XCTAssertEqual(aged.last?.opacity,1)
        XCTAssertEqual(Board.echoDots([.zero,.zero],scale:1).count,1)
    }
}

extension ChapterTests {
    func testCityAlley() {
        for i in 0..<3 {
            let a=Alley(police:false,layout:i,nearby:false,immobile:false,expanded:true)
            XCTAssertEqual(a.cols*a.rows,77)
            for n in 0..<77 where !a.walls.contains(n) && n != a.runner {
                XCTAssertFalse(a.path(a.runner,n).isEmpty)
            }
            for n in a.gates+[a.partner,a.officer,a.sideExit,a.shortcutExit] {XCTAssertFalse(a.walls.contains(n))}
            XCTAssertFalse(a.neighbors(10).contains(11))
        }
        let g=JungGu.game(police:true,seed:7)
        g.guardCorners(4)
        XCTAssertEqual(g.guardTime[0],0)
        g.cops[1]=Unit(at:2)
        g.guardCorners(3)
        g.encounter(5)
        XCTAssertEqual(g.alley?.backupAt,0)
        XCTAssertEqual(g.alley?.cols,11)
        XCTAssertEqual(ReplayFrame(g,"").alleyColumns,11)
    }
}

extension ChapterTests {
    func testFasterBaseRate(){
        for police in [true,false] {
            for rate in [1,2,4,8] {
                let g=JungGu.game(police:police,seed:3)
                g.rate=rate
                g.advanceWallTime(g.wallSecondsPerMinute/Double(rate))
                XCTAssertEqual(g.time,1,accuracy:0.034)
                g.beginPursuit(false,"시험",g.thief.at)
                XCTAssertEqual(g.wallSecondsPerMinute,1)
            }
        }
    }
}

extension ChapterTests {
    func testDoorsAndEffects(){
        for police in [true,false] {
            for f in Facility.all {
                let g=JungGu.game(police:police,seed:4)
                XCTAssertEqual(JungGu.district.nodes[f.node],f.entrance)
                for start in g.sites.indices where start != f.node {
                    XCTAssertEqual(g.plan(start,f.node,cop:police).last,f.node)
                    XCTAssertEqual(g.plan(f.node,start,cop:police).last,start)
                }
                g.visit(f);XCTAssertTrue(g.visited.isEmpty)
                if police {g.cops[0]=Unit(at:f.node)} else {g.thief=Unit(at:f.node)}
                g.visit(f)
                XCTAssertTrue(g.visited.contains(f.node),f.kind)
                let funds=police ? g.budget:g.balance
                g.visit(f);XCTAssertEqual(funds,police ? g.budget:g.balance)
                if f.kind=="PC방" && !police {
                    g.beginPursuit(false,"시험",f.node)
                    XCTAssertTrue(g.alley?.gates.contains(5)==true)
                }
                if f.kind=="백화점" {XCTAssertEqual(g.boardingTime,police ? 3.5:0.3)}
            }
        }
        let g=JungGu.game(police:true,seed:4)
        g.time=4
        XCTAssertEqual(g.streetAdvice().0,5)
        g.support=0
        XCTAssertEqual(g.streetAdvice().0,3)
    }
}

extension ChapterTests {
    func testHeadOnEveryRoad(){
        for road in JungGu.paths {
            for (a,b) in [(road.a,road.b),(road.b,road.a)] {
                for level in [5,100] {
                    let g=JungGu.game(police:false,seed:2)
                    g.nextPlan=999
                    g.nextTip=999
                    g.cops=[Unit(at:a,route:[b])]
                    g.thief=Unit(at:b,route:[a])
                    g.identity=level
                    for _ in 0..<600 {
                        g.tick(1.0/30)
                        if g.alley != nil {break}
                    }
                    XCTAssertNotNil(g.alley,"road \(a)–\(b), level \(level)")
                    XCTAssertNil(g.outcome)
                }
            }
        }
    }

    func testDisguiseSingleRollAndRange(){
        var passes=0
        for seed in 1...20 {
            let g=JungGu.game(police:false,seed:2)
            g.market.seed=UInt64(seed)
            g.hidden=99
            let c=Unit(at:0,route:[1],progress:0.49)
            let t=Unit(at:1,route:[0],progress:0.49)
            g.cops=[c];g.thief=t
            g.cops[0].progress=0.51;g.thief.progress=0.51
            g.encounter(0.1,previousCops:[c],previousThief:t)
            if g.alley==nil {
                passes+=1
                g.encounter(10)
                XCTAssertNil(g.alley)
            }
        }
        XCTAssertGreaterThan(passes,0)
        XCTAssertLessThan(passes,20)
        let g=JungGu.game(police:true,seed:2)
        g.cops=[Unit(at:0,route:[1],progress:0.1)]
        g.thief=Unit(at:0,route:[1],progress:0.4)
        g.identity=99;g.encounter(5)
        XCTAssertNil(g.alley)
        g.identity=100;g.encounter(5)
        XCTAssertNotNil(g.alley)
    }

    @MainActor func testFeedback() throws {
        let board=Board(frame:CGRect(x:0,y:0,width:1024,height:768))
        board.activate(.story(false));board.activate(.playChapter)
        let g=try XCTUnwrap(board.game)
        let before=g.balance
        board.activate(.action(0))
        XCTAssertTrue(board.itemNotice.contains(preciseWon(before-g.balance)))
        XCTAssertTrue(g.itemEffects.contains("변장 60분"))
        let after=g.balance
        board.activate(.action(0))
        XCTAssertEqual(after,g.balance)
        XCTAssertTrue(board.itemNotice.contains("차감 없음"))
        board.activate(.action(1))
        XCTAssertTrue(g.itemEffects.contains("가속 ×1.7 10분"))
        let image=UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}
        let shot=XCTAttachment(image:image)
        shot.name="ItemFeedback";shot.lifetime = .keepAlways;add(shot)
        g.time+=60
        XCTAssertTrue(g.cooling)
        board.activate(.action(0))
        XCTAssertTrue(g.cooling)
        g.time+=30
        XCTAssertFalse(g.cooling)
        XCTAssertFalse(g.itemEffects.contains{$0.contains("변장") || $0.contains("가속")})
    }
}

extension ChapterTests {
    func testMaskedTurn(){
        let g=JungGu.game(police:false,seed:2)
        let r=JungGu.paths[0]
        g.thief=Unit(at:r.a,route:[r.b],progress:0.5,duration:3)
        let funds=g.balance
        g.thief.legKind=2
        XCTAssertFalse(g.disguisedTurn())
        XCTAssertEqual(g.balance,funds)
        g.thief.legKind=0
        XCTAssertTrue(g.disguisedTurn())
        XCTAssertTrue(g.thief.returning)
        XCTAssertEqual(g.balance,funds-g.cost(2))
        XCTAssertTrue(g.disguisedTurn())
        XCTAssertFalse(g.thief.returning)
        XCTAssertEqual(g.balance,funds-g.cost(2))
        g.time+=60
        XCTAssertFalse(g.disguisedTurn())
        g.time+=30
        g.cash=1
        XCTAssertFalse(g.disguisedTurn())
        XCTAssertFalse(g.thief.returning)
    }
    func testMaskedAlleyEscape(){
        let g=JungGu.game(police:false,seed:2)
        let a=Alley(police:false,layout:0,nearby:false,immobile:false,expanded:true)
        g.alley=a
        a.runner=2;a.officer=1;a.phase = .surround;a.held=0.71
        let funds=g.balance
        XCTAssertTrue(g.disguisedTurn())
        XCTAssertEqual(a.runner,1)
        XCTAssertEqual(a.officer,2)
        XCTAssertEqual(a.phase,.chase)
        XCTAssertFalse(g.disguisedTurn())
        XCTAssertEqual(g.balance,funds-g.cost(2))
        a.order(0)
        a.advance(0.1,pace:1)
        XCTAssertEqual(a.phase,.escaped)
    }
}

extension ChapterTests {
    func testIndependentClockAndTricks() throws {
        for speed in [1,2,4,8] {
            let g=JungGu.game(police:false,seed:2)
            g.rate=speed;g.beginPursuit(false,"연습",2)
            let a=try XCTUnwrap(g.alley)
            let start=a.officer
            g.distract()
            g.advanceWallTime(0.6)
            XCTAssertEqual(a.elapsed,0.6,accuracy:0.034)
            XCTAssertEqual(start,a.officer)
            XCTAssertEqual(a.smokeLeft,0.9,accuracy:0.034)
            g.cycleRate()
            XCTAssertEqual(g.rate,speed)
            g.distract()
            XCTAssertLessThan(a.smokeLeft,1)
        }
        let g=JungGu.game(police:false,seed:3)
        g.distract()
        XCTAssertTrue(g.trickUsed)
        XCTAssertEqual(g.lureUntil,5)
        g.beginPursuit(false,"연습",2)
        g.distract()
        XCTAssertEqual(g.alley?.smokeLeft,0)
    }
    func testDelayedSignalAndHQ() throws {
        let g=JungGu.game(police:true,seed:6)
        g.nextDecision=999;g.nextTip=999
        g.requestOfficer()
        XCTAssertNil(g.reinforcementAt)
        g.tick(0.01)
        g.thief=Unit(at:4)
        g.tick(2)
        XCTAssertNil(g.radar)
        XCTAssertNotNil(g.suggestion)
        g.tick(1.1)
        XCTAssertEqual(g.radar?.point.nearest,2)
        g.disguise(60)
        XCTAssertNil(g.radar)
        g.tick(0.01);g.tick(5)
        XCTAssertNil(g.radar)
        g.tick(1.1)
        XCTAssertEqual(g.radar?.coarse,true)
        g.time=23;g.requestOfficer()
        XCTAssertNil(g.reinforcementAt)
        g.time=24;g.requestOfficer()
        g.tick(2.9)
        XCTAssertEqual(g.cops.count,2)
        g.tick(0.2)
        XCTAssertEqual(g.cops.count,3)
        XCTAssertEqual(g.cops[2].at,0)
        g.requestOfficer()
        XCTAssertNil(g.reinforcementAt)
        g.selected=2;g.order(3)
        XCTAssertEqual(g.focus.goal,3)
    }
    func testPassagesAndRemoteUse() throws {
        for f in Facility.all {XCTAssertEqual(JungGu.paths.filter{$0.next(f.node) != nil}.count,1)}
        for (n,dest) in Chase.secretExits {
            let g=JungGu.game(police:false,seed:3)
            g.thief=Unit(at:n);g.takePassage()
            XCTAssertNil(g.passageExit)
            XCTAssertFalse(g.passageUsed)
            g.time=8;g.takePassage()
            XCTAssertEqual(g.thief.at,dest)
            XCTAssertNil(g.passageExit)
            XCTAssertTrue(g.readyFacilities.contains(dest))
            g.thief=Unit(at:3)
            let f=Facility.all[dest-7]
            g.visit(f)
            XCTAssertTrue(g.visited.contains(dest))
            XCTAssertFalse(g.readyFacilities.contains(dest))
            let p=JungGu.game(police:true,seed:3)
            p.thief=Unit(at:n);p.takePassage()
            XCTAssertEqual(p.thief.at,n)
        }
    }
    func testUnpaidRouteAndChaseClock(){
        let g=JungGu.game(police:false,seed:1)
        g.liveRoads=true
        g.order(6)
        let legs=g.thief.route.count
        XCTAssertGreaterThan(legs,1)
        g.rivals.freeLegs=1
        XCTAssertEqual(g.remainingFare(.taxi),(legs-1)*1000)
        g.thief=g.move(g.thief,0.1,false)
        XCTAssertEqual(g.remainingFare(.taxi),(legs-1)*1000)
        XCTAssertEqual(g.expenses,0)
        g.cops[0]=Unit(at:2)
        g.rate=8;g.nextPlan=999
        g.beginPursuit(false,"발견",2)
        g.advanceWallTime(0.5)
        XCTAssertTrue(g.pursuing)
        XCTAssertLessThan(g.time,0.1)
        XCTAssertGreaterThan(g.pressure,0.24)
    }
    private func taxiGame(_ police:Bool=false)->Chase {
        let g=JungGu.game(police:police,seed:3)
        g.liveRoads=true;g.nextPlan=999;g.nextDecision=999
        g.thief=Unit(at:2,route:[3],progress:0.5,duration:2)
        return g
    }
    func testTaxiAndBluff(){
        for fake in [true,false] {
            let g=taxiGame()
            g.reserveTaxi(6);g.reserveTaxi(4)
            XCTAssertEqual(g.balance,17700)
            XCTAssertEqual(g.availableCash,17000)
            XCTAssertNil(g.dispatchNote)
            if fake {g.dropTaxi(4)}
            for _ in 0..<7 {g.tick(Chase.chapterStep)}
            XCTAssertEqual(g.dispatchNote?.to,6)
            XCTAssertEqual(g.dispatchNote?.cancelled,false)
            for _ in 0..<26 {g.tick(Chase.chapterStep)}
            XCTAssertEqual(g.thief.route.first,fake ? 4:6)
            XCTAssertEqual(g.thief.legRide,fake ? .motor:.taxi)
            XCTAssertEqual(g.balance,fake ? 17050:17000)
            XCTAssertEqual(g.fares,g.expenses)
            XCTAssertNil(g.booking)
        }
    }
    func testTaxiInspection(){
        let g=taxiGame(true)
        g.cops[0]=Unit(at:3)
        for _ in 0..<8 {g.tick(Chase.chapterStep)}
        XCTAssertNotNil(g.dispatchNote)
        g.verifyTaxi()
        XCTAssertTrue(g.checkingTaxi)
        for _ in 0..<24 {g.tick(Chase.chapterStep)}
        XCTAssertNil(g.dispatchNote)
        XCTAssertTrue(g.stopNotice.contains("탑승 확인"))
    }
    func testDirectionalSeal(){
        let g=taxiGame(true)
        g.thief.progress=0.03
        g.cops=[Unit(at:2),Unit(at:2)]
        g.beginPursuit(false,"발견",2)
        for _ in 0..<80 {g.encounter(Chase.chapterStep)}
        XCTAssertEqual(g.pressure,0.8,accuracy:0.001)
        XCTAssertNil(g.outcome)
        g.setGate(1,3)
        g.thief.duration=500
        for _ in 0..<17 {g.tick(Chase.chapterStep)}
        XCTAssertTrue(g.sealedRoad)
        XCTAssertFalse(g.captured)
        for _ in 0..<14 {g.tick(Chase.chapterStep)}
        XCTAssertTrue(g.captured)
    }
    func testBookingClockAndReversal(){
        let g=taxiGame()
        g.rate=8;g.reserveTaxi(6);g.advanceWallTime(0.4)
        XCTAssertLessThan(g.roadClock,0.5)
        g.reverse()
        for _ in 0..<9 {g.tick(Chase.chapterStep)}
        XCTAssertEqual(g.availableCash,17700)
        XCTAssertNil(g.booking)
    }
    @MainActor func testTacticalHUD() throws {
        for police in [false,true] {
            let board=Board(frame:CGRect(x:0,y:0,width:1024,height:768))
            board.activate(.story(police));board.activate(.playChapter)
            let g=try XCTUnwrap(board.game)
            g.thief=Unit(at:2,route:[3],progress:0.5,duration:2)
            g.nextDecision=999;g.nextPlan=999
            if police {
                g.cops[0]=Unit(at:3)
                for _ in 0..<8 {g.tick(Chase.chapterStep)}
            }
            func render(_ name:String,_ hit:Hit) throws {
                let image=UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}
                let a=XCTAttachment(image:image);a.name=name;a.lifetime = .keepAlways;add(a)
                let r=try XCTUnwrap(board.hits.last(where:{$0.1==hit})?.0)
                XCTAssertEqual(board.hit(CGPoint(x:r.midX,y:r.midY)),hit)
                board.activate(hit)
            }
            if police {try render("BlockP1",.gate(3,6))}
            else {
                try render("BookP1",.bookTaxi(3,6))
                try render("FakeP1",.feint(3,4))
                XCTAssertEqual(g.thief.route.last,4)
            }
        }
    }
    func testRoadChaseAndLedger(){
        let g=JungGu.game(police:false,seed:10)
        g.liveRoads=true
        let start=g.funds
        g.order(3)
        g.thief=g.move(g.thief,0.1,false)
        XCTAssertEqual(g.fares,1000)
        g.beginPursuit(false,"발견",2)
        XCTAssertNil(g.alley)
        g.pursuitAction();g.pursuitAction()
        XCTAssertEqual(g.expenses,1500)
        XCTAssertEqual(g.funds,start-1500)
        XCTAssertEqual(g.receipts,start)
        g.cash+=3
        XCTAssertEqual(g.receipts,start+3000)
        for _ in 0..<10 {g.encounter(0.05)}
        XCTAssertFalse(g.pursuing)
        XCTAssertNil(g.outcome)
        let p=JungGu.game(police:true,seed:10)
        p.liveRoads=true
        let total=p.budget
        p.credit(1)
        let added=p.budget-total
        p.debit(1,true)
        XCTAssertEqual(p.receipts,total+added)
        XCTAssertEqual(p.expenses,p.cost(1,side:true))
        p.thief=Unit(at:8)
        p.cops[0]=Unit(at:p.thief.at)
        for _ in 0..<100 where p.outcome==nil {p.encounter(0.05)}
        XCTAssertTrue(p.captured)
        XCTAssertNil(p.alley)
    }
    @MainActor func testHUD() throws {
        for size in [CGSize(width:844,height:390),CGSize(width:1024,height:768)] {
            for police in [true,false] {
                let board=Board(frame:CGRect(origin:.zero,size:size))
                board.activate(.story(police));board.activate(.playChapter)
                func render(_ name:String) {
                    let shot=UIGraphicsImageRenderer(size:size).image{_ in board.draw(board.bounds)}
                    let a=XCTAttachment(image:shot)
                    a.name=name+String(Int(size.width))+(police ? "Cop":"Thief")
                    a.lifetime = .keepAlways;add(a)
                }
                render("HUD")
                func check(_ h:Hit) throws {
                    let area=try XCTUnwrap(board.hits.last(where:{$0.1==h})?.0)
                    XCTAssertTrue(board.bounds.contains(area))
                    XCTAssertEqual(board.hit(CGPoint(x:area.midX,y:area.midY)),h)
                }
                for h:Hit in [.rate,.actions,.chapterHelp,.askVoice,.chatMode,.leave] {try check(h)}
                if police {try check(.actor(0))}
                try check(.rideMenu)
                let top=board.point(1)
                if size.width==844 {
                    XCTAssertGreaterThan(board.cityFrame.height,290)
                    XCTAssertGreaterThan(top.y,board.cityFrame.minY+34)
                }
                board.activate(.rideMenu);render("Rides")
                for mode in try XCTUnwrap(board.game).rideChoices {try check(.chooseRide(mode))}
                board.activate(.chooseRide(police ? .policeBike:.subway))
                board.activate(.actions);render("Wheel")
                try check(.action(0));try check(.action(police ? 2:1))
                board.activate(.facility(4));render("Visit")
                try check(.facilityGo)
                board.activate(.dismissFacility)
                let g=try XCTUnwrap(board.game)
                g.order(police ? 1:3)
                g.nextPlan=999;g.nextDecision=999
                g.tick(0.1)
                render("Travel")
                // Stage a pursuit on the same road, outside the station.
                g.thief=Unit(preferredRide:.motor,at:2,route:[3])
                g.thief=g.move(g.thief,0.1,false)
                g.thief.progress=0.65
                g.cops[0]=Unit(at:2,route:[3])
                g.cops[0]=g.move(g.cops[0],0.1,true)
                g.cops[0].progress=0.47
                for _ in 0..<120 where !g.pursuing {g.encounter(1.0/30)}
                XCTAssertTrue(g.pursuing)
                render("Pursuit")
                try check(.pursuitAction)
            }
        }
    }
    @MainActor func testMapBubbleAndNetwork() throws {
        for police in [true,false] {
            let board=Board(frame:CGRect(x:0,y:0,width:1024,height:768))
            board.activate(.story(police));board.activate(.playChapter)
            let g=try XCTUnwrap(board.game)
            g.nextPlan=999;g.nextDecision=999;g.nextTip=999
            _=UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}
            board.activate(.node(g.focus.at))
            let shot=UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}
            let a=XCTAttachment(image:shot)
            a.name=police ? "CopBubble":"ThiefBubble";a.lifetime = .keepAlways;add(a)
            board.activate(.dismissFacility)
            if police {
                g.thief=Unit(at:1)
                g.cops[0]=Unit(at:1,route:[18],progress:0.99,duration:1)
                g.tick(0.02)
                XCTAssertNotNil(g.networks[1])
                g.tick(2.1)
                XCTAssertTrue(g.reportLabel.contains("주민 제보"))
                XCTAssertTrue(g.readyFacilities.contains(18))
                XCTAssertFalse(g.storyLines.isEmpty)
            } else {
                g.tick(2.1)
                let tip=try XCTUnwrap(g.suggestion)
                XCTAssertFalse(tip.reason.isEmpty)
                board.activate(.qRoute(tip.node))
                XCTAssertEqual(g.focus.goal,tip.node)
            }
        }
    }
}

extension ChapterTests {
    func testChapterPreparationAndPickup() {
        let g=JungGu.game(police:false,seed:2)
        g.nextPlan=999
        XCTAssertFalse(g.readyToLeave)
        XCTAssertEqual(g.arrivalClock,"06:36")
        g.thief=Unit(at:2,route:[3],progress:0.99,duration:1)
        g.tick(0.05)
        XCTAssertFalse(g.readyToLeave)
        g.thief=Unit(at:3,route:[8],progress:0.99,duration:1)
        g.tick(0.05)
        XCTAssertTrue(g.readyToLeave)
        g.visit(Facility.all[1])
        XCTAssertEqual(g.arrivalClock,"06:30")
        g.time=g.arrival
        g.thief=Unit(at:g.station(0))
        for _ in 0..<50 {g.tick(Chase.chapterStep)}
        XCTAssertNotNil(g.outcome)
        XCTAssertFalse(g.captured)
    }

    func testBackupAndOpeningGates() {
        for level in 1...5 {
            let g=JungGu.game(police:false,seed:8)
            g.setStage(level)
            g.time=g.arrival-22
            g.tick(Chase.chapterStep)
            XCTAssertEqual(g.cops.count,level>=4 ? 3:2)
            g.beginPursuit(false,"시장",2)
            XCTAssertTrue(g.alley?.gates.contains(66)==true)
            XCTAssertEqual(g.wallSecondsPerMinute,1)
        }
    }
}

import BOKKIBYOA
import SwiftUI

private final class SyntheticPractice:PracticePort {
    var proposals=[AgentProposal]()
    var current:AgentStatus?
    var starts=0
    var loseCompletion=false
    func publish(_ offers:[AgentProposal]) async throws {proposals=offers}
    func inbox() async throws ->[AgentStatus]{current.map{[$0]} ?? []}
    func set(_ p:AgentProposal,_ phase:String,_ result:UUID?=nil) throws -> AgentStatus {
        struct Row:Encodable {let proposal:AgentProposal;let phase:String;let result:UUID?;let progress:Int}
        let data=try JSONEncoder().encode(Row(proposal:p,phase:phase,result:result,progress:result==nil ? 0:100))
        let saved=try JSONDecoder().decode(AgentStatus.self,from:data)
        current=saved
        return saved
    }
    var beforeStart:(() async throws -> Void)?
    var reads=0
    func recover(_ saved:AgentProposal,receipt:UUID?) async throws -> AgentStatus {
        reads+=1
        guard let current,current.proposal==saved,current.result==receipt,current.phase == .completed
        else{throw BYOAHub.Failure.invalidResponse}
        return current
    }
    func begin(_ job:AgentStatus,confirm:(AgentProposal) async throws -> Bool,
               isCurrent:(AgentProposal) throws -> Bool) async throws ->AgentStatus{
        guard job==current,job.phase == .pending,try await confirm(job.proposal) else{throw BYOAHub.Failure.blocked}
        try await beforeStart?()
        guard try isCurrent(job.proposal) else {throw BYOAHub.Failure.declined}
        starts+=1
        return try set(job.proposal,"running")
    }
    func report(_ job:AgentStatus,_ update:BYOAHub.Update) async throws ->AgentStatus {
        switch update {
        case .previewReady:return try set(job.proposal,"pending")
        case .reject:return try set(job.proposal,"rejected")
        case .complete(let id):
            if loseCompletion {loseCompletion=false;throw URLError(.timedOut)}
            return try set(job.proposal,"completed",id)
        default:throw BYOAHub.Failure.blocked
        }
    }
}

extension ChapterTests {
    func testTrainManagerRoute() throws {
        let url=try XCTUnwrap(BYOAManagement.openURL(product:"train"))
        XCTAssertEqual(BYOAManagement.product(from:url),"train")
        XCTAssertNil(url.query);XCTAssertNil(url.fragment);XCTAssertNil(url.user)
        XCTAssertTrue(TrainManagerRoute.opensSettings(try XCTUnwrap(URL(string:"bokki-byoa-train://connect"))))
        XCTAssertFalse(TrainManagerRoute.opensSettings(try XCTUnwrap(URL(string:"bokki-byoa-train://connect?approve=1"))))
        XCTAssertFalse(TrainManagerRoute.opensSettings(try XCTUnwrap(URL(string:"bokki-byoa-train://execute"))))
    }
    @MainActor func testSyntheticGuidePreviewAndApply() throws {
        let board=Board(frame:CGRect(x:0,y:0,width:1024,height:768))
        board.activate(.story(false));board.activate(.playChapter)
        let game=try XCTUnwrap(board.game)
        let before=game.focus.goal
        let renderer=UIGraphicsImageRenderer(size:board.bounds.size)
        let beforeImage=renderer.image{_ in board.draw(board.bounds)}.pngData()
        let first=try XCTUnwrap(board.previewAgentGuide())
        let publicPreview=try XCTUnwrap(TrainGuideContract.preview(first,in:game))
        XCTAssertEqual(try JSONDecoder().decode(TrainGuideContract.Preview.self,
                       from:JSONEncoder().encode(publicPreview)),publicPreview)
        XCTAssertEqual(first.state.playerNode,game.focus.at)
        XCTAssertNil(first.state.reportedPlace)
        XCTAssertFalse(board.applyAgentGuide(first,approved:false))
        XCTAssertNil(board.agentGuide)
        let second=try XCTUnwrap(board.previewAgentGuide())
        XCTAssertTrue(board.applyAgentGuide(second,approved:true))
        XCTAssertEqual(board.agentGuide?.target,second.target)
        XCTAssertEqual(game.focus.goal,before)
        let afterImage=renderer.image{_ in board.draw(board.bounds)}.pngData()
        XCTAssertNotEqual(beforeImage,afterImage)
        XCTAssertFalse(board.applyAgentGuide(second,approved:true))
        game.finish(false)
        XCTAssertFalse(TrainGuideContract.current(second,in:game))
    }
    @MainActor func testHubDisabled() async throws {
        XCTAssertNil(PracticeIdentity.authenticated)
        let board=Board(frame:CGRect(x:0,y:0,width:1024,height:768))
        let shot=UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}
        let button=try XCTUnwrap(board.hits.first{$0.1 == .practiceHub})
        XCTAssertEqual(board.hit(CGPoint(x:button.0.midX,y:button.0.midY)),.practiceHub)
        let scene=try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap{$0 as? UIWindowScene}.first)
        let window=UIWindow(windowScene:scene)
        let host=UIHostingController(rootView:PracticePanel(identity:nil))
        window.rootViewController=host
        window.isHidden=false
        defer {window.isHidden=true}
        try await Task.sleep(nanoseconds:400_000_000)
        host.view.layoutIfNeeded()
        let screen=UIGraphicsImageRenderer(bounds:host.view.bounds).image{_ in
            XCTAssertTrue(host.view.drawHierarchy(in:host.view.bounds,afterScreenUpdates:true))
        }
        for (name,image) in [("BYOAHome",shot),("BYOADisabled",screen)] {
            let a=XCTAttachment(image:image);a.name=name;a.lifetime = .keepAlways;add(a)
        }
    }
    @MainActor func testHubApprovalRecovery() async throws {
        let api=SyntheticPractice(),scope=UUID().uuidString
        let tool=PracticeTool(port:api,scope:scope)
        try await tool.select(true)
        let proposal=try XCTUnwrap(api.proposals.first)
        _=try api.set(proposal,"accepted")
        try await tool.select(true)
        XCTAssertEqual(api.proposals.first,proposal)
        XCTAssertNotNil(tool.preview)
        do {try await tool.decide(true);XCTFail()}catch BYOAHub.Failure.blocked {}
        try await tool.previewShown()
        XCTAssertNil(tool.result);XCTAssertEqual(api.starts,0)
        api.loseCompletion=true
        do {try await tool.decide(true);XCTFail()}catch URLError.timedOut {}
        let reopened=PracticeTool(port:api,scope:scope)
        try await reopened.refresh()
        XCTAssertEqual(reopened.job?.phase,.completed)
        XCTAssertNotNil(reopened.job?.result)
        XCTAssertEqual(reopened.result,Casebook.files[0].leads[0])
        try await reopened.refresh()
        XCTAssertEqual(api.starts,1)
    }
    @MainActor func testHubRevokedBeforeStart() async throws {
        let api=SyntheticPractice()
        let tool=PracticeTool(port:api,scope:UUID().uuidString)
        try await tool.select(true)
        let offer=try XCTUnwrap(tool.proposal)
        _=try api.set(offer,"accepted")
        try await tool.refresh();try await tool.previewShown()
        api.beforeStart={ [weak tool] in try await tool?.select(false) }
        do {try await tool.decide(true);XCTFail()}catch BYOAHub.Failure.declined {}
        XCTAssertEqual(api.starts,0);XCTAssertNil(tool.result)
    }
    @MainActor func testHubReceiptMismatch() async throws {
        let api=SyntheticPractice()
        let tool=PracticeTool(port:api,scope:UUID().uuidString)
        try await tool.select(true)
        let offer=try XCTUnwrap(tool.proposal)
        _=try api.set(offer,"accepted")
        try await tool.refresh();try await tool.previewShown();try await tool.decide(true)
        XCTAssertEqual(api.reads,1)
        api.current=nil
        _=try api.set(offer,"completed",UUID())
        do {try await tool.refresh();XCTFail()}catch BYOAHub.Failure.invalidResponse {}
        XCTAssertNil(tool.result);XCTAssertEqual(api.starts,1)
    }
    @MainActor func testHubStaleAndRejected() async throws {
        let api=SyntheticPractice()
        let tool=PracticeTool(port:api,scope:UUID().uuidString)
        try await tool.select(true)
        let p=try XCTUnwrap(tool.proposal)
        _=try api.set(AgentProposal(conversation:p.conversation,command:p.command,target:p.target,options:p.options,revision:p.revision+1,tool:p.tool),"accepted")
        try await tool.refresh()
        XCTAssertNil(tool.job)
        _=try api.set(p,"accepted")
        try await tool.refresh();try await tool.previewShown();try await tool.decide(false)
        XCTAssertEqual(api.current?.phase,.rejected)
        try await tool.select(false)
        XCTAssertTrue(api.proposals.isEmpty);XCTAssertNil(tool.result);XCTAssertEqual(api.starts,0)
    }
}

extension ChapterTests {
    func testSweepRescueAndDisclosure(){
        let g=JungGu.game(police:false,seed:3)
        g.liveRoads=true;g.nextPlan=999
        g.thief=Unit(at:3,route:[8],progress:0.98,duration:1)
        g.tick(Chase.chapterStep)
        XCTAssertTrue(g.rescued && g.coverTicket)
        g.order(3);g.tick(Chase.chapterStep)
        XCTAssertEqual(g.stamps.last,"미상")
        XCTAssertFalse(g.coverTicket)
        g.thief=Unit(at:2,route:[3],progress:0.1,duration:100)
        g.advanceWallTime(32)
        XCTAssertTrue(g.canBrake)
        g.toggleBrake()
        let held=g.thief.progress
        g.advanceWallTime(2)
        XCTAssertEqual(g.thief.progress,held)
        XCTAssertTrue(g.braking)
        g.advanceWallTime(3)
        XCTAssertFalse(g.braking)
        XCTAssertGreaterThan(g.thief.progress,held)
        XCTAssertNotEqual(g.reportLabel,"일제 수색")
    }
    func testDowntownNetwork(){
        let g=JungGu.game(police:false,seed:3)
        g.liveRoads=true
        XCTAssertEqual(JungGu.stations.count,8)
        XCTAssertEqual(JungGu.sites.count,Chase.neighborhoods.count)
        for a in JungGu.stations {
            for b in JungGu.stations where b != a {
                let path=g.plan(a,b,cop:false,ride:.subway)
                XCTAssertEqual(path.last,b)
                for (u,v) in zip([a]+path,path) {
                    XCTAssertNotNil(g.departure(u,v))
                    XCTAssertTrue(JungGu.metro.contains(Corridor(u,v)))
                }
            }
        }
        for n in 20..<g.sites.count {
            XCTAssertEqual(g.plan(0,n,cop:true).last,n)
            XCTAssertEqual(g.plan(2,n,cop:false).last,n)
        }
    }
    func testScheduledMetro(){
        let g=JungGu.game(police:false,seed:3)
        g.liveRoads=true;g.nextPlan=999
        g.thief=Unit(at:6);g.chooseRide(.subway);g.order(24)
        XCTAssertNotNil(g.platform)
        XCTAssertEqual(g.trains(at:0).count,8)
        let start=g.balance
        for _ in 0..<60 {g.tick(Chase.chapterStep)}
        XCTAssertEqual(g.thief.progress,0)
        XCTAssertEqual(g.balance,start)
        XCTAssertLessThan(g.platform?.seconds ?? 100,3)
        for _ in 0..<20 {g.tick(Chase.chapterStep)}
        let train=g.trains(at:g.roadClock).first{$0.from==6 && $0.to==24}
        XCTAssertEqual(g.thief.progress,train?.progress ?? -1,accuracy:0.002)
        XCTAssertEqual(g.balance,start-300)
        for _ in 0..<29 {g.tick(Chase.chapterStep)}
        XCTAssertEqual(g.thief.at,24)
        XCTAssertEqual(g.posts.count,0)
        XCTAssertEqual(g.balance,start-300)
    }
    func testPostsOnEveryRoad(){
        for road in JungGu.paths+roads.filter({$0.kind != 2}) {
            let chapter=JungGu.paths.contains{$0.corridor==road.corridor} && road.kind==0
            let g=chapter ? JungGu.game(police:true,seed:3):Chase(police:true,level:1,count:2,start:3)
            g.liveRoads=chapter
            XCTAssertTrue(g.placePost(road.corridor))
        }
        let g=JungGu.game(police:true,seed:3)
        g.liveRoads=true
        for e in JungGu.paths.prefix(3) {XCTAssertTrue(g.placePost(e.corridor))}
        XCTAssertFalse(g.placePost(JungGu.paths[3].corridor))
        let road=JungGu.paths[0]
        let before=Unit(at:road.a,route:[road.b],progress:0.45)
        g.thief=before;g.thief.progress=0.55
        g.thief.legKind=2;g.checkCrossing(before)
        XCTAssertEqual(g.postHits,0)
        g.thief.legKind=0;g.checkCrossing(before)
        XCTAssertEqual(g.postHits,1)
        XCTAssertTrue(g.pursuing)
        XCTAssertGreaterThan(g.checkUntil,g.roadClock)
    }
    @MainActor func testLiveRoutePreview() throws {
        for police in [false,true] {
            let board=Board(frame:CGRect(x:0,y:0,width:844,height:390))
            board.activate(.story(police));board.activate(.playChapter)
            let g=try XCTUnwrap(board.game)
            g.nextPlan=999
            func draw()->UIImage {UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}}
            _=draw()
            let initial=g.focus.goal,funds=g.funds,t=g.time
            let from=board.point(initial),to=board.point(4)
            XCTAssertTrue(board.startRoute(from,police ? .actor(0):.actions))
            board.aimRoute(to)
            XCTAssertEqual(board.draftNode,4)
            g.advanceWallTime(0.3)
            XCTAssertGreaterThan(g.time,t)
            let capture=XCTAttachment(image:draw())
            capture.name=police ? "OfficerDrag":"RunnerDrag"
            capture.lifetime = .keepAlways;add(capture)
            XCTAssertEqual(g.funds,funds);XCTAssertEqual(g.focus.goal,initial)
            XCTAssertTrue(board.finishRoute(.zero))
            XCTAssertEqual(g.focus.goal,initial);XCTAssertNil(board.draftNode)
            XCTAssertTrue(board.startRoute(from,police ? .actor(0):.actions))
            board.aimRoute(to)
            XCTAssertTrue(board.finishRoute(to))
            XCTAssertEqual(g.focus.goal,4)
            XCTAssertNil(board.draftNode)
        }
    }
    @MainActor func testMetroEntrances() throws {
        for size in [CGSize(width:844,height:390),CGSize(width:1024,height:768)] {
            let board=Board(frame:CGRect(origin:.zero,size:size))
            board.activate(.story(false));board.activate(.playChapter)
            let g=try XCTUnwrap(board.game)
            g.nextPlan=999
            g.advanceWallTime(7.3)
            let fmt=UIGraphicsImageRendererFormat()
            fmt.scale=2
            let screen=UIGraphicsImageRenderer(size:size,format:fmt).image{_ in board.draw(board.bounds)}
            let shot=XCTAttachment(image:screen)
            if size.width==844 {
                let art=try XCTUnwrap(UIImage(named:"FacilityWide"))
                XCTAssertEqual(art.size,CGSize(width:9216,height:2880))
                XCTAssertEqual(board.cityFrame.width*1.2/board.cityFrame.height,3.2,accuracy:0.001)
            }
            shot.name="MetroRide"+String(Int(size.width))
            shot.lifetime = .keepAlways;add(shot)
            for n in JungGu.stations {
                let targets=board.hits.filter{$0.1 == .node(n)}
                let tower=try XCTUnwrap(targets.dropLast().last?.0)
                XCTAssertGreaterThan(tower.height,44)
                XCTAssertEqual(board.hit(CGPoint(x:tower.midX,y:tower.minY+10)),.node(n),"Pillar "+String(n))
                let area=try XCTUnwrap(targets.last?.0)
                XCTAssertGreaterThanOrEqual(area.width,44)
                XCTAssertEqual(area.midX,board.point(n).x,accuracy:0.01)
                XCTAssertEqual(area.midY,board.point(n).y,accuracy:0.01)
                XCTAssertEqual(board.hit(CGPoint(x:area.midX,y:area.midY)),.node(n),"Station "+String(n))
            }
            board.activate(.districtGuide)
            let atlas=UIGraphicsImageRenderer(size:size,format:fmt).image{_ in board.draw(board.bounds)}
            let capture=XCTAttachment(image:atlas)
            capture.name="DistrictAtlas"+String(Int(size.width))
            capture.lifetime = .keepAlways;add(capture)
            var pinFrames=[CGRect]()
            for i in 0..<27 {
                let rect=try XCTUnwrap(board.hits.first{$0.1 == .guidePin(i)}?.0)
                XCTAssertTrue(board.bounds.contains(rect))
                XCTAssertFalse(pinFrames.contains(where:{$0.intersects(rect)}),"Overlapping pin "+String(i))
                pinFrames.append(rect)
                XCTAssertEqual(board.hit(CGPoint(x:rect.midX,y:rect.midY)),.guidePin(i))
            }
            board.activate(.guidePin(12))
            _=UIGraphicsImageRenderer(size:size).image{_ in board.draw(board.bounds)}
            XCTAssertTrue(board.hits.contains{$0.1 == .node(28)})
            board.activate(.districtGuide)
            board.activate(.chooseRide(.subway))
            let rail=UIGraphicsImageRenderer(size:size,format:fmt).image{_ in board.draw(board.bounds)}
            let transit=XCTAttachment(image:rail)
            transit.name="TransitLabels"+String(Int(size.width))
            transit.lifetime = .keepAlways;add(transit)
            let labels=Array(board.districtLabelFrames.values)
            XCTAssertEqual(labels.count,JungGu.sites.count)
            XCTAssertTrue(labels.allSatisfy{board.bounds.contains($0)})
            let active=try XCTUnwrap(board.districtLabelFrames[g.focus.goal])
            XCTAssertEqual(active.height,labels.map{$0.height}.max())
            for (i,rect) in labels.enumerated() {
                XCTAssertFalse(labels.dropFirst(i+1).contains(where:{$0.intersects(rect)}))
            }
            board.activate(.node(17))
            XCTAssertEqual(g.thief.goal,17)
            _=UIGraphicsImageRenderer(size:size).image{_ in board.draw(board.bounds)}
            XCTAssertEqual(board.districtLabelFrames[17]?.height,active.height)
            XCTAssertEqual(board.districtLabelFrames.count,JungGu.sites.count)
        }
    }
    @MainActor func testRailHUD() throws {
        for police in [false,true] {
            let board=Board(frame:CGRect(x:0,y:0,width:1024,height:768))
            board.activate(.story(police));board.activate(.playChapter)
            let g=try XCTUnwrap(board.game)
            g.nextPlan=999
            if police {board.activate(.postMode)}
            else {g.thief=Unit(at:6);g.chooseRide(.subway);g.order(24);g.tick(0.1)}
            let image=UIGraphicsImageRenderer(size:board.bounds.size).image{_ in board.draw(board.bounds)}
            let a=XCTAttachment(image:image);a.name=police ? "PostP2":"RailP2";a.lifetime = .keepAlways;add(a)
            if police {
                for n in [3,8] {
                    XCTAssertEqual(board.hit(board.point(n)),.node(n))
                    board.activate(.node(n))
                }
                XCTAssertNotNil(g.posts[Corridor(3,8)])
            } else {
                XCTAssertTrue(board.hits.contains{$0.1 == .chooseRide(.taxi)})
                board.activate(.chooseRide(.taxi))
                XCTAssertNil(g.platform)
                g.tick(0.1)
                XCTAssertEqual(g.expenses,1000)
            }
        }
    }
    func testFullLegPriceAndMetro() {
        let g=JungGu.game(police:false,seed:4)
        let initial=g.balance
        g.nextPlan=999;g.nextDecision=999
        g.thief=Unit(at:6);g.chooseRide(.subway);g.order(24)
        g.tick(0.05)
        XCTAssertEqual(g.thief.legFare,Ride.subway.fare)
        XCTAssertEqual(g.thief.legKind,2)
        g.reverse()
        XCTAssertFalse(g.thief.returning)
        for _ in 0..<500 where g.thief.at != 24 {g.tick(0.03)}
        XCTAssertEqual(g.thief.at,24)
        XCTAssertEqual(g.balance,initial-Ride.subway.fare)
        XCTAssertEqual(g.traces.last?.mode,"지하철")
        XCTAssertEqual(Score(g).netKRW,g.balance*1000)
    }
    func testDistrictFares(){
        for mode in Ride.thiefChoices {
            let g=JungGu.game(police:false,seed:4)
            let before=g.balance
            if mode == .subway {g.thief=Unit(at:6)}
            g.chooseRide(mode);g.order(mode == .subway ? 24:3)
            XCTAssertEqual(g.balance,before)
            g.thief=g.move(g.thief,0.02,false)
            XCTAssertEqual(g.thief.legRide,mode)
            XCTAssertEqual(g.balance,before-mode.fare)
            XCTAssertEqual(g.thief.canReverse,mode != .subway)
            g.chooseRide(.car)
            g.thief=g.move(g.thief,0.02,false)
            XCTAssertEqual(g.thief.legRide,mode)
            XCTAssertEqual(g.balance,before-mode.fare)
            g.thief=g.move(g.thief,100,false)
            XCTAssertEqual(g.balance,before-mode.fare)
            g.order(6);g.thief=g.move(g.thief,0.02,false)
            XCTAssertEqual(g.thief.legRide,.car)
            XCTAssertEqual(g.balance,before-mode.fare-Ride.car.fare)
        }
    }
    func testDistrictPoliceVehicles(){
        let g=JungGu.game(police:true,seed:3)
        let before=g.budget
        g.chooseRide(.policeBike);g.order(12)
        XCTAssertEqual(g.cops[1].choice(true),.patrol)
        XCTAssertEqual(g.cops[0].choice(true),.policeBike)
        for _ in 0..<10 {
            g.order(12);g.cops[0]=g.move(g.cops[0],100,true)
            g.chooseRide(.patrol);g.order(0);g.cops[0]=g.move(g.cops[0],100,true)
            g.chooseRide(.policeBike)
        }
        XCTAssertEqual(g.budget,before)
        let edge=g.link(0,12)
        XCTAssertLessThan(g.seconds(edge,true,ride:.policeBike),g.seconds(edge,true,ride:.patrol))
        g.chooseRide(.bicycle);XCTAssertEqual(g.focus.choice(true),.policeBike)
    }
    func testTransfersAndTickets(){
        let g=JungGu.game(police:false,seed:2)
        let before=g.balance
        g.chooseRide(.subway)
        g.order(13);g.thief=g.move(g.thief,0.1,false)
        XCTAssertEqual(g.thief.legRide,.bus)
        XCTAssertEqual(g.balance,before-Ride.bus.fare)
        g.reverse();g.thief=g.move(g.thief,10,false)
        XCTAssertEqual(g.balance,before-Ride.bus.fare)
        g.rivals.freeLegs=1;g.chooseRide(.car);g.order(3)
        g.thief=g.move(g.thief,100,false)
        XCTAssertEqual(g.rivals.freeLegs,0)
        XCTAssertEqual(g.balance,before-Ride.bus.fare)
        g.cash=1;g.pennies=0;g.order(6)
        g.thief=g.move(g.thief,0.1,false)
        XCTAssertEqual(g.balance,1000)
        XCTAssertTrue(g.thief.route.isEmpty)
        XCTAssertFalse(g.rideWarning.isEmpty)
        g.time=1100;g.chooseRide(.subway)
        XCTAssertEqual(g.focus.choice(false),.car)
    }
}

extension ChapterTests {
    @MainActor func testTrainLocalGate() async throws {
        var memory=[String:Data]()
        let vault=TrainVault(read:{memory[$0]},write:{memory[$0]=$1})
        var now=Date()
        let gate=try TrainLock(vault,clock:{now})
        let value=String((0..<6).map{_ in Character(String(Int.random(in:0...9)))})
        let other=String(value.dropLast())+(value.last=="0" ? "1":"0")
        XCTAssertFalse(TrainLock.digits(String(value.dropLast())))
        XCTAssertFalse(TrainLock.digits(value+"x"))
        do {try await gate.verify(value,repeatValue:other);XCTFail()} catch TrainLock.Problem.mismatch {}
        XCTAssertFalse(gate.configured)
        try await gate.verify(value,repeatValue:value)
        XCTAssertTrue(gate.open)
        try await gate.face(enroll:true){Data([1])}
        gate.lock()
        do {try await gate.face(enroll:false){Data([2])};XCTFail()}catch TrainLock.Problem.denied {}
        XCTAssertFalse(gate.open)
        try await gate.face(enroll:false){Data([1])}
        try gate.disableFace();gate.lock()
        for _ in 0..<5 {
            do {try await gate.verify(other);XCTFail()}catch TrainLock.Problem.denied {}
        }
        let again=try TrainLock(vault,clock:{now})
        do {try await again.verify(value);XCTFail()}catch TrainLock.Problem.delay {}
        now.addTimeInterval(31)
        try await again.verify(value)
        XCTAssertTrue(again.open)
        let host=try XCTUnwrap(AgentConnection(host:"train.invalid"))
        var made=0
        let a=try await again.binding(host){made+=1;return UUID().uuidString}
        let b=try await again.binding(host){made+=1;return UUID().uuidString}
        XCTAssertTrue(a.owner==b.owner && made==1)
        again.lock()
        do {_=try await again.binding(host){made+=1;return UUID().uuidString};XCTFail()}catch TrainLock.Problem.denied {}
        XCTAssertEqual(made,1)
    }
}
