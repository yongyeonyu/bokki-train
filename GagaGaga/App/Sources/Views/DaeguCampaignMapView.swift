import SwiftUI
import GagaCore

// MARK: - Geographic Pin Table for All 18 Korean Regions

struct KoreaRegionPin: Identifiable {
    let id: String
    let shortName: String
    let x: CGFloat
    let y: CGFloat
    let isIsland: Bool

    static let allPins: [KoreaRegionPin] = [
        KoreaRegionPin(id: "seoul",     shortName: "서울",     x: 0.34, y: 0.24, isIsland: false),
        KoreaRegionPin(id: "incheon",   shortName: "인천",     x: 0.23, y: 0.26, isIsland: false),
        KoreaRegionPin(id: "gyeonggi",  shortName: "경기",     x: 0.42, y: 0.30, isIsland: false),
        KoreaRegionPin(id: "gangwon",   shortName: "강원",     x: 0.62, y: 0.21, isIsland: false),
        KoreaRegionPin(id: "chungnam",  shortName: "충남",     x: 0.26, y: 0.45, isIsland: false),
        KoreaRegionPin(id: "sejong",    shortName: "세종",     x: 0.39, y: 0.44, isIsland: false),
        KoreaRegionPin(id: "chungbuk",  shortName: "충북",     x: 0.51, y: 0.40, isIsland: false),
        KoreaRegionPin(id: "daejeon",   shortName: "대전",     x: 0.42, y: 0.51, isIsland: false),
        KoreaRegionPin(id: "gyeongbuk", shortName: "경북",     x: 0.68, y: 0.44, isIsland: false),
        KoreaRegionPin(id: "daegu",     shortName: "대구",     x: 0.65, y: 0.56, isIsland: false),
        KoreaRegionPin(id: "ulsan",     shortName: "울산",     x: 0.78, y: 0.58, isIsland: false),
        KoreaRegionPin(id: "busan",     shortName: "부산",     x: 0.74, y: 0.67, isIsland: false),
        KoreaRegionPin(id: "gyeongnam", shortName: "경남",     x: 0.57, y: 0.65, isIsland: false),
        KoreaRegionPin(id: "jeonbuk",   shortName: "전북",     x: 0.35, y: 0.60, isIsland: false),
        KoreaRegionPin(id: "gwangju",   shortName: "광주",     x: 0.29, y: 0.70, isIsland: false),
        KoreaRegionPin(id: "jeonnam",   shortName: "전남",     x: 0.33, y: 0.78, isIsland: false),
        KoreaRegionPin(id: "jeju",      shortName: "제주",     x: 0.29, y: 0.92, isIsland: true),
        KoreaRegionPin(id: "ulleungdo", shortName: "울릉·독도", x: 0.87, y: 0.30, isIsland: true)
    ]

    static let transitLinks: [(String, String)] = [
        ("incheon", "seoul"), ("seoul", "gyeonggi"), ("gyeonggi", "gangwon"),
        ("seoul", "chungnam"), ("gyeonggi", "chungbuk"), ("chungnam", "sejong"),
        ("sejong", "daejeon"), ("chungbuk", "daejeon"), ("daejeon", "daegu"),
        ("gyeongbuk", "daegu"), ("daegu", "ulsan"), ("ulsan", "busan"),
        ("daegu", "busan"), ("daegu", "gyeongnam"), ("gyeongnam", "busan"),
        ("daejeon", "jeonbuk"), ("jeonbuk", "gwangju"), ("gwangju", "jeonnam"),
        ("jeonnam", "gyeongnam"), ("jeonnam", "jeju"), ("gyeongbuk", "ulleungdo"),
        ("gangwon", "ulleungdo")
    ]

    static func pin(for provinceId: String) -> KoreaRegionPin {
        allPins.first(where: { $0.id == provinceId }) ?? allPins[9] // default Daegu
    }
}

// MARK: - Stylized K-Noir South Korea Tactical Map (4-Act Progression)

struct KoreaNationalMapView: View {
    let selectedProvinceId: String
    let selectedActFilter: StoryAct?
    let role: GameRole
    let clearedCountByProvince: [String: Int]
    let totalCountByProvince: [String: Int]
    let interactive: Bool
    let onSelectProvince: (String) -> Void

    @State private var pulseExpanded: Bool = false

    private var accentColor: Color {
        if let filter = selectedActFilter {
            return NoirTheme.color(hex: filter.colorHex)
        }
        return role == .police ? NoirTheme.sirenBlue : NoirTheme.amber
    }

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height

            ZStack {
                // Deep Tactical Sea Backdrop + Sonar Rings
                LinearGradient(
                    colors: [
                        Color(red: 0.025, green: 0.048, blue: 0.095),
                        Color(red: 0.035, green: 0.072, blue: 0.130),
                        Color(red: 0.020, green: 0.036, blue: 0.072)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )

                Canvas { ctx, size in
                    // Fine tactical lat/lon grid
                    var grid = Path()
                    for x in stride(from: CGFloat(0), through: size.width, by: max(28, size.width / 10)) {
                        grid.move(to: CGPoint(x: x, y: 0))
                        grid.addLine(to: CGPoint(x: x, y: size.height))
                    }
                    for y in stride(from: CGFloat(0), through: size.height, by: max(28, size.height / 10)) {
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                    }
                    ctx.stroke(grid, with: .color(Color.cyan.opacity(0.07)), lineWidth: 0.8)

                    // Sonar rings centered on selected region or Seoul/Daegu
                    let focusPin = KoreaRegionPin.pin(for: selectedProvinceId)
                    let center = CGPoint(x: size.width * focusPin.x, y: size.height * focusPin.y)
                    for rFrac in [0.18, 0.34, 0.52, 0.72] {
                        let r = min(size.width, size.height) * rFrac
                        let circle = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2))
                        ctx.stroke(circle, with: .color(accentColor.opacity(0.10)), style: StrokeStyle(lineWidth: 0.9, dash: [4, 5]))
                    }

                    // Mainland South Korea stylized peninsula silhouette
                    let pts: [(CGFloat, CGFloat)] = [
                        (0.28, 0.15), (0.37, 0.12), (0.50, 0.09), (0.61, 0.08),
                        (0.69, 0.16), (0.74, 0.28), (0.79, 0.42), (0.81, 0.56),
                        (0.79, 0.65), (0.72, 0.72), (0.63, 0.74), (0.52, 0.77),
                        (0.41, 0.81), (0.28, 0.82), (0.21, 0.76), (0.20, 0.66),
                        (0.23, 0.58), (0.19, 0.49), (0.18, 0.41), (0.24, 0.35),
                        (0.20, 0.27), (0.24, 0.20)
                    ]
                    var mainland = Path()
                    mainland.move(to: CGPoint(x: pts[0].0 * size.width, y: pts[0].1 * size.height))
                    for p in pts.dropFirst() {
                        mainland.addLine(to: CGPoint(x: p.0 * size.width, y: p.1 * size.height))
                    }
                    mainland.closeSubpath()

                    ctx.fill(mainland, with: .color(Color(red: 0.10, green: 0.15, blue: 0.24)))
                    ctx.stroke(mainland, with: .color(NoirTheme.teal.opacity(0.55)), lineWidth: 1.8)

                    // Jeju Island
                    let jejuRect = CGRect(x: size.width * 0.22, y: size.height * 0.895, width: size.width * 0.14, height: size.height * 0.052)
                    let jeju = Path(ellipseIn: jejuRect)
                    ctx.fill(jeju, with: .color(Color(red: 0.11, green: 0.16, blue: 0.25)))
                    ctx.stroke(jeju, with: .color(NoirTheme.teal.opacity(0.65)), lineWidth: 1.4)

                    // Ulleungdo & Dokdo
                    let ulRect = CGRect(x: size.width * 0.835, y: size.height * 0.275, width: size.width * 0.048, height: size.height * 0.036)
                    let ul = Path(ellipseIn: ulRect)
                    ctx.fill(ul, with: .color(Color(red: 0.12, green: 0.18, blue: 0.28)))
                    ctx.stroke(ul, with: .color(NoirTheme.gold.opacity(0.65)), lineWidth: 1.2)

                    let dokRect = CGRect(x: size.width * 0.905, y: size.height * 0.305, width: 6, height: 6)
                    let dok = Path(ellipseIn: dokRect)
                    ctx.fill(dok, with: .color(NoirTheme.gold.opacity(0.95)))

                    // Subtle base transit arcs
                    for (aId, bId) in KoreaRegionPin.transitLinks {
                        let a = KoreaRegionPin.pin(for: aId)
                        let b = KoreaRegionPin.pin(for: bId)
                        var link = Path()
                        link.move(to: CGPoint(x: a.x * size.width, y: a.y * size.height))
                        link.addLine(to: CGPoint(x: b.x * size.width, y: b.y * size.height))
                        let isSea = (a.isIsland || b.isIsland)
                        ctx.stroke(
                            link,
                            with: .color(isSea ? Color.cyan.opacity(0.18) : Color.white.opacity(0.09)),
                            style: StrokeStyle(lineWidth: 0.8, dash: isSea ? [4, 4] : [])
                        )
                    }

                    // Ordered 4-Act Story Progression Trail (1막 -> 2막 -> 3막 -> 4막 Seoul!)
                    let ordered = StoryCatalog.orderedStoryProvinceIds
                    for idx in 0..<(ordered.count - 1) {
                        let fromId = ordered[idx]
                        let toId = ordered[idx + 1]
                        let act = StoryCatalog.storyAct(for: toId)
                        let matchesFilter = (selectedActFilter == nil || selectedActFilter == act || selectedActFilter == StoryCatalog.storyAct(for: fromId))
                        let a = KoreaRegionPin.pin(for: fromId)
                        let b = KoreaRegionPin.pin(for: toId)
                        let p1 = CGPoint(x: a.x * size.width, y: a.y * size.height)
                        let p2 = CGPoint(x: b.x * size.width, y: b.y * size.height)
                        var trail = Path()
                        trail.move(to: p1)
                        trail.addLine(to: p2)
                        let actColor = NoirTheme.color(hex: act.colorHex)
                        let isSea = (a.isIsland || b.isIsland)
                        ctx.stroke(
                            trail,
                            with: .color(actColor.opacity(matchesFilter ? 0.72 : 0.14)),
                            style: StrokeStyle(
                                lineWidth: matchesFilter ? (act == .act4 ? 2.6 : 1.75) : 0.9,
                                dash: isSea ? [5, 4] : []
                            )
                        )
                    }
                }

                // Subtle Sea Labels
                Text("동해")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.cyan.opacity(0.32))
                    .position(x: w * 0.87, y: h * 0.44)
                Text("서해")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.cyan.opacity(0.32))
                    .position(x: w * 0.11, y: h * 0.46)
                Text("남해")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(Color.cyan.opacity(0.32))
                    .position(x: w * 0.56, y: h * 0.86)

                // Interactive Region Pins (All 18 color-coded by 1막~4막 StoryAct)
                ForEach(KoreaRegionPin.allPins) { pin in
                    let isSelected = (pin.id == selectedProvinceId)
                    let pinAct = StoryCatalog.storyAct(for: pin.id)
                    let actColor = NoirTheme.color(hex: pinAct.colorHex)
                    let matchesAct = (selectedActFilter == nil || selectedActFilter == pinAct)
                    let done = clearedCountByProvince[pin.id] ?? 0
                    let total = totalCountByProvince[pin.id] ?? 1
                    let allDone = done >= total && total > 0
                    let pinColor: Color = isSelected ? actColor : (allDone ? NoirTheme.gold : actColor.opacity(0.92))

                    Button {
                        if interactive {
                            onSelectProvince(pin.id)
                        }
                    } label: {
                        ZStack {
                            if isSelected {
                                Circle()
                                    .strokeBorder(actColor.opacity(pulseExpanded ? 0.15 : 0.88), lineWidth: 2.2)
                                    .frame(width: pulseExpanded ? 36 : 18, height: pulseExpanded ? 36 : 18)
                                Circle()
                                    .fill(actColor.opacity(0.24))
                                    .frame(width: 22, height: 22)
                            }
                            Circle()
                                .fill(pinColor)
                                .frame(width: isSelected ? 11.5 : (pinAct == .act4 ? 9.5 : 7.5), height: isSelected ? 11.5 : (pinAct == .act4 ? 9.5 : 7.5))
                                .overlay(Circle().stroke(NoirTheme.abyss, lineWidth: 1.4))
                                .shadow(color: isSelected ? actColor : (pinAct == .act4 ? NoirTheme.gold.opacity(0.75) : .clear), radius: 6)

                            Text(pin.shortName)
                                .font(.system(size: isSelected ? 10 : 8.5, weight: isSelected ? .black : .bold))
                                .foregroundStyle(isSelected ? NoirTheme.abyss : .white)
                                .padding(.horizontal, isSelected ? 6 : 4)
                                .padding(.vertical, isSelected ? 2 : 1)
                                .background(
                                    Capsule().fill(isSelected ? actColor : NoirTheme.abyss.opacity(0.84))
                                )
                                .overlay(
                                    Capsule().strokeBorder(isSelected ? Color.white.opacity(0.88) : actColor.opacity(0.55), lineWidth: 0.8)
                                )
                                .offset(y: pin.id == "seoul" || pin.id == "sejong" ? -15 : 14)
                        }
                    }
                    .buttonStyle(.plain)
                    .opacity(matchesAct || isSelected ? 1.0 : 0.30)
                    .allowsHitTesting(interactive)
                    .position(x: pin.x * w, y: pin.y * h)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(accentColor.opacity(0.45), lineWidth: 1.2)
            )
            .onAppear {
                withAnimation(.easeOut(duration: 1.4).repeatForever(autoreverses: false)) {
                    pulseExpanded = true
                }
            }
        }
    }
}

// MARK: - Cinematic National Korea Map -> District Zoom-In Overlay

struct NationalMapZoomOverlay: View {
    let provinceId: String
    let chapter: ChapterDefinition
    let role: GameRole
    let progress: CGFloat

    private var accentColor: Color {
        role == .police ? NoirTheme.sirenBlue : NoirTheme.amber
    }

    var body: some View {
        let pin = KoreaRegionPin.pin(for: provinceId)
        let provName = StoryCatalog.provinceDisplayName(for: provinceId)
        let act = StoryCatalog.storyAct(for: provinceId)
        let eased = min(1.0, max(0.0, progress))
        let zoomScale = 1.0 + pow(eased, 1.8) * 5.2

        GeometryReader { geo in
            ZStack {
                NoirTheme.abyss.ignoresSafeArea()

                KoreaNationalMapView(
                    selectedProvinceId: provinceId,
                    selectedActFilter: act,
                    role: role,
                    clearedCountByProvince: [:],
                    totalCountByProvince: [:],
                    interactive: false,
                    onSelectProvince: { _ in }
                )
                .frame(width: min(geo.size.width * 0.62, 560), height: geo.size.height * 0.88)
                .scaleEffect(zoomScale, anchor: UnitPoint(x: pin.x, y: pin.y))
                .opacity(eased > 0.86 ? Double(1.0 - (eased - 0.86) / 0.14) : 1.0)

                // Locking Tactical Reticle & Breadcrumb Callout
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        NoirStampBadge(text: act.shortTitle, color: NoirTheme.color(hex: act.colorHex))
                        NoirStampBadge(text: chapter.code, color: accentColor)
                        NoirStampBadge(
                            text: role == .police ? "형사 한태수 출동" : "도둑 백동구 침투",
                            color: role == .police ? NoirTheme.sirenBlue : NoirTheme.amber
                        )
                    }

                    Text("\(act.shortTitle) · \(provName) → \(chapter.districtName)")
                        .font(.system(size: 26, weight: .black))
                        .foregroundStyle(.white)
                        .shadow(color: accentColor.opacity(0.85), radius: 14)

                    Text(chapter.title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(NoirTheme.paperText.opacity(0.92))

                    ZStack {
                        Circle()
                            .strokeBorder(accentColor, lineWidth: 2.5)
                            .frame(width: 96 - eased * 32, height: 96 - eased * 32)
                        Circle()
                            .strokeBorder(Color.white.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, dash: [8, 6]))
                            .frame(width: 124 - eased * 44, height: 124 - eased * 44)
                            .rotationEffect(.degrees(Double(eased) * 180))
                        Image(systemName: "scope")
                            .font(.system(size: 26, weight: .black))
                            .foregroundStyle(accentColor)
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(NoirTheme.abyss.opacity(0.55)))
                .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(accentColor.opacity(0.55), lineWidth: 1.2))
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }
}

// MARK: - Split-Screen National Campaign Map View

/// National Campaign Map — Interactive South Korea Map (all 18 regions) paired with chapter cards & 3-slot item deck.
struct DaeguCampaignMapView: View {
    @ObservedObject var vm: GameViewModel
    @State private var selectedActFilter: StoryAct? = nil

    private let columns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    private var activeProvince: ProvinceGroup {
        NationalScenarios.provinces.first(where: { $0.id == vm.selectedProvinceId }) ?? NationalScenarios.provinces[0]
    }

    private func clearedCount(in prov: ProvinceGroup) -> Int {
        prov.chapters.filter { ch in
            vm.progressSnapshot.clearedPoliceChapterIds.contains(ch.id) ||
            vm.progressSnapshot.clearedThiefChapterIds.contains(ch.id)
        }.count
    }

    private var clearedMap: [String: Int] {
        Dictionary(uniqueKeysWithValues: NationalScenarios.provinces.map { ($0.id, clearedCount(in: $0)) })
    }

    private var totalMap: [String: Int] {
        Dictionary(uniqueKeysWithValues: NationalScenarios.provinces.map { ($0.id, $0.chapters.count) })
    }

    private func cardKeyArt(for chapter: ChapterDefinition) -> String {
        if chapter.id.hasPrefix("busan_") || chapter.id.hasPrefix("ulsan_") { return "cutscene_busan_bridge" }
        if chapter.id.hasPrefix("daejeon_") || chapter.id.hasPrefix("sejong_") { return "cutscene_daejeon_hanbit" }
        if chapter.id.hasPrefix("gwangju_") { return "cutscene_gwangju_acc" }
        if chapter.id.hasPrefix("incheon_") { return "cutscene_incheon_bridge" }
        if chapter.id.hasPrefix("seoul_") { return "cutscene_seoul_namsan" }
        if chapter.id.hasPrefix("gyeongju_") || chapter.id.hasPrefix("gb_") { return "cutscene_gyeongju_hanok" }
        if chapter.id.hasPrefix("gn_") || chapter.id.hasPrefix("jn_") { return "cutscene_yeosu_nightsea" }
        if chapter.id.hasPrefix("jb_") || chapter.id.hasPrefix("cn_") || chapter.id.hasPrefix("gg_") { return "cutscene_suwon_hwaseong" }
        if chapter.id.hasPrefix("cb_") || chapter.id.hasPrefix("gw_") { return "cutscene_gangwon_coast" }
        if chapter.id.hasPrefix("jj_") || chapter.id.hasPrefix("ulleung_") { return "cutscene_jeju_basalt" }
        return "cutscene_daegu_finale"
    }

    var body: some View {
        GeometryReader { geo in
            let isCompact = geo.size.height < 520
            let artHeight: CGFloat = isCompact ? 76 : min(124, max(96, (geo.size.height - 290) * 0.34))
            let deckOptions = vm.selectedRole == .police ? EquipmentKind.policeLoadoutOptions : EquipmentKind.thiefLoadoutOptions
            let equipped = vm.selectedLoadout(for: vm.selectedRole)

            ZStack {
                NoirTheme.abyss.ignoresSafeArea()

                VStack(spacing: isCompact ? 8 : 10) {
                    // Header
                    HStack(spacing: 10) {
                        Button {
                            vm.route = .home
                            vm.audio.play(.uiTap)
                        } label: {
                            Label("타이틀", systemImage: "chevron.left")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(NoirTheme.paperText)
                                .padding(.horizontal, 11)
                                .padding(.vertical, 6)
                                .noirCard(radius: 10)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text("전국 사건 지도")
                                .font(.system(size: isCompact ? 17 : 21, weight: .black))
                                .foregroundStyle(.white)
                            Text("지도 핀을 눌러 권역 선택 · 챕터 클릭 시 대구 중구 등 현장으로 확대 진입")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(NoirTheme.mutedText)
                        }

                        Spacer()

                        HStack(spacing: 4) {
                            rolePill(.police, label: "경찰", icon: "shield.fill", tint: NoirTheme.sirenBlue)
                            rolePill(.thief, label: "도둑", icon: "figure.run", tint: NoirTheme.amber)
                        }
                        .padding(3)
                        .noirCard(radius: 99)

                        HStack(spacing: 3) {
                            ForEach(Difficulty.allCases, id: \.self) { diff in
                                let active = vm.selectedDifficulty == diff
                                Button {
                                    vm.selectedDifficulty = diff
                                    vm.audio.play(.uiTap, volumeScale: 0.6)
                                } label: {
                                    Text(diff.displayName)
                                        .font(.system(size: 10.5, weight: .black))
                                        .foregroundStyle(active ? NoirTheme.abyss : NoirTheme.paperText)
                                        .padding(.horizontal, 9)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(active ? NoirTheme.gold : .clear))
                                }
                            }
                        }
                        .padding(3)
                        .noirCard(radius: 99)

                        NoirStampBadge(text: "유물 \(vm.progressSnapshot.collectedRelicIds.count)/\(NationalScenarios.allRelics.count)", color: NoirTheme.gold)
                    }
                    .padding(.horizontal, 18)
                    .padding(.top, isCompact ? 8 : 14)

                    // Live Role-Aware Difficulty Profile Preview Strip
                    let profile = DifficultyProfile.resolve(playerRole: vm.selectedRole, difficulty: vm.selectedDifficulty, mode: .campaign)
                    HStack(spacing: 10) {
                        Image(systemName: vm.selectedRole == .police ? "shield.lefthalf.filled" : "figure.run.circle.fill")
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(vm.selectedRole == .police ? NoirTheme.sirenBlue : NoirTheme.amber)
                        Text("\(vm.selectedRole.displayName) · \(vm.selectedDifficulty.displayName) 난이도")
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(.white)
                        Divider().frame(height: 12).overlay(NoirTheme.border)
                        Text(profile.summaryText)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(NoirTheme.gold)
                        Spacer()
                        Text(profile.allyTier.summary)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(NoirTheme.mutedText)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .noirCard(border: NoirTheme.gold.opacity(0.38), fill: NoirTheme.slate, radius: 10)
                    .padding(.horizontal, 18)

                    // Split-Screen Body: Left = 4-Act Selector + South Korea Interactive Map (40%), Right = Selected Region + 3-Slot Deck (60%)
                    HStack(spacing: 14) {
                        // LEFT: 4-Act Filter Bar + Full-height South Korea Tactical Map
                        VStack(spacing: 6) {
                            HStack(spacing: 4) {
                                actFilterPill(nil, label: "전체", color: NoirTheme.teal)
                                ForEach(StoryAct.allCases) { act in
                                    actFilterPill(act, label: act.compactLabel, color: NoirTheme.color(hex: act.colorHex))
                                }
                            }
                            .padding(3)
                            .noirCard(radius: 10)

                            KoreaNationalMapView(
                                selectedProvinceId: activeProvince.id,
                                selectedActFilter: selectedActFilter,
                                role: vm.selectedRole,
                                clearedCountByProvince: clearedMap,
                                totalCountByProvince: totalMap,
                                interactive: true
                            ) { provId in
                                withAnimation(.spring(response: 0.25)) {
                                    vm.selectedProvinceId = provId
                                }
                                vm.audio.play(.uiTap, volumeScale: 0.65)
                            }

                            let curAct = StoryCatalog.storyAct(for: activeProvince.id)
                            HStack(spacing: 6) {
                                Circle().fill(NoirTheme.color(hex: curAct.colorHex)).frame(width: 7, height: 7)
                                Text("\(curAct.shortTitle) · \(activeProvince.name) (\(clearedCount(in: activeProvince))/\(activeProvince.chapters.count))")
                                    .font(.system(size: 10, weight: .black))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Spacer()
                                Text("18권역 · \(NationalScenarios.allChapters.count)구역")
                                    .font(.system(size: 9.2, weight: .bold, design: .monospaced))
                                    .foregroundStyle(NoirTheme.mutedText)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .noirCard(radius: 9)
                        }
                        .frame(width: max(290, geo.size.width * 0.40))

                        // RIGHT: Story Briefing + Chapter Grid + 3-Slot Item Loadout Deck
                        VStack(spacing: 9) {
                            // Dual-Perspective Story Briefing Strip
                            if let dossier = StoryCatalog.dossier(for: activeProvince.id) {
                                let isPolice = vm.selectedRole == .police
                                let roleAccent = isPolice ? NoirTheme.sirenBlue : NoirTheme.amber
                                let maskSuspect = (clearedCount(in: activeProvince) == 0) && StoryCatalog.spoilerMaskedSuspectProvinces.contains(activeProvince.id)
                                HStack(spacing: 10) {
                                    Image(maskSuspect ? "portrait_q" : dossier.suspectSpeaker.portraitAssetName)
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 38, height: 38)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(roleAccent, lineWidth: 1.4))
                                        .saturation(maskSuspect ? 0.25 : 1.0)

                                    VStack(alignment: .leading, spacing: 2) {
                                        let dossierAct = StoryCatalog.storyAct(for: activeProvince.id)
                                        HStack(spacing: 6) {
                                            NoirStampBadge(text: dossierAct.compactLabel, color: NoirTheme.color(hex: dossierAct.colorHex))
                                            NoirStampBadge(text: dossier.episodeCode, color: roleAccent)
                                            Text(dossier.title)
                                                .font(.system(size: 12.5, weight: .black))
                                                .foregroundStyle(.white)
                                            Spacer()
                                            Text(isPolice ? "형사 시점" : "도둑 시점")
                                                .font(.system(size: 9.5, weight: .black))
                                                .foregroundStyle(roleAccent)
                                        }
                                        Text(maskSuspect ? dossier.tagline : (isPolice ? dossier.policePerspectiveSummary : dossier.thiefPerspectiveSummary))
                                            .font(.system(size: 10.5, weight: .medium))
                                            .foregroundStyle(NoirTheme.paperText)
                                            .lineLimit(2)
                                    }
                                }
                                .padding(.horizontal, 10)
                                .padding(.vertical, 7)
                                .noirCard(border: roleAccent.opacity(0.45), fill: NoirTheme.slate, radius: 11)
                            }

                            // 2-Column Chapter Cards
                            ScrollView(.vertical, showsIndicators: false) {
                                LazyVGrid(columns: columns, spacing: 10) {
                                    ForEach(activeProvince.chapters) { chapter in
                                        chapterCard(chapter, artHeight: artHeight)
                                    }
                                }
                            }

                            // Pre-Match 3-Slot Item Loadout Deck Selector
                            VStack(alignment: .leading, spacing: 5) {
                                HStack {
                                    Image(systemName: "bag.fill").font(.system(size: 11)).foregroundStyle(NoirTheme.teal)
                                    Text("출동 아이템 덱 (\(vm.selectedRole.displayName) · 3개 선택)")
                                        .font(.system(size: 11, weight: .heavy))
                                        .foregroundStyle(.white)
                                    Spacer()
                                    Text("현장 드롭 아이템도 양측 모두 획득 가능!")
                                        .font(.system(size: 9.2, weight: .bold))
                                        .foregroundStyle(NoirTheme.gold)
                                }
                                ScrollView(.horizontal, showsIndicators: false) {
                                    HStack(spacing: 7) {
                                        ForEach(deckOptions, id: \.self) { kind in
                                            let isEq = equipped.contains(kind)
                                            Button {
                                                vm.toggleLoadoutItem(kind, role: vm.selectedRole)
                                            } label: {
                                                HStack(spacing: 5) {
                                                    Image(systemName: kind.sfSymbol)
                                                        .font(.system(size: 11, weight: .bold))
                                                        .foregroundStyle(isEq ? NoirTheme.abyss : NoirTheme.sirenBlue)
                                                    Text(kind.shortLabel)
                                                        .font(.system(size: 10.5, weight: .black))
                                                        .foregroundStyle(isEq ? NoirTheme.abyss : NoirTheme.paperText)
                                                    Text(kind.cost == 0 ? "무료" : "\(kind.cost)만")
                                                        .font(.system(size: 8.8, weight: .bold, design: .monospaced))
                                                        .foregroundStyle(isEq ? NoirTheme.abyss.opacity(0.75) : NoirTheme.mutedText)
                                                }
                                                .padding(.horizontal, 10)
                                                .padding(.vertical, 6)
                                                .background(Capsule().fill(isEq ? NoirTheme.gold : NoirTheme.panel))
                                                .overlay(Capsule().strokeBorder(isEq ? NoirTheme.amber : NoirTheme.border.opacity(0.6), lineWidth: 1))
                                            }
                                        }
                                    }
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .noirCard(border: NoirTheme.teal.opacity(0.42), fill: NoirTheme.slate, radius: 12)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, isCompact ? 8 : 14)
                }
            }
        }
    }

    private func actFilterPill(_ act: StoryAct?, label: String, color: Color) -> some View {
        let active = (selectedActFilter == act)
        return Button {
            withAnimation(.spring(response: 0.24)) {
                selectedActFilter = act
                if let act, let first = act.provinceIds.first {
                    vm.selectedProvinceId = first
                }
            }
            vm.audio.play(.uiTap, volumeScale: 0.6)
        } label: {
            Text(label)
                .font(.system(size: 9.2, weight: .black))
                .foregroundStyle(active ? NoirTheme.abyss : NoirTheme.paperText)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(active ? color : .clear))
        }
        .buttonStyle(.plain)
    }

    private func rolePill(_ role: GameRole, label: String, icon: String, tint: Color) -> some View {
        let active = vm.selectedRole == role
        return Button {
            vm.selectedRole = role
            vm.audio.play(.uiTap, volumeScale: 0.6)
        } label: {
            Label(label, systemImage: icon)
                .font(.system(size: 11.5, weight: .heavy))
                .foregroundStyle(active ? NoirTheme.abyss : NoirTheme.paperText)
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? tint : .clear))
        }
    }

    private func chapterCard(_ chapter: ChapterDefinition, artHeight: CGFloat) -> some View {
        let playable = vm.persistence.isChapterPlayable(chapter, role: vm.selectedRole)
        let policeCleared = vm.progressSnapshot.clearedPoliceChapterIds.contains(chapter.id)
        let thiefCleared = vm.progressSnapshot.clearedThiefChapterIds.contains(chapter.id)
        let bestRank = vm.persistence.bestRank(for: chapter.id)
        let hasRelic = vm.progressSnapshot.collectedRelicIds.contains(chapter.majorRelic.id)

        return Button {
            vm.startCampaignChapter(chapter, role: vm.selectedRole, animateZoom: true)
        } label: {
            VStack(alignment: .leading, spacing: 0) {
                ZStack(alignment: .topLeading) {
                    if !chapter.mapBaseAsset.isEmpty, UIImage(named: chapter.mapBaseAsset) != nil {
                        Image(chapter.mapBaseAsset)
                            .resizable()
                            .scaledToFill()
                            .frame(height: artHeight)
                            .clipped()
                    } else {
                        Image(cardKeyArt(for: chapter))
                            .resizable()
                            .scaledToFill()
                            .frame(height: artHeight)
                            .clipped()
                    }

                    LinearGradient(colors: [.black.opacity(0.08), NoirTheme.slate.opacity(0.92)], startPoint: .top, endPoint: .bottom)
                        .frame(height: artHeight)

                    HStack {
                        NoirStampBadge(text: chapter.code, color: playable ? NoirTheme.amber : NoirTheme.mutedText)
                        if let bestRank {
                            NoirStampBadge(text: bestRank.shortLabel, color: NoirTheme.color(hex: bestRank.colorHex))
                        }
                        Spacer()
                        if !playable {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(NoirTheme.gold)
                                .padding(5)
                                .background(Circle().fill(.black.opacity(0.72)))
                        } else if chapter.isFreeTrial && !vm.progressSnapshot.isFullGameUnlocked {
                            NoirStampBadge(text: "무료 체험", color: NoirTheme.teal)
                        }
                    }
                    .padding(7)

                    VStack {
                        Spacer()
                        HStack {
                            Text(chapter.districtName)
                                .font(.system(size: 13.5, weight: .black))
                                .foregroundStyle(.white)
                            Spacer()
                            if policeCleared { Image(systemName: "shield.checkmark.fill").foregroundStyle(NoirTheme.sirenBlue).font(.system(size: 11.5)) }
                            if thiefCleared { Image(systemName: "figure.run.circle.fill").foregroundStyle(NoirTheme.amber).font(.system(size: 11.5)) }
                            if hasRelic { Image(systemName: "star.fill").foregroundStyle(NoirTheme.gold).font(.system(size: 10.5)) }
                        }
                        .padding(.horizontal, 9)
                        .padding(.bottom, 5)
                    }
                }

                VStack(alignment: .leading, spacing: 2) {
                    Text(chapter.title).font(.system(size: 12, weight: .bold)).foregroundStyle(NoirTheme.paperText).lineLimit(1)
                    Text(chapter.gimmick.displayName).font(.system(size: 9.8, weight: .semibold)).foregroundStyle(NoirTheme.teal).lineLimit(1)
                    HStack {
                        Image(systemName: "sparkles").font(.system(size: 9)).foregroundStyle(NoirTheme.gold)
                        Text(chapter.majorRelic.title).font(.system(size: 9.2, weight: .medium)).foregroundStyle(NoirTheme.mutedText).lineLimit(1)
                        Spacer()
                        Text("약 \(chapter.recommendedMinutes)분").font(.system(size: 9.2, weight: .bold, design: .monospaced)).foregroundStyle(NoirTheme.mutedText)
                    }
                }
                .padding(8)
                .background(NoirTheme.slate)
            }
            .clipShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .strokeBorder(playable ? (policeCleared || thiefCleared ? NoirTheme.teal.opacity(0.75) : NoirTheme.border.opacity(0.7)) : NoirTheme.gold.opacity(0.35), lineWidth: 1.2)
            )
            .opacity(playable ? 1.0 : 0.88)
        }
        .buttonStyle(.plain)
    }
}
