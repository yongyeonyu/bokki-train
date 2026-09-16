import XCTest
@testable import TaptionTrain

final class RailRealtimeSnapshotTests: XCTestCase {
    func testDecoderNormalizesDirectionClampsProgressAndMarksFreshObservation() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let data = Data(
            """
            {
              "source": " KRIC ",
              "generatedAt": 1800000000,
              "isComplete": true,
              "trains": [
                {
                  "trainID": " 1001 ",
                  "lineID": " 2호선 ",
                  "variantID": "inner",
                  "direction": "내선",
                  "previousStationID": "201",
                  "nextStationID": "202",
                  "segmentProgress": 1.4,
                  "observedAt": 1799999990,
                  "status": "real_time"
                }
              ]
            }
            """.utf8
        )

        let snapshot = try RailTrainSnapshotDecoder.decode(
            data,
            receivedAt: now,
            freshnessPolicy: .init(freshFor: 30, staleAfter: 120)
        )
        let train = try XCTUnwrap(snapshot.trains.first)

        XCTAssertEqual(snapshot.source, "KRIC")
        XCTAssertEqual(train.train.stableValue, "KRIC::1001")
        XCTAssertEqual(train.lineID, "2호선")
        XCTAssertEqual(train.direction, .clockwise)
        XCTAssertEqual(train.position.segmentProgress, 1)
        XCTAssertEqual(train.freshness, .fresh)
        XCTAssertEqual(train.status, .realTime)
    }

    func testDecoderCarriesOperationalEndpointsAndNextUpdate() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let data = Data(
            """
            {"source":"TOPIS","generatedAt":1800000000,"trains":[{
              "trainID":"T-1","lineID":"2호선","stationID":"201",
              "previousStationID":"201","nextStationID":"202",
              "segmentProgress":0.25,"nextUpdateAt":1800000030,
              "observedAt":1800000000,"status":"live"
            }]}
            """.utf8
        )
        let train = try XCTUnwrap(RailTrainSnapshotDecoder.decode(data, receivedAt: now).trains.first)
        XCTAssertEqual(train.train.stableValue, "TOPIS::T-1")
        XCTAssertEqual(train.position.previousStationID, "201")
        XCTAssertEqual(train.position.nextStationID, "202")
        XCTAssertEqual(train.position.segmentProgress, 0.25)
        XCTAssertEqual(train.nextUpdateAt, now.addingTimeInterval(30))
    }

    func testCompleteSnapshotRemovesOnlyItsOwnSourceAndPartialSnapshotDoesNotRemove() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let policy = RailTrainFreshnessPolicy(freshFor: 30, staleAfter: 120)
        let kricA = observation(source: "KRIC", value: "A", observedAt: now)
        let kricB = observation(source: "KRIC", value: "B", observedAt: now)
        let other = observation(source: "OTHER", value: "C", observedAt: now)
        let previous = [kricA.train: kricA, kricB.train: kricB, other.train: other]

        let partial = RailTrainFeedSnapshot(
            source: "KRIC",
            generatedAt: now,
            isComplete: false,
            trains: [kricA]
        )
        let partialDiff = RailTrainDeltaReconciler.reconcile(
            previous: previous,
            snapshot: partial,
            now: now,
            freshnessPolicy: policy
        )
        XCTAssertTrue(partialDiff.removed.isEmpty)
        XCTAssertEqual(partialDiff.current.count, 3)

        let complete = RailTrainFeedSnapshot(
            source: "KRIC",
            generatedAt: now,
            isComplete: true,
            trains: [kricA]
        )
        let completeDiff = RailTrainDeltaReconciler.reconcile(
            previous: previous,
            snapshot: complete,
            now: now,
            freshnessPolicy: policy
        )
        XCTAssertEqual(completeDiff.removed, [kricB.train])
        XCTAssertNotNil(completeDiff.current[other.train])
    }

    func testReconcilerDowngradesExpiredRealtimeObservationToStale() {
        let observedAt = Date(timeIntervalSince1970: 1_800_000_000)
        let now = observedAt.addingTimeInterval(121)
        let train = observation(source: "KRIC", value: "A", observedAt: observedAt)
        let snapshot = RailTrainFeedSnapshot(
            source: "KRIC",
            generatedAt: now,
            isComplete: false,
            trains: []
        )

        let diff = RailTrainDeltaReconciler.reconcile(
            previous: [train.train: train],
            snapshot: snapshot,
            now: now,
            freshnessPolicy: .init(freshFor: 30, staleAfter: 120)
        )

        XCTAssertEqual(diff.current[train.train]?.freshness, .stale)
        XCTAssertEqual(diff.current[train.train]?.status, .stale)
        XCTAssertEqual(diff.updated.first?.after.train, train.train)
    }

    func testDecoderKeepsExactCoordinateForRendererProjection() throws {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let data = Data(
            """
            {
              "source": "TOPIS",
              "generatedAt": 1800000000,
              "trains": [{
                "trainID": "T-7",
                "lineID": "2호선",
                "direction": "down",
                "latitude": 37.5101,
                "longitude": 127.0102,
                "observedAt": 1800000000,
                "status": "live"
              }]
            }
            """.utf8
        )

        let snapshot = try RailTrainSnapshotDecoder.decode(data, receivedAt: now)
        let coordinate = try XCTUnwrap(snapshot.trains.first?.position.coordinate)
        XCTAssertEqual(coordinate.latitude, 37.5101, accuracy: 0.00001)
        XCTAssertEqual(coordinate.longitude, 127.0102, accuracy: 0.00001)
    }

    func testPollingPolicyKeepsForegroundCadenceAboveTenSeconds() {
        let policy = RailRealtimePollingPolicy(
            foregroundInterval: 2,
            backgroundInterval: 3,
            staleAfter: 4,
            unavailableAfter: 5
        )

        XCTAssertEqual(policy.foregroundInterval, 10)
        XCTAssertEqual(policy.backgroundInterval, 10)
        XCTAssertEqual(policy.staleAfter, 10)
        XCTAssertEqual(policy.unavailableAfter, 10)
    }

    func testFeatureModelPublishesOneSnapshotRevisionForRealtimeApply() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let observation = RailTrainObservation(
            train: .init(source: "TOPIS", value: "T-7"),
            lineID: "2호선",
            direction: .clockwise,
            position: .init(latitude: 37.5101, longitude: 127.0102),
            observedAt: now,
            receivedAt: now,
            freshness: .fresh,
            status: .realTime
        )
        let model = RailFeatureModel()
        model.applyRealtimeSnapshot(
            RailTrainFeedSnapshot(
                source: "TOPIS",
                generatedAt: now,
                isComplete: true,
                trains: [observation]
            ),
            receivedAt: now
        )

        XCTAssertEqual(model.realtimeTrainCount, 1)
        XCTAssertEqual(model.realtimeRevision, 1)
        XCTAssertEqual(model.realtimeFeedState, .live)
        XCTAssertEqual(model.realtimeSnapshot?.trains.first?.train, observation.train)
    }

    func testHybridSnapshotKeepsTOPISRowsAndAddsOnlyUncoveredScheduleLines() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let realtime = observation(source: "TOPIS", value: "live-2", observedAt: now)
        let sameLineEstimate = observation(source: "SCHEDULE", value: "estimate-2", observedAt: now)
        let fallbackEstimate = RailTrainObservation(
            train: .init(source: "SCHEDULE", value: "estimate-1"),
            lineID: "1호선",
            direction: .up,
            position: .init(stationID: "1호선|서울"),
            observedAt: now,
            receivedAt: now,
            freshness: .fresh,
            status: .realTime
        )

        let hybrid = RailHybridSnapshotComposer.compose(
            realtime: RailTrainFeedSnapshot(
                source: "TOPIS",
                generatedAt: now,
                isComplete: false,
                trains: [realtime],
                coveredLineIDs: ["2호선"]
            ),
            schedule: RailTrainFeedSnapshot(
                source: "SCHEDULE",
                generatedAt: now,
                isComplete: true,
                trains: [sameLineEstimate, fallbackEstimate]
            ),
            allLineIDs: ["1호선", "2호선"]
        )

        XCTAssertEqual(hybrid.trains.first(where: { $0.train == realtime.train }), realtime)
        XCTAssertNil(hybrid.trains.first(where: { $0.train == sameLineEstimate.train }))
        XCTAssertEqual(
            hybrid.trains.first(where: { $0.train == fallbackEstimate.train })?.status,
            .scheduleEstimate
        )
    }

    func testHybridFallbackReplacesStaleTOPISRowWhenScheduleCoversFailedLine() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let staleLiveOne = observation(source: "TOPIS", value: "old-1", observedAt: now)
        let currentLiveTwo = observation(source: "TOPIS", value: "live-2", observedAt: now)
        let estimateOne = RailTrainObservation(
            train: .init(source: "SCHEDULE", value: "estimate-1"),
            lineID: "1호선",
            direction: .up,
            position: .init(stationID: "1호선|서울"),
            observedAt: now,
            receivedAt: now,
            freshness: .fresh,
            status: .scheduleEstimate
        )

        let hybrid = RailHybridSnapshotComposer.compose(
            realtime: .init(
                source: "TOPIS",
                generatedAt: now,
                isComplete: false,
                trains: [currentLiveTwo],
                coveredLineIDs: ["2호선"]
            ),
            schedule: .init(
                source: "SCHEDULE",
                generatedAt: now,
                isComplete: true,
                trains: [estimateOne],
                coveredLineIDs: ["1호선"]
            ),
            allLineIDs: ["1호선", "2호선"]
        )

        XCTAssertTrue(hybrid.replacementSources?.contains("TOPIS") == true)
        let diff = RailTrainDeltaReconciler.reconcile(
            previous: [staleLiveOne.train: staleLiveOne],
            snapshot: hybrid,
            now: now
        )
        XCTAssertEqual(diff.removed, [staleLiveOne.train])
        XCTAssertNotNil(diff.current[estimateOne.train])
    }

    func testHybridCompleteReplacementRemovesEstimateWhenTOPISLaterCoversItsLine() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let liveTwo = observation(source: "TOPIS", value: "live-2", observedAt: now)
        let estimatedOne = RailTrainObservation(
            train: .init(source: "SCHEDULE", value: "estimate-1"),
            lineID: "1호선",
            direction: .up,
            position: .init(stationID: "1호선|서울"),
            observedAt: now,
            receivedAt: now,
            freshness: .fresh,
            status: .scheduleEstimate
        )
        let model = RailFeatureModel()
        model.applyRealtimeSnapshot(
            RailHybridSnapshotComposer.compose(
                realtime: .init(
                    source: "TOPIS",
                    generatedAt: now,
                    isComplete: true,
                    trains: [liveTwo],
                    coveredLineIDs: ["2호선"]
                ),
                schedule: .init(source: "SCHEDULE", generatedAt: now, isComplete: true, trains: [estimatedOne]),
                allLineIDs: ["1호선", "2호선"]
            ),
            receivedAt: now
        )
        XCTAssertNotNil(model.realtimeSnapshot?.trains.first(where: { $0.train == estimatedOne.train }))

        let later = now.addingTimeInterval(10)
        model.applyRealtimeSnapshot(
            RailHybridSnapshotComposer.compose(
                realtime: .init(
                    source: "TOPIS",
                    generatedAt: later,
                    isComplete: true,
                    trains: [liveTwo],
                    coveredLineIDs: ["1호선", "2호선"]
                ),
                schedule: .init(source: "SCHEDULE", generatedAt: later, isComplete: true, trains: []),
                allLineIDs: ["1호선", "2호선"]
            ),
            receivedAt: later
        )

        XCTAssertNotNil(model.realtimeSnapshot?.trains.first(where: { $0.train == liveTwo.train }))
        XCTAssertNil(model.realtimeSnapshot?.trains.first(where: { $0.train == estimatedOne.train }))
    }

    func testSeoulPayloadMapsStationRowsToOnRouteObservation() throws {
        let receivedAt = Date(timeIntervalSince1970: 1_786_716_000)
        let data = Data(
            """
            {
              "errorMessage": {"status": 200, "code": "INFO-000", "message": "정상 처리되었습니다."},
              "realtimePositionList": [{
                  "subwayNm": "2호선",
                  "statnNm": "강남역",
                  "trainNo": "2042",
                  "updnLine": "내선",
                  "trainSttus": "2",
                  "lastRecptnDt": "2026-08-14 23:00:00"
              }]
            }
            """.utf8
        )

        let rows = try SeoulSubwayRealtimePayloadDecoder.decode(
            data,
            lineID: "2호선",
            apiLineName: "2호선",
            receivedAt: receivedAt
        ) { lineID, name in
            lineID == "2호선" && SeoulSubwayRealtimeCatalog.normalized(name) == "강남"
                ? "2호선|강남"
                : nil
        }

        let train = try XCTUnwrap(rows.first)
        XCTAssertEqual(train.train.stableValue, "TOPIS::2호선::2042")
        XCTAssertEqual(train.position.stationID, "2호선|강남")
        XCTAssertEqual(train.direction, .up)
        XCTAssertEqual(train.status, .realTime)
    }

    func testTOPISOperationalStatusesResolveAdjacentStationsWithoutUsingTerminalName() throws {
        let receivedAt = Date(timeIntervalSince1970: 1_786_716_000)
        func decoded(status: String) throws -> RailTrainObservation {
            let data = Data(
                """
                {
                  "realtimePositionList": [{
                    "subwayNm": "2호선",
                    "statnNm": "현재역",
                    "statnTnm": "종착역이지다음역이아님",
                    "trainNo": "2042-\(status)",
                    "updnLine": "내선",
                    "trainSttus": "\(status)",
                    "lastRecptnDt": "2026-08-14 23:00:00"
                  }]
                }
                """.utf8
            )
            return try XCTUnwrap(
                SeoulSubwayRealtimePayloadDecoder.decode(
                    data,
                    lineID: "2호선",
                    apiLineName: "2호선",
                    receivedAt: receivedAt,
                    stationID: { _, _ in "current" },
                    adjacentStations: { _, _ in (previous: "previous", next: "next") }
                ).first
            )
        }

        let entering = try decoded(status: "0")
        XCTAssertEqual(entering.position.previousStationID, "previous")
        XCTAssertEqual(entering.position.nextStationID, "current")
        XCTAssertEqual(entering.position.segmentProgress, 0.82)

        let arriving = try decoded(status: "1")
        XCTAssertEqual(arriving.position.previousStationID, "previous")
        XCTAssertEqual(arriving.position.nextStationID, "current")
        XCTAssertEqual(arriving.position.segmentProgress, 1)

        let departing = try decoded(status: "2")
        XCTAssertEqual(departing.position.previousStationID, "current")
        XCTAssertEqual(departing.position.nextStationID, "next")
        XCTAssertEqual(departing.position.segmentProgress, 0.04)

        let previousDeparture = try decoded(status: "3")
        XCTAssertEqual(previousDeparture.position.previousStationID, "current")
        XCTAssertEqual(previousDeparture.position.nextStationID, "next")
        XCTAssertEqual(previousDeparture.position.segmentProgress, 0.20)
    }

    func testTOPISStationObservationSnapsOnlyToItsResolvedLineVector() throws {
        let receivedAt = Date(timeIntervalSince1970: 1_786_716_000)
        let data = Data(
            """
            {
              "realtimePositionList": [{
                "statnNm": "강남역",
                "trainNo": "2042",
                "updnLine": "내선",
                "lastRecptnDt": "2026-08-14 23:00:00"
              }]
            }
            """.utf8
        )
        let rows = try SeoulSubwayRealtimePayloadDecoder.decode(
            data,
            lineID: "2호선",
            apiLineName: "2호선",
            receivedAt: receivedAt
        ) { lineID, name in
            lineID == "2호선" && SeoulSubwayRealtimeCatalog.normalized(name) == "강남"
                ? "2호선|강남"
                : nil
        }
        let observation = try XCTUnwrap(rows.first)
        let model = RailFeatureModel()
        let coordinate = try XCTUnwrap(model.routeSnappedCoordinate(for: observation))
        let confirmation = try XCTUnwrap(
            RailRoutePathSnapper.snap(coordinate, onto: model.routeShapeSegments(for: observation.lineID))
        )

        XCTAssertLessThan(confirmation.distanceMeters, 0.01)
        XCTAssertNil(model.routeSnappedCoordinate(for: RailTrainObservation(
            train: observation.train,
            lineID: "존재하지않는노선",
            direction: observation.direction,
            position: observation.position,
            observedAt: observation.observedAt,
            receivedAt: observation.receivedAt,
            freshness: observation.freshness,
            status: observation.status
        )))
    }

    func testOperationEndpointsTakePrecedenceOverStaleStationCoordinate() throws {
        let model = RailFeatureModel()
        let stations = Array(model.routeStations(for: "2호선").prefix(2))
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let observation = RailTrainObservation(
            train: .init(source: "TOPIS", value: "motion"),
            lineID: "2호선",
            direction: .up,
            position: .init(
                stationID: stations[0].id,
                previousStationID: stations[0].id,
                nextStationID: stations[1].id,
                segmentProgress: 0.5,
                latitude: stations[0].lat,
                longitude: stations[0].lon
            ),
            observedAt: now,
            receivedAt: now,
            freshness: .fresh,
            status: .realTime
        )
        let coordinate = try XCTUnwrap(model.coordinate(for: observation))
        XCTAssertEqual(coordinate.latitude, (stations[0].lat + stations[1].lat) / 2, accuracy: 0.000001)
        XCTAssertEqual(coordinate.longitude, (stations[0].lon + stations[1].lon) / 2, accuracy: 0.000001)
    }

    func testScheduleEstimateKeepsSafeSuppliedVectorCoordinate() throws {
        let model = RailFeatureModel()
        let stations = Array(model.routeStations(for: "2호선").prefix(3))
        let vectorCoordinate = try XCTUnwrap(
            model.routeShapeSegments(for: "2호선").first?.dropFirst().first
        )
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let observation = RailTrainObservation(
            train: .init(source: "SCHEDULE", value: "vector-position"),
            lineID: "2호선",
            direction: .up,
            position: .init(
                previousStationID: stations[0].id,
                nextStationID: stations[1].id,
                segmentProgress: 0.5,
                latitude: vectorCoordinate.latitude,
                longitude: vectorCoordinate.longitude
            ),
            observedAt: now,
            receivedAt: now,
            scheduleWindow: .init(startAt: now.addingTimeInterval(-4), endAt: now.addingTimeInterval(4)),
            freshness: .fresh,
            status: .scheduleEstimate
        )

        let coordinate = try XCTUnwrap(model.coordinate(for: observation))
        XCTAssertEqual(coordinate.latitude, vectorCoordinate.latitude, accuracy: 0.000001)
        XCTAssertEqual(coordinate.longitude, vectorCoordinate.longitude, accuracy: 0.000001)
    }

    @MainActor
    func testScheduleEstimateRefreshPreservesWindowAndUnityIdentityPayload() throws {
        let model = RailFeatureModel()
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        let coordinate = try XCTUnwrap(model.routeShapeSegments(for: "2호선").first?.first)
        let window = RailTrainScheduleWindow(
            startAt: now.addingTimeInterval(-4),
            endAt: now.addingTimeInterval(4)
        )
        let source = RailTrainObservation(
            train: .init(source: "SCHEDULE", value: "bridge-window"),
            lineID: "2호선",
            direction: .clockwise,
            position: .init(latitude: coordinate.latitude, longitude: coordinate.longitude),
            observedAt: now,
            receivedAt: now,
            scheduleWindow: window,
            freshness: .fresh,
            status: .scheduleEstimate
        )
        let refreshed = source.refreshed(at: now.addingTimeInterval(8), policy: .init(freshFor: 30, staleAfter: 120))
        XCTAssertEqual(refreshed.scheduleWindow, window)

        model.applyRealtimeSnapshot(.init(source: "SCHEDULE", generatedAt: now, isComplete: true, trains: [refreshed]), receivedAt: now.addingTimeInterval(8))
        let json = try XCTUnwrap(UnityRailWorldRuntime.realtimeJSON(from: model))
        let root = try XCTUnwrap(JSONSerialization.jsonObject(with: Data(json.utf8)) as? [String: Any])
        let payload = try XCTUnwrap((root["trains"] as? [[String: Any]])?.first)
        XCTAssertEqual(payload["stableID"] as? String, "SCHEDULE::bridge-window")
        XCTAssertEqual(payload["status"] as? String, RailTrainStatus.scheduleEstimate.rawValue)
        XCTAssertEqual(payload["direction"] as? String, RailTrainDirection.clockwise.rawValue)
        XCTAssertEqual(payload["scheduleWindow"] as? [String: Double], [
            "startAt": window.startAt.timeIntervalSince1970,
            "endAt": window.endAt.timeIntervalSince1970
        ])

        let progressJSON = try XCTUnwrap(UnityRailWorldRuntime.trainProgressJSON(from: model))
        let progressRoot = try XCTUnwrap(
            JSONSerialization.jsonObject(with: Data(progressJSON.utf8)) as? [String: Any]
        )
        XCTAssertTrue((progressRoot["trains"] as? [[String: Any]] ?? []).isEmpty)
    }

    func testSeoulPayloadTreatsNoDataAsSuccessfulEmptyResponse() throws {
        let data = Data(
            """
            {"status":500,"code":"INFO-200","message":"해당하는 데이터가 없습니다.","total":0}
            """.utf8
        )

        let rows = try SeoulSubwayRealtimePayloadDecoder.decode(
            data,
            lineID: "1호선",
            apiLineName: "1호선",
            receivedAt: Date(),
            stationID: { _, _ in nil }
        )
        XCTAssertTrue(rows.isEmpty)
    }

    func testSeoulOfficialKeyPolicyStaysUnderOneThousandCallsPerDay() {
        let supportedLineCount = SeoulSubwayRealtimeCatalog.supportedLineIDs.count
        let requestsPerDay = Double(supportedLineCount) * 86_400 / RailRealtimePollingPolicy.seoulOfficialKey.foregroundInterval
        XCTAssertLessThanOrEqual(requestsPerDay, 900)
        XCTAssertEqual(supportedLineCount, 16)
    }

    private func observation(source: String, value: String, observedAt: Date) -> RailTrainObservation {
        RailTrainObservation(
            train: .init(source: source, value: value),
            lineID: "2호선",
            variantID: "inner",
            direction: .clockwise,
            position: .init(previousStationID: "201", nextStationID: "202", segmentProgress: 0.5),
            observedAt: observedAt,
            receivedAt: observedAt,
            freshness: .fresh,
            status: .realTime
        )
    }
}
