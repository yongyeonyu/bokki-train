import SwiftUI
import GagaCore

/// National Campaign Map — ALL 18 Korean Regions (8 Metro/Special/Autonomous Cities + 10 Provinces/Islands = 75 playable chapters).
struct DaeguCampaignMapView: View {
    @ObservedObject var vm: GameViewModel

    private let columns = [
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12),
        GridItem(.flexible(), spacing: 12)
    ]

    private static let metroIds: Set<String> = ["daegu", "busan", "ulsan", "daejeon", "gwangju", "incheon", "sejong", "seoul"]

    private var isProvinceScope: Bool {
        !Self.metroIds.contains(vm.selectedProvinceId)
    }

    private var visibleProvinces: [ProvinceGroup] {
        if isProvinceScope {
            return NationalScenarios.provinces.filter { !Self.metroIds.contains($0.id) }
        } else {
            return NationalScenarios.provinces.filter { Self.metroIds.contains($0.id) }
        }
    }

    private var activeProvince: ProvinceGroup {
        NationalScenarios.provinces.first(where: { $0.id == vm.selectedProvinceId }) ?? visibleProvinces.first ?? NationalScenarios.provinces[0]
    }

    private func clearedCount(in prov: ProvinceGroup) -> Int {
        prov.chapters.filter { ch in
            vm.progressSnapshot.clearedPoliceChapterIds.contains(ch.id) ||
            vm.progressSnapshot.clearedThiefChapterIds.contains(ch.id)
        }.count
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
            let artHeight: CGFloat = isCompact ? 80 : min(160, max(116, (geo.size.height - 290) * 0.42))
            let deckOptions = vm.selectedRole == .police ? EquipmentKind.policeLoadoutOptions : EquipmentKind.thiefLoadoutOptions
            let equipped = vm.selectedLoadout(for: vm.selectedRole)

            ZStack {
                NoirTheme.abyss.ignoresSafeArea()

                VStack(spacing: isCompact ? 8 : 12) {
                    // Header
                    HStack(spacing: 12) {
                        Button {
                            vm.route = .home
                            vm.audio.play(.uiTap)
                        } label: {
                            Label("타이틀", systemImage: "chevron.left")
                                .font(.system(size: 12.5, weight: .bold))
                                .foregroundStyle(NoirTheme.paperText)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .noirCard(radius: 10)
                        }

                        VStack(alignment: .leading, spacing: 1) {
                            Text("전국 사건 지도")
                                .font(.system(size: isCompact ? 17 : 22, weight: .black))
                                .foregroundStyle(.white)
                            Text("전국 \(NationalScenarios.provinces.count)개 광역·특별·도·도서 완전판 · \(NationalScenarios.allChapters.count)개 구역")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(NoirTheme.mutedText)
                        }

                        Spacer()

                        // 2-Mode Scope Switcher: 8 Metro/Special/Autonomous Cities | 10 Provinces/Islands
                        HStack(spacing: 4) {
                            scopePill(isProvince: false, label: "광역·특별·자치시 8")
                            scopePill(isProvince: true, label: "전국 도·도서 10")
                        }
                        .padding(3)
                        .noirCard(radius: 99)

                        HStack(spacing: 4) {
                            rolePill(.police, label: "경찰", icon: "shield.fill", tint: NoirTheme.sirenBlue)
                            rolePill(.thief, label: "도둑", icon: "figure.run", tint: NoirTheme.amber)
                        }
                        .padding(3)
                        .noirCard(radius: 99)

                        NoirStampBadge(
                            text: vm.selectedRole == .police
                                ? "계급 · \(vm.progressSnapshot.policeCareerRank.koreanLabel)"
                                : "현상금 · \(vm.progressSnapshot.thiefBountyTier.bountyText)",
                            color: vm.selectedRole == .police
                                ? NoirTheme.color(hex: vm.progressSnapshot.policeCareerRank.colorHex)
                                : NoirTheme.color(hex: vm.progressSnapshot.thiefBountyTier.colorHex)
                        )

                        NoirStampBadge(text: "유물 \(vm.progressSnapshot.collectedRelicIds.count)/\(NationalScenarios.allRelics.count)", color: NoirTheme.gold)
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, isCompact ? 8 : 16)

                    // Scrollable Region Tabs filtered by active scope (Metro 6 OR Province 9)
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(visibleProvinces, id: \.id) { prov in
                                let active = prov.id == activeProvince.id
                                let done = clearedCount(in: prov)
                                let isCrown = (prov.id == "seoul" || prov.id == "jeju" || prov.id == "ulleungdo")
                                Button {
                                    vm.selectedProvinceId = prov.id
                                    vm.audio.play(.uiTap, volumeScale: 0.6)
                                } label: {
                                    HStack(spacing: 6) {
                                        if isCrown {
                                            Image(systemName: prov.id == "seoul" ? "crown.fill" : "star.fill")
                                                .font(.system(size: 10, weight: .black))
                                        }
                                        Text(prov.id == "seoul" ? "\(prov.name) (EP.18)" : prov.name)
                                            .font(.system(size: 12, weight: .black))
                                        NoirStampBadge(text: "\(done)/\(prov.chapters.count)", color: active ? NoirTheme.abyss : (done == prov.chapters.count ? NoirTheme.gold : NoirTheme.teal))
                                    }
                                    .foregroundStyle(active ? NoirTheme.abyss : NoirTheme.paperText)
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(Capsule().fill(active ? NoirTheme.amber : NoirTheme.panel))
                                    .overlay(Capsule().strokeBorder(isCrown && !active ? NoirTheme.gold.opacity(0.6) : NoirTheme.border.opacity(0.6), lineWidth: 1))
                                }
                            }
                        }
                        .padding(.horizontal, 22)
                    }

                    // Dual-Perspective Story Briefing Strip (spoiler-safe before first clear!)
                    if let dossier = StoryCatalog.dossier(for: activeProvince.id) {
                        let isPolice = vm.selectedRole == .police
                        let roleAccent = isPolice ? NoirTheme.sirenBlue : NoirTheme.amber
                        let maskSuspect = (clearedCount(in: activeProvince) == 0) && StoryCatalog.spoilerMaskedSuspectProvinces.contains(activeProvince.id)
                        HStack(spacing: 12) {
                            Image(maskSuspect ? "portrait_q" : dossier.suspectSpeaker.portraitAssetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 40, height: 40)
                                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(roleAccent, lineWidth: 1.5))
                                .saturation(maskSuspect ? 0.25 : 1.0)

                            VStack(alignment: .leading, spacing: 2) {
                                HStack(spacing: 6) {
                                    NoirStampBadge(text: dossier.episodeCode, color: roleAccent)
                                    Text(dossier.title)
                                        .font(.system(size: 12.5, weight: .black))
                                        .foregroundStyle(.white)
                                    Text("· \(isPolice ? "형사 한태수 시점" : (maskSuspect ? "미확인 용의자 시점" : "용의자 \(dossier.suspectName) 시점"))")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(roleAccent)
                                    Spacer()
                                    Text(dossier.lifeStageNote)
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(NoirTheme.mutedText)
                                        .lineLimit(1)
                                }
                                Text(maskSuspect ? dossier.tagline : (isPolice ? dossier.policePerspectiveSummary : dossier.thiefPerspectiveSummary))
                                    .font(.system(size: 10.8, weight: .medium))
                                    .foregroundStyle(NoirTheme.paperText)
                                    .lineLimit(1)
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .noirCard(border: roleAccent.opacity(0.45), fill: NoirTheme.slate, radius: 11)
                        .padding(.horizontal, 22)
                    }

                    // Chapter Grid
                    ScrollView(.vertical, showsIndicators: false) {
                        LazyVGrid(columns: columns, spacing: isCompact ? 10 : 14) {
                            ForEach(activeProvince.chapters) { chapter in
                                chapterCard(chapter, artHeight: artHeight)
                            }
                        }
                        .padding(.horizontal, 22)
                    }

                    // Pre-Match 2-Slot Loadout Deck Selector
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Image(systemName: "square.grid.2x2.fill").font(.system(size: 11)).foregroundStyle(NoirTheme.teal)
                            Text("출동 장비 덱 빌딩 (\(vm.selectedRole.displayName) · 2개 선택)")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(.white)
                            Spacer()
                            Text("비-P2W · 전술 빌드 커스텀")
                                .font(.system(size: 9.5, weight: .bold))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 8) {
                                ForEach(deckOptions, id: \.self) { kind in
                                    let isEq = equipped.contains(kind)
                                    Button {
                                        vm.toggleLoadoutItem(kind, role: vm.selectedRole)
                                    } label: {
                                        HStack(spacing: 6) {
                                            Image(systemName: kind.sfSymbol)
                                                .font(.system(size: 11, weight: .bold))
                                                .foregroundStyle(isEq ? NoirTheme.abyss : NoirTheme.sirenBlue)
                                            Text(kind.shortLabel)
                                                .font(.system(size: 11, weight: .black))
                                                .foregroundStyle(isEq ? NoirTheme.abyss : NoirTheme.paperText)
                                        }
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(Capsule().fill(isEq ? NoirTheme.gold : NoirTheme.panel))
                                        .overlay(Capsule().strokeBorder(isEq ? NoirTheme.amber : NoirTheme.border.opacity(0.6), lineWidth: 1))
                                    }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .noirCard(border: NoirTheme.teal.opacity(0.4), fill: NoirTheme.slate, radius: 12)
                    .padding(.horizontal, 22)
                    .padding(.bottom, isCompact ? 8 : 14)
                }
            }
        }
    }

    private func scopePill(isProvince: Bool, label: String) -> some View {
        let active = (isProvinceScope == isProvince)
        return Button {
            vm.selectedProvinceId = isProvince ? "gyeongbuk" : "daegu"
            vm.audio.play(.uiTap, volumeScale: 0.6)
        } label: {
            Text(label)
                .font(.system(size: 11, weight: .black))
                .foregroundStyle(active ? NoirTheme.abyss : NoirTheme.paperText)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? NoirTheme.teal : .clear))
        }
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
            vm.startCampaignChapter(chapter, role: vm.selectedRole)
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
                            .overlay(
                                LinearGradient(
                                    colors: [.black.opacity(0.08), NoirTheme.abyss.opacity(0.42)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .overlay(alignment: .bottomTrailing) {
                                Text("2.5D · \(chapter.biome.displayName)")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(NoirTheme.gold)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Capsule().fill(NoirTheme.abyss.opacity(0.78)))
                                    .padding(6)
                            }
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
                        } else if chapter.isFreeTrial && vm.selectedRole == .police && !vm.progressSnapshot.isFullGameUnlocked {
                            NoirStampBadge(text: "무료 체험", color: NoirTheme.teal)
                        }
                    }
                    .padding(8)

                    VStack {
                        Spacer()
                        HStack {
                            Text(chapter.districtName)
                                .font(.system(size: 14, weight: .black))
                                .foregroundStyle(.white)
                            Spacer()
                            if policeCleared { Image(systemName: "shield.checkmark.fill").foregroundStyle(NoirTheme.sirenBlue).font(.system(size: 12)) }
                            if thiefCleared { Image(systemName: "figure.run.circle.fill").foregroundStyle(NoirTheme.amber).font(.system(size: 12)) }
                            if hasRelic { Image(systemName: "star.fill").foregroundStyle(NoirTheme.gold).font(.system(size: 11)) }
                        }
                        .padding(.horizontal, 10)
                        .padding(.bottom, 6)
                    }
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text(chapter.title).font(.system(size: 12.5, weight: .bold)).foregroundStyle(NoirTheme.paperText).lineLimit(1)
                    Text(chapter.gimmick.displayName).font(.system(size: 10, weight: .semibold)).foregroundStyle(NoirTheme.teal).lineLimit(1)
                    HStack {
                        Image(systemName: "sparkles").font(.system(size: 9)).foregroundStyle(NoirTheme.gold)
                        Text(chapter.majorRelic.title).font(.system(size: 9.5, weight: .medium)).foregroundStyle(NoirTheme.mutedText).lineLimit(1)
                        Spacer()
                        Text("약 \(chapter.recommendedMinutes)분").font(.system(size: 9.5, weight: .bold, design: .monospaced)).foregroundStyle(NoirTheme.mutedText)
                    }
                }
                .padding(9)
                .background(NoirTheme.slate)
            }
            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(playable ? (policeCleared || thiefCleared ? NoirTheme.teal.opacity(0.75) : NoirTheme.border.opacity(0.7)) : NoirTheme.gold.opacity(0.35), lineWidth: 1.2)
            )
            .opacity(playable ? 1.0 : 0.88)
        }
        .buttonStyle(.plain)
    }
}
