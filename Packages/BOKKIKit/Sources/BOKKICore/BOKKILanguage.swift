import Foundation
import BOKKICityData

/// 《BOKKI Train》 supports strictly TWO languages: Korean (`ko`) and English (`en`).
/// Any non-Korean OS locale automatically resolves to English (`.en`).
public enum BOKKILanguage: String, Codable, Sendable, CaseIterable, Hashable {
    case ko = "ko"
    case en = "en"

    /// Resolves a BCP-47 locale identifier (e.g. `"ko-KR"`, `"en-US"`, `"ja-JP"`) to `.ko` or `.en`.
    public static func resolve(preferredIdentifiers: [String]) -> BOKKILanguage {
        for raw in preferredIdentifiers {
            let lower = raw.lowercased()
            if lower == "ko" || lower.hasPrefix("ko-") || lower.hasPrefix("ko_") {
                return .ko
            }
            if lower == "en" || lower.hasPrefix("en-") || lower.hasPrefix("en_") {
                return .en
            }
        }
        return .en
    }

    /// Convenience resolver using the current system preferred languages.
    public static var systemDefault: BOKKILanguage {
        resolve(preferredIdentifiers: Locale.preferredLanguages)
    }

    public var toggled: BOKKILanguage {
        self == .ko ? .en : .ko
    }

    public var displayBadge: String {
        self == .ko ? "한국어" : "English"
    }
}

public extension StationNode {
    func displayName(in language: BOKKILanguage) -> String {
        language == .ko ? nameKo : nameEn
    }
}

public extension CityPack {
    func displayName(in language: BOKKILanguage) -> String {
        language == .ko ? nameKo : nameEn
    }

    func corridorName(in language: BOKKILanguage) -> String {
        language == .ko ? corridorNameKo : corridorNameEn
    }
}

public extension TransportType {
    func label(in language: BOKKILanguage) -> String {
        switch (self, language) {
        case (.taxi, .ko): return "택시"
        case (.taxi, .en): return "Taxi"
        case (.bus, .ko): return "버스"
        case (.bus, .en): return "Bus"
        case (.subway, .ko): return "지하철"
        case (.subway, .en): return "Subway"
        case (.corridor, .ko): return "수변 회랑"
        case (.corridor, .en): return "Corridor"
        }
    }
}

public extension TicketType {
    func label(in language: BOKKILanguage) -> String {
        switch (self, language) {
        case (.taxi, .ko): return "택시"
        case (.taxi, .en): return "Taxi"
        case (.bus, .ko): return "버스"
        case (.bus, .en): return "Bus"
        case (.subway, .ko): return "지하철"
        case (.subway, .en): return "Subway"
        case (.black, .ko): return "암행 패스"
        case (.black, .en): return "Shadow Pass"
        }
    }
}
