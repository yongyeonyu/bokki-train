import Foundation

/// Hand-verified 2.5D diorama plate geography catalog covering all 24 `map_*_base` plates (75/75 chapters).
/// - Locks key landmark nodes onto exact painted buildings/islands/stations within HUD-safe margins.
/// - Excludes terrestrial nodes from painted rivers, lakes, and open sea polygons.
/// - Routes river/bay crossings strictly over painted bridge corridors (`isBridgeOrOverwater = true`).
/// - Synthesizes natural curved 2.5D urban street-corridor splines + ambient highway traffic paths.
public enum MapGeographyCatalog {
    public struct WaterPoly: Sendable {
        public let points: [NormPoint]
        public init(_ pts: [(Double, Double)]) {
            self.points = pts.map { NormPoint(x: $0.0, y: $0.1) }
        }
        public func contains(_ p: NormPoint) -> Bool {
            guard points.count >= 3 else { return false }
            var inside = false
            var j = points.count - 1
            for i in 0..<points.count {
                let xi = points[i].x, yi = points[i].y
                let xj = points[j].x, yj = points[j].y
                if ((yi > p.y) != (yj > p.y)) &&
                    (p.x < (xj - xi) * (p.y - yi) / ((yj - yi) == 0 ? 0.00001 : (yj - yi)) + xi) {
                    inside.toggle()
                }
                j = i
            }
            return inside
        }
    }

    public struct BridgeSpan: Sendable {
        public let bankA: NormPoint
        public let mid: NormPoint
        public let bankB: NormPoint
        public init(_ ax: Double, _ ay: Double, _ mx: Double, _ my: Double, _ bx: Double, _ by: Double) {
            self.bankA = NormPoint(x: ax, y: ay)
            self.mid = NormPoint(x: mx, y: my)
            self.bankB = NormPoint(x: bx, y: by)
        }
    }

    public struct PlateProfile: Sendable {
        public let waterZones: [WaterPoly]
        public let bridges: [BridgeSpan]
        public let ambientSplines: [[NormPoint]]
    }

    private static let safeMinX = 0.09
    private static let safeMaxX = 0.91
    private static let safeMinY = 0.12
    private static let safeMaxY = 0.82

    // MARK: - 24 Hand-Verified 2.5D Plate Geography Profiles

    public static func profile(for mapBaseAsset: String) -> PlateProfile {
        switch mapBaseAsset {
        case "map_ch01_junggu_base":
            // Visually verified Daegu Jung-gu dawn plate: Daegu Station rail upper-left, Sincheon stream right edge (x≈0.85..0.98)
            return PlateProfile(
                waterZones: [WaterPoly([(0.82, 0.0), (1.0, 0.0), (1.0, 0.62), (0.94, 0.62), (0.85, 0.30)])],
                bridges: [
                    BridgeSpan(0.82, 0.25, 0.88, 0.24, 0.94, 0.23),
                    BridgeSpan(0.87, 0.41, 0.92, 0.39, 0.96, 0.36)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.76, y: 0.05), NormPoint(x: 0.79, y: 0.28), NormPoint(x: 0.84, y: 0.56), NormPoint(x: 0.92, y: 0.88)],
                    [NormPoint(x: 0.08, y: 0.82), NormPoint(x: 0.48, y: 0.73), NormPoint(x: 0.84, y: 0.48)],
                    [NormPoint(x: 0.20, y: 0.46), NormPoint(x: 0.46, y: 0.72), NormPoint(x: 0.76, y: 0.94)]
                ]
            )

        case "map_ch02_donggu_base":
            // Visually verified Dong-gu rainy night: Geumho River spans y≈0.62..0.85 with 3 bridges
            return PlateProfile(
                waterZones: [WaterPoly([(0.0, 0.62), (0.28, 0.63), (0.58, 0.71), (1.0, 0.82), (1.0, 0.94), (0.54, 0.82), (0.25, 0.74), (0.0, 0.73)])],
                bridges: [
                    BridgeSpan(0.08, 0.74, 0.14, 0.67, 0.18, 0.61), // West concrete bridge
                    BridgeSpan(0.28, 0.75, 0.38, 0.67, 0.46, 0.60), // Ayang steel rail truss bridge
                    BridgeSpan(0.52, 0.83, 0.60, 0.73, 0.66, 0.65)  // East highway bridge
                ],
                ambientSplines: [
                    [NormPoint(x: 0.02, y: 0.88), NormPoint(x: 0.14, y: 0.67), NormPoint(x: 0.25, y: 0.48), NormPoint(x: 0.56, y: 0.42)],
                    [NormPoint(x: 0.44, y: 0.98), NormPoint(x: 0.60, y: 0.73), NormPoint(x: 0.72, y: 0.58), NormPoint(x: 0.95, y: 0.40)],
                    [NormPoint(x: 0.06, y: 0.42), NormPoint(x: 0.38, y: 0.49), NormPoint(x: 0.76, y: 0.60)]
                ]
            )

        case "map_ch03_suseong_base":
            // Visually verified Suseongmot lake center (0.20..0.79, 0.33..0.76) — perimeter ring routes cross-lake edges around the fountain!
            return PlateProfile(
                waterZones: [WaterPoly([(0.21, 0.44), (0.30, 0.35), (0.52, 0.33), (0.72, 0.36), (0.79, 0.47), (0.73, 0.63), (0.54, 0.68), (0.34, 0.73), (0.21, 0.60)])],
                bridges: [],
                ambientSplines: [
                    [NormPoint(x: 0.28, y: 0.03), NormPoint(x: 0.56, y: 0.21), NormPoint(x: 0.84, y: 0.40), NormPoint(x: 0.98, y: 0.50)],
                    [NormPoint(x: 0.05, y: 0.62), NormPoint(x: 0.34, y: 0.83), NormPoint(x: 0.68, y: 0.80), NormPoint(x: 0.95, y: 0.62)],
                    [NormPoint(x: 0.08, y: 0.42), NormPoint(x: 0.38, y: 0.26), NormPoint(x: 0.64, y: 0.26)]
                ]
            )

        case "map_ch04_bukgu_base":
            // Visually verified Buk-gu: Sincheon stream running N-S on right (x≈0.58..0.82)
            return PlateProfile(
                waterZones: [WaterPoly([(0.56, 0.0), (0.64, 0.0), (0.76, 0.44), (0.83, 1.0), (0.73, 1.0), (0.68, 0.46), (0.52, 0.08)])],
                bridges: [
                    BridgeSpan(0.49, 0.14, 0.54, 0.13, 0.60, 0.12),
                    BridgeSpan(0.62, 0.32, 0.68, 0.29, 0.74, 0.26),
                    BridgeSpan(0.69, 0.49, 0.74, 0.47, 0.80, 0.45),
                    BridgeSpan(0.71, 0.87, 0.80, 0.84, 0.88, 0.81)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.04, y: 0.14), NormPoint(x: 0.36, y: 0.29), NormPoint(x: 0.70, y: 0.46), NormPoint(x: 0.98, y: 0.56)],
                    [NormPoint(x: 0.12, y: 0.96), NormPoint(x: 0.38, y: 0.80), NormPoint(x: 0.65, y: 0.60), NormPoint(x: 0.96, y: 0.36)],
                    [NormPoint(x: 0.02, y: 0.56), NormPoint(x: 0.34, y: 0.81), NormPoint(x: 0.78, y: 0.96)]
                ]
            )

        case "map_ch05_dalseo_base":
            // Duryu Park & 83 Tower land plate (no large water exclusion!)
            return PlateProfile(
                waterZones: [],
                bridges: [],
                ambientSplines: [
                    [NormPoint(x: 0.02, y: 0.46), NormPoint(x: 0.22, y: 0.72), NormPoint(x: 0.44, y: 0.96)],
                    [NormPoint(x: 0.02, y: 0.82), NormPoint(x: 0.28, y: 0.66), NormPoint(x: 0.56, y: 0.48), NormPoint(x: 0.96, y: 0.18)],
                    [NormPoint(x: 0.46, y: 0.96), NormPoint(x: 0.74, y: 0.74), NormPoint(x: 0.98, y: 0.54)]
                ]
            )

        case "map_ch06_finale_base":
            // Daegu Grand Finale: Geumho/Sincheon river curving across middle-right (x≈0.50..1.0, y≈0.20..0.52) + Suseongmot lake lower-right
            return PlateProfile(
                waterZones: [
                    WaterPoly([(0.48, 0.22), (0.64, 0.25), (0.86, 0.39), (1.0, 0.43), (1.0, 0.52), (0.78, 0.46), (0.58, 0.32), (0.45, 0.26)]),
                    WaterPoly([(0.69, 0.69), (0.82, 0.65), (0.88, 0.74), (0.83, 0.84), (0.70, 0.81)])
                ],
                bridges: [
                    BridgeSpan(0.52, 0.25, 0.56, 0.24, 0.61, 0.23),
                    BridgeSpan(0.64, 0.36, 0.68, 0.35, 0.72, 0.34),
                    BridgeSpan(0.75, 0.48, 0.80, 0.43, 0.85, 0.39)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.04, y: 0.82), NormPoint(x: 0.42, y: 0.71), NormPoint(x: 0.68, y: 0.52), NormPoint(x: 0.94, y: 0.36)],
                    [NormPoint(x: 0.34, y: 0.05), NormPoint(x: 0.50, y: 0.42), NormPoint(x: 0.66, y: 0.72), NormPoint(x: 0.72, y: 0.96)],
                    [NormPoint(x: 0.22, y: 0.86), NormPoint(x: 0.48, y: 0.66), NormPoint(x: 0.82, y: 0.28)]
                ]
            )

        case "map_seoul_base":
            // Han River winding E-W across lower third (y≈0.56..0.76) with painted Mapo, Banpo, Hannam & Jamsil bridges
            return PlateProfile(
                waterZones: [WaterPoly([(0.0, 0.64), (0.28, 0.65), (0.48, 0.66), (0.64, 0.60), (0.73, 0.43), (0.86, 0.36), (1.0, 0.35), (1.0, 0.46), (0.82, 0.47), (0.70, 0.57), (0.62, 0.70), (0.44, 0.75), (0.24, 0.75), (0.0, 0.73)])],
                bridges: [
                    BridgeSpan(0.28, 0.61, 0.30, 0.69, 0.31, 0.76), // Mapo Bridge
                    BridgeSpan(0.39, 0.61, 0.38, 0.69, 0.37, 0.77), // Wonhyo / Hangang Railway
                    BridgeSpan(0.45, 0.61, 0.47, 0.69, 0.48, 0.76), // Banpo Bridge
                    BridgeSpan(0.60, 0.55, 0.62, 0.63, 0.64, 0.71), // Hannam Bridge
                    BridgeSpan(0.75, 0.37, 0.78, 0.42, 0.81, 0.48)  // Jamsil / Cheongdam Bridge
                ],
                ambientSplines: [
                    [NormPoint(x: 0.04, y: 0.58), NormPoint(x: 0.34, y: 0.59), NormPoint(x: 0.62, y: 0.52), NormPoint(x: 0.90, y: 0.32)],
                    [NormPoint(x: 0.06, y: 0.79), NormPoint(x: 0.40, y: 0.78), NormPoint(x: 0.68, y: 0.72), NormPoint(x: 0.94, y: 0.54)],
                    [NormPoint(x: 0.16, y: 0.18), NormPoint(x: 0.36, y: 0.36), NormPoint(x: 0.47, y: 0.68), NormPoint(x: 0.56, y: 0.92)]
                ]
            )

        case "map_busan_base":
            // Sea dominates bottom-right (x > 0.45, y > 0.44); Yeongdo island sits lower-left (0.16..0.38, 0.62..0.83)
            return PlateProfile(
                waterZones: [
                    WaterPoly([(0.44, 0.48), (0.60, 0.46), (0.76, 0.44), (1.0, 0.34), (1.0, 1.0), (0.34, 1.0), (0.38, 0.74), (0.42, 0.58)]),
                    WaterPoly([(0.0, 0.78), (0.18, 0.78), (0.28, 0.90), (0.22, 1.0), (0.0, 1.0)])
                ],
                bridges: [
                    BridgeSpan(0.24, 0.58, 0.28, 0.56, 0.32, 0.54), // Yeongdo/Busan Bridge
                    BridgeSpan(0.32, 0.57, 0.37, 0.53, 0.41, 0.49)  // Harbor Bridge
                ],
                ambientSplines: [
                    [NormPoint(x: 0.08, y: 0.34), NormPoint(x: 0.36, y: 0.30), NormPoint(x: 0.66, y: 0.24), NormPoint(x: 0.92, y: 0.20)],
                    [NormPoint(x: 0.12, y: 0.52), NormPoint(x: 0.30, y: 0.52), NormPoint(x: 0.48, y: 0.40), NormPoint(x: 0.74, y: 0.28)]
                ]
            )

        case "map_incheon_base":
            // Yellow Sea bay cuts between Yeongjongdo Airport (left) and Songdo/Open Port (right); Incheon Bridge spans middle!
            return PlateProfile(
                waterZones: [
                    WaterPoly([(0.24, 0.0), (0.70, 0.0), (0.68, 0.30), (0.58, 0.48), (0.48, 0.64), (0.54, 0.88), (0.58, 1.0), (0.0, 1.0), (0.0, 0.58), (0.28, 0.55), (0.34, 0.35), (0.20, 0.16)])
                ],
                bridges: [
                    BridgeSpan(0.28, 0.43, 0.45, 0.51, 0.60, 0.58) // Iconic Incheon Bridge deck cables
                ],
                ambientSplines: [
                    [NormPoint(x: 0.24, y: 0.40), NormPoint(x: 0.45, y: 0.51), NormPoint(x: 0.66, y: 0.61), NormPoint(x: 0.88, y: 0.72)],
                    [NormPoint(x: 0.68, y: 0.78), NormPoint(x: 0.82, y: 0.56), NormPoint(x: 0.92, y: 0.36)]
                ]
            )

        case "map_ulsan_base":
            // Taehwagang River winds W-E across middle (y≈0.34..0.58) with 4 bridges + East Sea right (x>0.82)
            return PlateProfile(
                waterZones: [
                    WaterPoly([(0.0, 0.28), (0.32, 0.36), (0.54, 0.46), (0.80, 0.54), (0.82, 0.61), (0.52, 0.53), (0.28, 0.44), (0.0, 0.36)]),
                    WaterPoly([(0.82, 0.0), (1.0, 0.0), (1.0, 1.0), (0.84, 1.0), (0.88, 0.72), (0.84, 0.45)])
                ],
                bridges: [
                    BridgeSpan(0.24, 0.34, 0.25, 0.39, 0.26, 0.44),
                    BridgeSpan(0.39, 0.41, 0.40, 0.46, 0.41, 0.51),
                    BridgeSpan(0.51, 0.44, 0.53, 0.49, 0.54, 0.54),
                    BridgeSpan(0.62, 0.42, 0.64, 0.50, 0.66, 0.58)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.14, y: 0.26), NormPoint(x: 0.42, y: 0.32), NormPoint(x: 0.66, y: 0.38)],
                    [NormPoint(x: 0.18, y: 0.60), NormPoint(x: 0.46, y: 0.58), NormPoint(x: 0.74, y: 0.62)]
                ]
            )

        case "map_daejeon_base":
            // Gapcheon stream runs N-S straight down center (x≈0.42..0.55) with 4 bridges!
            return PlateProfile(
                waterZones: [WaterPoly([(0.43, 0.0), (0.53, 0.0), (0.54, 0.48), (0.56, 1.0), (0.44, 1.0), (0.45, 0.52)])],
                bridges: [
                    BridgeSpan(0.39, 0.18, 0.48, 0.17, 0.57, 0.16),
                    BridgeSpan(0.39, 0.30, 0.49, 0.29, 0.58, 0.29),
                    BridgeSpan(0.38, 0.50, 0.49, 0.50, 0.59, 0.50),
                    BridgeSpan(0.36, 0.76, 0.48, 0.79, 0.60, 0.82)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.06, y: 0.48), NormPoint(x: 0.48, y: 0.50), NormPoint(x: 0.94, y: 0.52)],
                    [NormPoint(x: 0.78, y: 0.04), NormPoint(x: 0.85, y: 0.48), NormPoint(x: 0.92, y: 0.96)],
                    [NormPoint(x: 0.28, y: 0.22), NormPoint(x: 0.30, y: 0.64), NormPoint(x: 0.32, y: 0.94)]
                ]
            )

        case "map_sejong_base":
            // Geum River runs E-W across lower third (y≈0.64..0.78) with circular Ieung Bridge centered at (0.62, 0.69)
            return PlateProfile(
                waterZones: [
                    WaterPoly([(0.0, 0.65), (0.28, 0.63), (0.50, 0.60), (0.72, 0.64), (1.0, 0.66), (1.0, 0.79), (0.68, 0.78), (0.40, 0.75), (0.14, 0.82), (0.0, 0.84)]),
                    WaterPoly([(0.36, 0.42), (0.47, 0.39), (0.51, 0.52), (0.39, 0.56), (0.34, 0.49)]) // Sejong Lake Park
                ],
                bridges: [
                    BridgeSpan(0.33, 0.60, 0.37, 0.67, 0.40, 0.74), // Left Geum River bridge
                    BridgeSpan(0.56, 0.61, 0.62, 0.69, 0.68, 0.78)  // Circular Ieung Bridge
                ],
                ambientSplines: [
                    [NormPoint(x: 0.20, y: 0.34), NormPoint(x: 0.48, y: 0.22), NormPoint(x: 0.78, y: 0.34), NormPoint(x: 0.74, y: 0.56), NormPoint(x: 0.24, y: 0.56)],
                    [NormPoint(x: 0.08, y: 0.88), NormPoint(x: 0.48, y: 0.85), NormPoint(x: 0.90, y: 0.82)]
                ]
            )

        case "map_jeonnam_base":
            // Yeosu night harbor + red Dolsan cable-stayed bridge crossing bottom-center strait!
            return PlateProfile(
                waterZones: [WaterPoly([(0.20, 0.58), (0.46, 0.49), (0.70, 0.26), (1.0, 0.0), (1.0, 0.66), (0.82, 0.64), (0.62, 0.78), (0.44, 0.96), (0.0, 1.0), (0.0, 0.74)])],
                bridges: [
                    BridgeSpan(0.45, 0.41, 0.61, 0.50, 0.76, 0.59) // Red Dolsan cable-stayed bridge
                ],
                ambientSplines: [
                    [NormPoint(x: 0.22, y: 0.26), NormPoint(x: 0.45, y: 0.41), NormPoint(x: 0.61, y: 0.50), NormPoint(x: 0.78, y: 0.60), NormPoint(x: 0.94, y: 0.62)]
                ]
            )

        case "map_gyeongbuk_base":
            // Gyeongju hanok valley + curving Namcheon stream with 3 bridges
            return PlateProfile(
                waterZones: [WaterPoly([(0.20, 0.0), (0.28, 0.0), (0.46, 0.26), (0.72, 0.40), (0.68, 0.64), (0.48, 1.0), (0.42, 1.0), (0.62, 0.60), (0.66, 0.42), (0.38, 0.28)])],
                bridges: [
                    BridgeSpan(0.42, 0.30, 0.47, 0.30, 0.52, 0.31),
                    BridgeSpan(0.64, 0.52, 0.69, 0.54, 0.74, 0.57),
                    BridgeSpan(0.48, 0.80, 0.54, 0.80, 0.60, 0.80)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.14, y: 0.46), NormPoint(x: 0.40, y: 0.64), NormPoint(x: 0.76, y: 0.66)],
                    [NormPoint(x: 0.22, y: 0.24), NormPoint(x: 0.54, y: 0.26), NormPoint(x: 0.84, y: 0.34)]
                ]
            )

        case "map_gyeongnam_base":
            // South sea coast (bottom half y > 0.56) + Geoga bridge crossing right bay
            return PlateProfile(
                waterZones: [WaterPoly([(0.0, 0.62), (0.32, 0.64), (0.58, 0.56), (0.86, 0.62), (1.0, 0.58), (1.0, 1.0), (0.0, 1.0)])],
                bridges: [
                    BridgeSpan(0.56, 0.48, 0.63, 0.51, 0.70, 0.55)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.16, y: 0.24), NormPoint(x: 0.42, y: 0.36), NormPoint(x: 0.68, y: 0.48)]
                ]
            )

        case "map_jeonbuk_base":
            // West coast estuary on left (x < 0.20)
            return PlateProfile(
                waterZones: [WaterPoly([(0.0, 0.0), (0.14, 0.0), (0.16, 0.48), (0.12, 1.0), (0.0, 1.0)])],
                bridges: [
                    BridgeSpan(0.26, 0.29, 0.32, 0.26, 0.38, 0.22)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.26, y: 0.84), NormPoint(x: 0.52, y: 0.52), NormPoint(x: 0.76, y: 0.26)],
                    [NormPoint(x: 0.32, y: 0.30), NormPoint(x: 0.62, y: 0.46), NormPoint(x: 0.84, y: 0.62)]
                ]
            )

        case "map_chungbuk_base":
            // Chungjuho Lake winding down right half (x > 0.52) with 3 bridges
            return PlateProfile(
                waterZones: [WaterPoly([(0.58, 0.24), (0.84, 0.18), (0.94, 0.38), (0.72, 0.60), (0.58, 0.88), (0.48, 0.82), (0.56, 0.52)])],
                bridges: [
                    BridgeSpan(0.45, 0.44, 0.52, 0.44, 0.59, 0.45),
                    BridgeSpan(0.44, 0.54, 0.52, 0.55, 0.60, 0.56),
                    BridgeSpan(0.42, 0.66, 0.50, 0.67, 0.58, 0.68)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.12, y: 0.88), NormPoint(x: 0.34, y: 0.52), NormPoint(x: 0.46, y: 0.18)]
                ]
            )

        case "map_chungnam_base":
            // Yellow Sea mudflats on left (x < 0.25) + Geumgang River lower right
            return PlateProfile(
                waterZones: [WaterPoly([(0.0, 0.0), (0.20, 0.0), (0.22, 0.42), (0.18, 1.0), (0.0, 1.0)])],
                bridges: [
                    BridgeSpan(0.62, 0.46, 0.68, 0.47, 0.74, 0.48),
                    BridgeSpan(0.60, 0.70, 0.68, 0.70, 0.76, 0.71)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.42, y: 0.12), NormPoint(x: 0.56, y: 0.48), NormPoint(x: 0.84, y: 0.90)]
                ]
            )

        case "map_gangwon_base":
            // East Sea right side (x > 0.78) + mountain ridge down center
            return PlateProfile(
                waterZones: [WaterPoly([(0.82, 0.0), (1.0, 0.0), (1.0, 1.0), (0.78, 1.0), (0.86, 0.54), (0.88, 0.22)])],
                bridges: [
                    BridgeSpan(0.18, 0.42, 0.22, 0.44, 0.26, 0.46)
                ],
                ambientSplines: [
                    [NormPoint(x: 0.24, y: 0.20), NormPoint(x: 0.20, y: 0.56), NormPoint(x: 0.34, y: 0.86)],
                    [NormPoint(x: 0.72, y: 0.18), NormPoint(x: 0.78, y: 0.52), NormPoint(x: 0.72, y: 0.84)]
                ]
            )

        case "map_gyeonggi_base":
            // Suwon Hwaseong Fortress walled city center — solid land!
            return PlateProfile(
                waterZones: [],
                bridges: [],
                ambientSplines: [
                    [NormPoint(x: 0.04, y: 0.80), NormPoint(x: 0.52, y: 0.64), NormPoint(x: 0.96, y: 0.44)],
                    [NormPoint(x: 0.66, y: 0.04), NormPoint(x: 0.62, y: 0.38), NormPoint(x: 0.74, y: 0.78), NormPoint(x: 0.94, y: 0.92)]
                ]
            )

        case "map_jeju_base":
            // Oval Jeju Island surrounded by sea — 4 corner sea triangles keep all land nodes safely ashore!
            return PlateProfile(
                waterZones: [
                    WaterPoly([(0.0, 0.0), (0.34, 0.0), (0.0, 0.38)]),
                    WaterPoly([(0.66, 0.0), (1.0, 0.0), (1.0, 0.22)]),
                    WaterPoly([(0.0, 0.68), (0.26, 1.0), (0.0, 1.0)]),
                    WaterPoly([(0.74, 1.0), (1.0, 0.66), (1.0, 1.0)])
                ],
                bridges: [],
                ambientSplines: [
                    [NormPoint(x: 0.22, y: 0.58), NormPoint(x: 0.42, y: 0.68), NormPoint(x: 0.68, y: 0.58), NormPoint(x: 0.82, y: 0.38)],
                    [NormPoint(x: 0.24, y: 0.40), NormPoint(x: 0.48, y: 0.26), NormPoint(x: 0.74, y: 0.32)]
                ]
            )

        case "map_ulleungdo_base":
            // Ulleungdo left island (x≈0.13..0.39, y≈0.27..0.70) & Dokdo right islets (x≈0.77..0.90, y≈0.47..0.60)
            return PlateProfile(
                waterZones: [],
                bridges: [],
                ambientSplines: [
                    [NormPoint(x: 0.16, y: 0.48), NormPoint(x: 0.24, y: 0.34), NormPoint(x: 0.35, y: 0.48), NormPoint(x: 0.32, y: 0.64)]
                ]
            )

        default:
            // map_daegu_seogu_base, map_gwangju_base, etc. — dense urban land plates
            return PlateProfile(
                waterZones: [],
                bridges: [],
                ambientSplines: [
                    [NormPoint(x: 0.04, y: 0.30), NormPoint(x: 0.50, y: 0.48), NormPoint(x: 0.96, y: 0.62)],
                    [NormPoint(x: 0.14, y: 0.88), NormPoint(x: 0.48, y: 0.54), NormPoint(x: 0.84, y: 0.22)]
                ]
            )
        }
    }

    public static func ambientTrafficSplines(for mapBaseAsset: String) -> [[NormPoint]] {
        profile(for: mapBaseAsset).ambientSplines
    }

    // MARK: - Hand-Verified Landmark & Island Land Anchors (Inside HUD-Safe [0.09..0.91] x [0.12..0.82])

    private static let chapterCoordOverrides: [String: [(Double, Double)]] = [
        // Daegu CH.01 Jung-gu (15 nodes) — locked directly onto newly generated dawn plate!
        "ch01_junggu": [
            (0.49, 0.51), // 0 대구중부경찰서 (stone plaza center)
            (0.40, 0.31), // 1 교동 (hanok market alleys)
            (0.24, 0.18), // 2 대구역 (arched glass rail station)
            (0.57, 0.24), // 3 번개시장 (upper-right market blocks)
            (0.29, 0.46), // 4 동성로 (shopping avenue)
            (0.61, 0.41), // 5 동인동 (center-right blocks)
            (0.75, 0.24), // 6 2X모텔 (north-east block)
            (0.84, 0.32), // 7 주유소 (Sincheon viaduct edge)
            (0.64, 0.56), // 8 카페거리 (mid-right avenues)
            (0.45, 0.64), // 9 KB은행·PC방 (above Banwoldang intersection)
            (0.14, 0.58), // 10 옥분이네 (west traditional lane)
            (0.13, 0.68), // 11 더현대 대구 (department store lower-left)
            (0.49, 0.78), // 12 반월당역 (circular skylight!)
            (0.75, 0.70), // 13 경북대병원 (hospital courtyard lower-right)
            (0.30, 0.80)  // 14 그린빌찜질방 (hanok bottom-left)
        ],
        // Daegu CH.02 Dong-gu (12 nodes) — Dongdaegu KTX glass station, Ayang truss bridge, Geumho bridges & south bank!
        "ch02_donggu": [
            (0.24, 0.34), (0.49, 0.31), (0.58, 0.38), (0.31, 0.49),
            (0.16, 0.44), (0.18, 0.59), (0.43, 0.61), (0.74, 0.56),
            (0.73, 0.27), (0.28, 0.80), (0.61, 0.67), (0.72, 0.72)
        ],
        // Daegu CH.03 Suseong-gu (12 nodes) — Beomeo towers & monorail NE, Suseongmot lake ring (dry shores only!)
        "ch03_suseong": [
            (0.64, 0.16), (0.36, 0.21), (0.58, 0.22), (0.24, 0.34),
            (0.48, 0.28), (0.55, 0.78), (0.78, 0.34), (0.15, 0.52),
            (0.82, 0.56), (0.22, 0.20), (0.87, 0.44), (0.29, 0.76)
        ],
        // Daegu CH.04 Buk-gu (12 nodes) — Chilseong night market, Opera House dome, university field & Sincheon bridges
        "ch04_bukgu": [
            (0.18, 0.34), (0.31, 0.54), (0.24, 0.66), (0.68, 0.47),
            (0.78, 0.24), (0.86, 0.38), (0.72, 0.16), (0.16, 0.50),
            (0.42, 0.74), (0.74, 0.24), (0.46, 0.24), (0.56, 0.36)
        ],
        // Daegu CH.05 Dalseo-gu (12 nodes) — 83 Tower, Ferris wheel E-World, amphitheater & cloverleaf interchange
        "ch05_dalseo": [
            (0.66, 0.26), (0.38, 0.35), (0.57, 0.59), (0.25, 0.28),
            (0.54, 0.22), (0.14, 0.56), (0.74, 0.44), (0.64, 0.78),
            (0.84, 0.68), (0.21, 0.68), (0.42, 0.80), (0.85, 0.46)
        ],
        // Daegu CH.06 Grand Finale (16 nodes) — downtown core, 83 Tower, Dongdaegu KTX & Suseongmot shore
        "ch06_finale": [
            (0.48, 0.48), (0.41, 0.37), (0.44, 0.58), (0.80, 0.29),
            (0.86, 0.20), (0.72, 0.64), (0.62, 0.52), (0.36, 0.24),
            (0.52, 0.17), (0.68, 0.18), (0.18, 0.28), (0.15, 0.44),
            (0.13, 0.68), (0.35, 0.78), (0.22, 0.79), (0.53, 0.38)
        ],
        // Seoul Grand Finale (12 nodes) — every node on its REAL side of the Han River!
        "seoul_finale": [
            (0.31, 0.25), // 0 서울경찰청 (north of Gyeongbokgung)
            (0.36, 0.42), // 1 서울역 (central-north station)
            (0.49, 0.29), // 2 N서울타워 (exact painted Namsan tower!)
            (0.29, 0.20), // 3 광화문 (exact painted palace!)
            (0.17, 0.52), // 4 홍대입구 (west north bank)
            (0.44, 0.54), // 5 용산역 (north bank above Banpo)
            (0.29, 0.69), // 6 마포대교 (exact painted Mapo Bridge!)
            (0.47, 0.67), // 7 반포대교 (exact painted Banpo Bridge!)
            (0.64, 0.79), // 8 강남역 (SOUTH bank of Han River!)
            (0.78, 0.66), // 9 잠실역 (exact painted Lotte Tower!)
            (0.12, 0.36), // 10 김포공항 연결선 (far west north)
            (0.55, 0.34)  // 11 남산 팔각정 끝 (Namsan ridge east)
        ],
        // Busan Yeongdo (12 nodes) — zero nodes in open sea bottom-right!
        "busan_yeongdo": [
            (0.24, 0.64), // 0 영도경찰서 (Yeongdo island west)
            (0.18, 0.40), // 1 남포동 자갈치 (port north shore)
            (0.27, 0.50), // 2 영도대교 북단
            (0.31, 0.62), // 3 영도대교 남단
            (0.41, 0.49), // 4 부산대교
            (0.37, 0.67), // 5 청학부두 (Yeongdo east tip)
            (0.20, 0.70), // 6 깡깡이 예술마을
            (0.18, 0.74), // 7 흰여울 문화마을
            (0.29, 0.73), // 8 남항시장
            (0.35, 0.79), // 9 동삼동 부두
            (0.54, 0.34), // 10 부산항 국제터미널 (safe northern harbor land!)
            (0.25, 0.82)  // 11 태종대 전망대
        ],
        // Incheon Finale (12 nodes) — matched 1:1 to MetroScenarios.swift node order!
        // LEFT island = Yeongjongdo Airport (`9`, `11`); RIGHT mainland = Open Port/Incheon/Songdo (`0..8`, `10`).
        "incheon_finale": [
            (0.75, 0.24), // 0 인천경찰청 (open port north)
            (0.75, 0.36), // 1 인천역 (open port station!)
            (0.61, 0.58), // 2 인천대교 (Songdo bridgehead!)
            (0.84, 0.22), // 3 부평역 (mainland northeast)
            (0.73, 0.71), // 4 송도센트럴파크 (painted Songdo park & towers!)
            (0.85, 0.35), // 5 주안역 (mainland mid-east)
            (0.68, 0.41), // 6 개항장 제3부두 (open port harbor quay!)
            (0.69, 0.29), // 7 월미도 (coast peninsula north of port)
            (0.86, 0.52), // 8 인천시청 (mainland east)
            (0.21, 0.40), // 9 인천공항 고속선 (LEFT Yeongjongdo Airport terminal!)
            (0.89, 0.30), // 10 경인고속도로 진입 (east highway corridor)
            (0.14, 0.31)  // 11 영종도 해안끝 (LEFT Airport runway west end!)
        ],
        // Sejong Hall (12 nodes) — zero nodes in Geum River or Lake Park!
        "sejong_hall": [
            (0.24, 0.24), // 0 세종경찰청
            (0.48, 0.31), // 1 정부세종청사 (exact painted ribbon complex!)
            (0.46, 0.16), // 2 도담동
            (0.64, 0.25), // 3 어진동
            (0.80, 0.24), // 4 국립세종수목원
            (0.56, 0.44), // 5 세종호수공원 동측 (dry land!)
            (0.26, 0.54), // 6 나성동
            (0.17, 0.46), // 7 한솔동
            (0.62, 0.69), // 8 이응다리 금강교 (exact circular bridge!)
            (0.66, 0.81), // 9 세종시청 (south bank!)
            (0.83, 0.52), // 10 반곡동
            (0.45, 0.81)  // 11 금강 수변 끝 (south bank!)
        ],
        // Jeju Finale (12 nodes) — locked onto painted oval Jeju Island + Seongsan Ilchulbong!
        "jj_finale": [
            (0.58, 0.34), // 0 제주동부경찰서
            (0.81, 0.34), // 1 성산포항
            (0.88, 0.26), // 2 성산일출봉 (exact painted tuff cone!)
            (0.82, 0.48), // 3 섭지코지
            (0.76, 0.24), // 4 우도 도항선
            (0.47, 0.22), // 5 제주국제공항 (exact north port!)
            (0.48, 0.44), // 6 한라산 어리목 (exact painted crater!)
            (0.66, 0.32), // 7 비자림
            (0.68, 0.21), // 8 월정리 해변
            (0.32, 0.71), // 9 중문 해안선
            (0.66, 0.64), // 10 표선 해수욕장
            (0.78, 0.56)  // 11 성산 분화구 끝
        ],
        // Ulleungdo Dodong (12 nodes) — all on Ulleungdo island (x=0.13..0.39, y=0.27..0.70)!
        "ulleung_dodong": [
            (0.31, 0.62), (0.34, 0.65), (0.36, 0.52), (0.28, 0.45),
            (0.24, 0.36), (0.17, 0.44), (0.21, 0.59), (0.26, 0.53),
            (0.36, 0.40), (0.16, 0.58), (0.29, 0.30), (0.19, 0.33)
        ],
        // Ulleungdo Nari (12 nodes) — all on Ulleungdo island!
        "ulleung_nari": [
            (0.24, 0.40), (0.27, 0.32), (0.22, 0.46), (0.16, 0.38),
            (0.33, 0.38), (0.36, 0.50), (0.21, 0.56), (0.29, 0.52),
            (0.15, 0.54), (0.32, 0.65), (0.37, 0.60), (0.26, 0.68)
        ],
        // Ulleung–Dokdo Strait (12 nodes) — Ulleung left ports, Sea buoys middle, Dokdo islets right!
        "ulleung_dokdo": [
            (0.31, 0.56), // 0 해상경비초소 (Ulleung Dodong)
            (0.29, 0.66), // 1 사동항 출항부두 (Ulleung south)
            (0.35, 0.45), // 2 저동항 방파제 (Ulleung east)
            (0.77, 0.48), // 3 서도 어민숙소 (Dokdo Seodo!)
            (0.80, 0.44), // 4 탕건봉 해안 (Dokdo Seodo north!)
            (0.86, 0.57), // 5 동도 선착장 (Dokdo Dongdo!)
            (0.55, 0.58), // 6 울릉–독도 해협 부표
            (0.74, 0.55), // 7 삼형제굴바위 (Dokdo west)
            (0.84, 0.52), // 8 몽돌해변 (Dokdo center)
            (0.89, 0.52), // 9 독도 경비대 (Dokdo Dongdo east!)
            (0.58, 0.46), // 10 동해 북방선 항로점
            (0.90, 0.59)  // 11 독도 등대 끝 (exact painted lighthouse!)
        ]
    ]

    // MARK: - Calibration Entry Point

    public static func calibrate(_ chapter: ChapterDefinition) -> ChapterDefinition {
        let prof = profile(for: chapter.mapBaseAsset)
        let isMaritimeFerry = (chapter.transitKind == .ferry && chapter.id == "ulleung_dokdo")

        // 1) Calibrate node positions inside HUD-safe window & outside painted water polygons
        var newNodes = chapter.nodes
        if let override = chapterCoordOverrides[chapter.id], override.count == newNodes.count {
            newNodes = newNodes.enumerated().map { idx, n in
                MapNode(
                    id: n.id, name: n.name,
                    x: clamp(override[idx].0, safeMinX, safeMaxX),
                    y: clamp(override[idx].1, safeMinY, safeMaxY),
                    kind: n.kind, facilityKind: n.facilityKind,
                    isDeadEnd: n.isDeadEnd, connectsToMetro: n.connectsToMetro,
                    districtTag: n.districtTag
                )
            }
        } else {
            newNodes = newNodes.map { n in
                var p = NormPoint(x: clamp(n.x, safeMinX, safeMaxX), y: clamp(n.y, safeMinY, safeMaxY))
                if !isMaritimeFerry && !prof.waterZones.isEmpty {
                    p = pushOutOfWater(p, waterZones: prof.waterZones)
                }
                return MapNode(
                    id: n.id, name: n.name,
                    x: p.x, y: p.y,
                    kind: n.kind, facilityKind: n.facilityKind,
                    isDeadEnd: n.isDeadEnd, connectsToMetro: n.connectsToMetro,
                    districtTag: n.districtTag
                )
            }
        }

        let nodeById = Dictionary(uniqueKeysWithValues: newNodes.map { ($0.id, $0) })

        // 2) Synthesize curved 2.5D edge waypoints & route river crossings strictly over painted bridges!
        let newEdges: [MapEdge] = chapter.edges.map { edge in
            if !edge.waypoints.isEmpty { return edge }
            guard let a = nodeById[edge.from], let b = nodeById[edge.to] else { return edge }
            let pa = NormPoint(x: a.x, y: a.y)
            let pb = NormPoint(x: b.x, y: b.y)
            let crossesWater = segmentCrossesWater(pa, pb, waterZones: prof.waterZones)

            if edge.roadKind == .metro && chapter.transitKind == .ferry {
                let curve = gentleCurveWaypoint(from: pa, to: pb, seed: edge.id * 31 + chapter.index, mag: 0.045)
                return MapEdge(
                    id: edge.id, from: edge.from, to: edge.to,
                    roadKind: edge.roadKind, baseSeconds: edge.baseSeconds,
                    hasCCTV: edge.hasCCTV, label: edge.label,
                    waypoints: [curve], isBridgeOrOverwater: true
                )
            }

            if crossesWater && chapter.id == "ch03_suseong" {
                // Route Suseongmot edges cleanly along the dry lakeside promenade (never through the musical fountains!)
                let lakeRing = routeAroundSuseongmot(from: pa, to: pb)
                return MapEdge(
                    id: edge.id, from: edge.from, to: edge.to,
                    roadKind: edge.roadKind, baseSeconds: edge.baseSeconds,
                    hasCCTV: edge.hasCCTV, label: edge.label,
                    waypoints: lakeRing, isBridgeOrOverwater: false
                )
            }

            if crossesWater && !prof.bridges.isEmpty {
                let bestBridge = nearestBridge(between: pa, and: pb, bridges: prof.bridges)
                let distAto1 = hypot(pa.x - bestBridge.bankA.x, pa.y - bestBridge.bankA.y)
                let distAto2 = hypot(pa.x - bestBridge.bankB.x, pa.y - bestBridge.bankB.y)
                let ordered = distAto1 <= distAto2
                    ? [bestBridge.bankA, bestBridge.mid, bestBridge.bankB]
                    : [bestBridge.bankB, bestBridge.mid, bestBridge.bankA]
                return MapEdge(
                    id: edge.id, from: edge.from, to: edge.to,
                    roadKind: edge.roadKind, baseSeconds: edge.baseSeconds,
                    hasCCTV: edge.hasCCTV, label: edge.label,
                    waypoints: ordered, isBridgeOrOverwater: true
                )
            }

            // Gentle deterministic street-corridor bend avoiding other nodes for authentic 2.5D curved streets
            let mag: Double = (edge.roadKind == .highway) ? 0.028 : ((edge.roadKind == .alley) ? 0.032 : 0.020)
            let wp = gentleCurveWaypoint(from: pa, to: pb, seed: edge.id * 17 + chapter.index * 7, mag: mag, avoiding: newNodes, ignoreA: edge.from, ignoreB: edge.to)
            return MapEdge(
                id: edge.id, from: edge.from, to: edge.to,
                roadKind: edge.roadKind, baseSeconds: edge.baseSeconds,
                hasCCTV: edge.hasCCTV, label: edge.label,
                waypoints: [wp], isBridgeOrOverwater: crossesWater
            )
        }

        return ChapterDefinition(
            id: chapter.id, index: chapter.index, code: chapter.code,
            districtName: chapter.districtName, title: chapter.title, subtitle: chapter.subtitle,
            gimmick: chapter.gimmick, gimmickSummary: chapter.gimmickSummary,
            timeOfDay: chapter.timeOfDay,
            mapBaseAsset: chapter.mapBaseAsset, mapGlowAsset: chapter.mapGlowAsset,
            regionPackId: chapter.regionPackId, biome: chapter.biome, biomeTag: chapter.biomeTag,
            stampId: chapter.stampId, isFreeTrial: chapter.isFreeTrial,
            recommendedMinutes: chapter.recommendedMinutes,
            nodes: newNodes, edges: newEdges,
            metroLoopNodeIds: chapter.metroLoopNodeIds,
            transitKind: chapter.transitKind, transitLineHex: chapter.transitLineHex,
            policeStartNode: chapter.policeStartNode, policeStartNodeSecondary: chapter.policeStartNodeSecondary,
            thiefStartNode: chapter.thiefStartNode,
            extractionNodeIds: chapter.extractionNodeIds, alternateExtractionNodeIds: chapter.alternateExtractionNodeIds,
            treasureSpots: chapter.treasureSpots, majorRelic: chapter.majorRelic,
            policeOpeningCutscene: chapter.policeOpeningCutscene, thiefOpeningCutscene: chapter.thiefOpeningCutscene,
            policeTwistCutscene: chapter.policeTwistCutscene, thiefTwistCutscene: chapter.thiefTwistCutscene,
            policeWinCutscene: chapter.policeWinCutscene, policeLoseCutscene: chapter.policeLoseCutscene,
            thiefWinCutscene: chapter.thiefWinCutscene, thiefLoseCutscene: chapter.thiefLoseCutscene,
            cookieCutscene: chapter.cookieCutscene
        )
    }

    // MARK: - Geometry Helpers

    private static func clamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double {
        max(lo, min(hi, v))
    }

    private static func isInsideWater(_ p: NormPoint, waterZones: [WaterPoly]) -> Bool {
        waterZones.contains(where: { $0.contains(p) })
    }

    private static func pushOutOfWater(_ p: NormPoint, waterZones: [WaterPoly]) -> NormPoint {
        guard isInsideWater(p, waterZones: waterZones) else { return p }
        // Concentric radial search for nearest dry point inside HUD-safe bounds
        for step in 1...40 {
            let r = Double(step) * 0.018
            for aIdx in 0..<24 {
                let ang = Double(aIdx) * (.pi * 2.0 / 24.0)
                let cand = NormPoint(
                    x: clamp(p.x + cos(ang) * r, safeMinX, safeMaxX),
                    y: clamp(p.y + sin(ang) * r, safeMinY, safeMaxY)
                )
                if !isInsideWater(cand, waterZones: waterZones) {
                    return cand
                }
            }
        }
        return p
    }

    private static func segmentCrossesWater(_ a: NormPoint, _ b: NormPoint, waterZones: [WaterPoly]) -> Bool {
        guard !waterZones.isEmpty else { return false }
        for k in 1...8 {
            let t = Double(k) / 9.0
            let sample = NormPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t)
            if isInsideWater(sample, waterZones: waterZones) {
                return true
            }
        }
        return false
    }

    private static func nearestBridge(between a: NormPoint, and b: NormPoint, bridges: [BridgeSpan]) -> BridgeSpan {
        let midChord = NormPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)
        return bridges.min(by: {
            hypot($0.mid.x - midChord.x, $0.mid.y - midChord.y) < hypot($1.mid.x - midChord.x, $1.mid.y - midChord.y)
        }) ?? bridges[0]
    }

    /// Routes Suseongmot edges clockwise or counter-clockwise along the paved lakeside promenade,
    /// avoiding the center fountain water basin cleanly.
    private static func routeAroundSuseongmot(from a: NormPoint, to b: NormPoint) -> [NormPoint] {
        let cx = 0.50, cy = 0.51
        let rx = 0.33, ry = 0.255
        let a0 = atan2((a.y - cy) / ry, (a.x - cx) / rx)
        let a1 = atan2((b.y - cy) / ry, (b.x - cx) / rx)
        var diff = a1 - a0
        while diff > .pi { diff -= .pi * 2.0 }
        while diff < -.pi { diff += .pi * 2.0 }
        let steps = max(2, Int(ceil(abs(diff) / 0.58)))
        var pts: [NormPoint] = []
        pts.reserveCapacity(steps - 1)
        for s in 1..<steps {
            let t = Double(s) / Double(steps)
            let ang = a0 + diff * t
            pts.append(NormPoint(
                x: clamp(cx + cos(ang) * rx, safeMinX - 0.01, safeMaxX + 0.01),
                y: clamp(cy + sin(ang) * ry, safeMinY - 0.01, safeMaxY + 0.01)
            ))
        }
        if pts.isEmpty {
            let midAng = a0 + diff * 0.5
            pts.append(NormPoint(
                x: clamp(cx + cos(midAng) * rx, safeMinX - 0.01, safeMaxX + 0.01),
                y: clamp(cy + sin(midAng) * ry, safeMinY - 0.01, safeMaxY + 0.01)
            ))
        }
        return pts
    }

    private static func gentleCurveWaypoint(
        from a: NormPoint,
        to b: NormPoint,
        seed: Int,
        mag: Double,
        avoiding nodes: [MapNode] = [],
        ignoreA: Int = -1,
        ignoreB: Int = -1
    ) -> NormPoint {
        let dx = b.x - a.x
        let dy = b.y - a.y
        let len = max(hypot(dx, dy), 0.0001)
        let nx = -dy / len
        let ny = dx / len
        let mid = NormPoint(x: (a.x + b.x) * 0.5, y: (a.y + b.y) * 0.5)

        var sign: Double = (seed % 2 == 0) ? 1.0 : -1.0
        if !nodes.isEmpty {
            let pPos = NormPoint(x: mid.x + nx * mag, y: mid.y + ny * mag)
            let pNeg = NormPoint(x: mid.x - nx * mag, y: mid.y - ny * mag)
            let minPos = nodes.filter { $0.id != ignoreA && $0.id != ignoreB }.map { hypot($0.x - pPos.x, $0.y - pPos.y) }.min() ?? 1.0
            let minNeg = nodes.filter { $0.id != ignoreA && $0.id != ignoreB }.map { hypot($0.x - pNeg.x, $0.y - pNeg.y) }.min() ?? 1.0
            if minNeg > minPos + 0.01 { sign = -1.0 }
            else if minPos > minNeg + 0.01 { sign = 1.0 }
        }
        return NormPoint(
            x: clamp(mid.x + nx * sign * mag, safeMinX - 0.02, safeMaxX + 0.02),
            y: clamp(mid.y + ny * sign * mag, safeMinY - 0.02, safeMaxY + 0.02)
        )
    }
}
