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
