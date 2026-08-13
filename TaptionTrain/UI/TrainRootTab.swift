import SwiftUI

enum TrainRootTab: String, CaseIterable, Identifiable {
    case home
    case route
    case watch
    case tour

    var id: Self { self }

    var title: String {
        switch self {
        case .home: "홈"
        case .route: "경로"
        case .watch: "관전"
        case .tour: "투어"
        }
    }

    var systemImage: String {
        switch self {
        case .home: "map.fill"
        case .route: "point.topleft.down.curvedto.point.bottomright.up"
        case .watch: "tram.fill"
        case .tour: "signpost.right.and.left.fill"
        }
    }
}
