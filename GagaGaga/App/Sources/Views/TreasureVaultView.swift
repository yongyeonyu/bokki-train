import SwiftUI
import GagaCore

/// Silver Bird 23-Relic Collector Vault + 27 Medals & 75 Regional Stamps gallery.
struct TreasureVaultView: View {
    @ObservedObject var vm: GameViewModel
    @State private var selectedTab: Int = 0
    @State private var selectedRelic: TreasureRelic = NationalScenarios.allRelics[0]

    private let relicColumns = [
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10),
        GridItem(.flexible(), spacing: 10)
    ]

    var body: some View {
        GeometryReader { geo in
            let isCompact = geo.size.height < 520
            let tileArtH: CGFloat = isCompact ? 76 : min(175, max(115, (geo.size.height - 250) * 0.42))
            let inspArtH: CGFloat = isCompact ? 112 : 196
            let collected = vm.progressSnapshot.collectedRelicIds.count

            ZStack {
                NoirTheme.abyss.ignoresSafeArea()

                VStack(spacing: isCompact ? 10 : 14) {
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
                            Text("은색 새 유물 · 훈장 보관함")
                                .font(.system(size: isCompact ? 18 : 22, weight: .black))
                                .foregroundStyle(.white)
                            Text("전국 \(NationalScenarios.allRelics.count)종 유물 · \(NationalScenarios.allMedals.count)종 훈장 · \(NationalScenarios.allStamps.count)종 지역 명물 도장")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(NoirTheme.mutedText)
                        }

                        Spacer()

                        Picker("", selection: $selectedTab) {
                            Text("유물 \(collected)/\(NationalScenarios.allRelics.count)").tag(0)
                            Text("훈장 · 도장").tag(1)
                            Text("스토리 · 복선").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .frame(width: 300)

                        if vm.progressSnapshot.isTrueEndingUnlocked {
                            Button { vm.playTrueEndingCutscene() } label: {
                                Label("트루 엔딩", systemImage: "play.fill")
                            }
                            .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.gold, foreground: NoirTheme.abyss))
                        }
                    }
                    .padding(.horizontal, 22)
                    .padding(.top, isCompact ? 10 : 16)

                    if selectedTab == 0 {
                        relicsTabView(isCompact: isCompact, tileArtH: tileArtH, inspArtH: inspArtH, collected: collected)
                    } else if selectedTab == 1 {
                        medalsAndStampsTabView()
                    } else {
                        storyDossierTabView()
                    }
                }
            }
            .onAppear {
                selectedTab = vm.vaultInitialTab
            }
        }
    }

    private func relicsTabView(isCompact: Bool, tileArtH: CGFloat, inspArtH: CGFloat, collected: Int) -> some View {
        HStack(spacing: 14) {
            VStack(spacing: 10) {
                ScrollView(.vertical, showsIndicators: false) {
                    LazyVGrid(columns: relicColumns, spacing: isCompact ? 8 : 12) {
                        ForEach(NationalScenarios.allRelics) { relic in
                            let owned = vm.progressSnapshot.collectedRelicIds.contains(relic.id)
                            let isSel = selectedRelic.id == relic.id
                            Button {
                                selectedRelic = relic
                                vm.audio.play(.uiTap, volumeScale: 0.6)
                            } label: {
                                VStack(spacing: 5) {
                                    ZStack {
                                        Image(relic.imageAssetName)
                                            .resizable()
                                            .scaledToFill()
                                            .frame(height: tileArtH)
                                            .clipped()
                                            .opacity(owned ? 1.0 : 0.35)
                                            .saturation(owned ? 1.0 : 0.15)
                                        if !owned {
                                            Image(systemName: "lock.fill")
                                                .font(.system(size: 18))
                                                .foregroundStyle(NoirTheme.gold.opacity(0.85))
                                        }
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                                    Text(owned ? relic.title : "미발견 #\(relic.order)")
                                        .font(.system(size: 10.5, weight: .bold))
                                        .foregroundStyle(owned ? .white : NoirTheme.mutedText)
                                        .lineLimit(1)
                                }
                                .padding(7)
                                .noirCard(
                                    border: isSel ? NoirTheme.gold : (owned ? NoirTheme.teal.opacity(0.55) : NoirTheme.border.opacity(0.4)),
                                    fill: NoirTheme.slate,
                                    radius: 12
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack(spacing: 10) {
                    Image(systemName: "sparkles").foregroundStyle(NoirTheme.gold)
                    Text(collected >= 6 ? "트루 엔딩 해금! 전국 4막 유물 정복 \(collected)/\(NationalScenarios.allRelics.count)" : "1막 진실 에필로그까지 남은 유물 \(6 - collected)개 (전국 \(collected)/\(NationalScenarios.allRelics.count))")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundStyle(NoirTheme.paperText)
                    GeometryReader { bar in
                        let ratio: CGFloat = collected >= 6
                            ? min(1.0, CGFloat(collected) / CGFloat(max(1, NationalScenarios.allRelics.count)))
                            : min(1.0, CGFloat(collected) / 6.0)
                        ZStack(alignment: .leading) {
                            Capsule().fill(Color.white.opacity(0.12))
                            Capsule()
                                .fill(LinearGradient(colors: [NoirTheme.teal, NoirTheme.gold], startPoint: .leading, endPoint: .trailing))
                                .frame(width: bar.size.width * ratio)
                        }
                    }
                    .frame(height: 8)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .noirCard(border: NoirTheme.gold.opacity(0.35), fill: NoirTheme.slate, radius: 12)
            }
            .frame(maxWidth: .infinity)

            let owned = vm.progressSnapshot.collectedRelicIds.contains(selectedRelic.id)
            VStack(alignment: .leading, spacing: 10) {
                Image(selectedRelic.imageAssetName)
                    .resizable()
                    .scaledToFill()
                    .frame(height: inspArtH)
                    .clipped()
                    .opacity(owned ? 1.0 : 0.42)
                    .saturation(owned ? 1.0 : 0.2)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(NoirTheme.gold.opacity(0.45), lineWidth: 1))

                VStack(alignment: .leading, spacing: 2) {
                    Text(selectedRelic.title).font(.system(size: 15, weight: .black)).foregroundStyle(.white)
                    Text(selectedRelic.subtitle).font(.system(size: 11, weight: .semibold)).foregroundStyle(NoirTheme.gold)
                }

                if owned {
                    noteBox(title: "경찰 수사 메모", text: selectedRelic.policeNote, color: NoirTheme.sirenBlue)
                    noteBox(title: "도둑의 수첩", text: selectedRelic.thiefNote, color: NoirTheme.amber)
                } else {
                    noteBox(title: "Q의 단서", text: selectedRelic.qClue, color: NoirTheme.teal)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(width: isCompact ? 255 : 292)
            .noirCard(border: NoirTheme.gold.opacity(0.35), fill: NoirTheme.slate, radius: 14)
        }
        .padding(.horizontal, 22)
        .padding(.bottom, 16)
    }

    private func medalsAndStampsTabView() -> some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                Text("수사 · 탈출 훈장 (\(vm.progressSnapshot.earnedMedalIds.count)/\(NationalScenarios.allMedals.count))")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(NoirTheme.gold)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(NationalScenarios.allMedals, id: \.id) { medal in
                        let earned = vm.progressSnapshot.earnedMedalIds.contains(medal.id)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: medal.iconSymbol)
                                    .foregroundStyle(earned ? NoirTheme.color(hex: medal.colorHex) : NoirTheme.mutedText)
                                Spacer()
                                if earned { Image(systemName: "checkmark.seal.fill").foregroundStyle(NoirTheme.teal).font(.system(size: 12)) }
                            }
                            Text(medal.title).font(.system(size: 11.5, weight: .black)).foregroundStyle(earned ? .white : NoirTheme.mutedText)
                            Text(medal.conditionText).font(.system(size: 9.5)).foregroundStyle(NoirTheme.mutedText).lineLimit(2)
                        }
                        .padding(10)
                        .noirCard(border: earned ? NoirTheme.color(hex: medal.colorHex).opacity(0.75) : NoirTheme.border.opacity(0.35), fill: NoirTheme.slate, radius: 10)
                    }
                }

                Text("전국 명물 도장 (\(vm.progressSnapshot.collectedStampIds.count)/\(NationalScenarios.allStamps.count))")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(NoirTheme.teal)

                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                    ForEach(NationalScenarios.allStamps, id: \.id) { stamp in
                        let got = vm.progressSnapshot.collectedStampIds.contains(stamp.id)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Image(systemName: stamp.iconSymbol).foregroundStyle(got ? NoirTheme.amber : NoirTheme.mutedText)
                                Text(stamp.districtName).font(.system(size: 9.5, weight: .bold)).foregroundStyle(NoirTheme.mutedText)
                            }
                            Text(stamp.title).font(.system(size: 11.5, weight: .black)).foregroundStyle(got ? .white : NoirTheme.mutedText)
                            Text(stamp.flavorText).font(.system(size: 9.5)).foregroundStyle(NoirTheme.mutedText).lineLimit(2)
                        }
                        .padding(10)
                        .noirCard(border: got ? NoirTheme.amber.opacity(0.75) : NoirTheme.border.opacity(0.35), fill: NoirTheme.slate, radius: 10)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 18)
        }
    }

    private func isProvinceCleared(_ provinceId: String) -> Bool {
        guard let prov = NationalScenarios.provinces.first(where: { $0.id == provinceId }) else { return false }
        return prov.chapters.contains { ch in
            vm.progressSnapshot.clearedPoliceChapterIds.contains(ch.id) ||
            vm.progressSnapshot.clearedThiefChapterIds.contains(ch.id)
        }
    }

    private func storyDossierTabView() -> some View {
        let pRank = vm.progressSnapshot.policeCareerRank
        let tTier = vm.progressSnapshot.thiefBountyTier
        return ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 14) {
                // Dual Career Cards (경찰 인사기록 | 전국 수배 수첩)
                HStack(spacing: 12) {
                    HStack(spacing: 12) {
                        Image("portrait_taesu")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(NoirTheme.color(hex: pRank.colorHex), lineWidth: 2))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("한태수 인사기록 카드")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundStyle(NoirTheme.sirenBlue)
                            HStack(spacing: 6) {
                                Text(pRank.koreanLabel)
                                    .font(.system(size: 17, weight: .black))
                                    .foregroundStyle(.white)
                                NoirStampBadge(text: "경찰 클리어 \(vm.progressSnapshot.clearedPoliceChapterIds.count)/\(NationalScenarios.allChapters.count)", color: NoirTheme.sirenBlue)
                            }
                            Text(pRank.badgeSubtitle)
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .noirCard(border: NoirTheme.sirenBlue.opacity(0.55), fill: NoirTheme.slate, radius: 13)

                    HStack(spacing: 12) {
                        Image("portrait_donggu_smirk")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 54, height: 54)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(NoirTheme.color(hex: tTier.colorHex), lineWidth: 2))
                        VStack(alignment: .leading, spacing: 3) {
                            Text("전국 수배 수첩")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundStyle(NoirTheme.amber)
                            HStack(spacing: 6) {
                                Text(tTier.bountyText)
                                    .font(.system(size: 17, weight: .black))
                                    .foregroundStyle(NoirTheme.gold)
                                NoirStampBadge(text: "도둑 클리어 \(vm.progressSnapshot.clearedThiefChapterIds.count)/\(NationalScenarios.allChapters.count)", color: NoirTheme.amber)
                            }
                            Text("\(tTier.koreanLabel) · \(tTier.tagline)")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(NoirTheme.mutedText)
                                .lineLimit(1)
                        }
                        Spacer()
                    }
                    .padding(12)
                    .noirCard(border: NoirTheme.amber.opacity(0.55), fill: NoirTheme.slate, radius: 13)
                }

                // 18-Region Dual-Perspective Episode Dossiers
                Text("전국 4막 18부작 양면 시점 사건 기록 (형사 한태수 vs 도둑의 사연)")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(NoirTheme.gold)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(StoryCatalog.allEpisodeDossiers) { dossier in
                        let cleared = isProvinceCleared(dossier.provinceId)
                        let provKo = StoryCatalog.provinceDisplayName(for: dossier.provinceId)
                        let act = StoryCatalog.storyAct(for: dossier.provinceId)
                        let actColor = NoirTheme.color(hex: act.colorHex)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 8) {
                                Image(cleared ? dossier.suspectSpeaker.portraitAssetName : "portrait_q")
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 34, height: 34)
                                    .clipShape(Circle())
                                    .overlay(Circle().strokeBorder(cleared ? NoirTheme.color(hex: dossier.suspectSpeaker.badgeColorHex) : NoirTheme.mutedText.opacity(0.6), lineWidth: 1.5))
                                    .saturation(cleared ? 1.0 : 0.2)
                                VStack(alignment: .leading, spacing: 1) {
                                    HStack(spacing: 4) {
                                        Text(act.shortTitle)
                                            .font(.system(size: 8.5, weight: .black))
                                            .foregroundStyle(actColor)
                                            .padding(.horizontal, 5)
                                            .padding(.vertical, 1.5)
                                            .background(Capsule().fill(actColor.opacity(0.18)))
                                        Text("\(dossier.episodeCode) · \(cleared ? dossier.suspectName : "???")")
                                            .font(.system(size: 9.5, weight: .heavy, design: .monospaced))
                                            .foregroundStyle(cleared ? NoirTheme.amber : NoirTheme.mutedText)
                                            .lineLimit(1)
                                    }
                                    Text(dossier.title)
                                        .font(.system(size: 11.5, weight: .black))
                                        .foregroundStyle(.white)
                                        .lineLimit(1)
                                }
                                Spacer()
                                if !cleared {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 10))
                                        .foregroundStyle(NoirTheme.mutedText)
                                }
                            }
                            if cleared {
                                Text(dossier.keyQuote)
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(NoirTheme.gold)
                                    .lineLimit(2)
                                Text("형사: \(dossier.policePerspectiveSummary)")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NoirTheme.sirenBlue.opacity(0.95))
                                    .lineLimit(2)
                                Text("도둑: \(dossier.thiefPerspectiveSummary)")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NoirTheme.paperText.opacity(0.9))
                                    .lineLimit(2)
                                Text("반전: \(dossier.twistSummary)")
                                    .font(.system(size: 9.2, weight: .semibold))
                                    .foregroundStyle(NoirTheme.crimson.opacity(0.92))
                                    .lineLimit(2)
                            } else {
                                Text(dossier.lifeStageNote)
                                    .font(.system(size: 9.8, weight: .bold))
                                    .foregroundStyle(NoirTheme.teal.opacity(0.9))
                                    .lineLimit(1)
                                Text(dossier.tagline)
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NoirTheme.paperText.opacity(0.72))
                                    .lineLimit(2)
                                Text("🔒 \(provKo) 1개 구역 이상 클리어 시 핵심 반전 해금")
                                    .font(.system(size: 9.2, weight: .semibold))
                                    .foregroundStyle(NoirTheme.mutedText)
                                    .lineLimit(2)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .noirCard(border: cleared ? NoirTheme.gold.opacity(0.45) : NoirTheme.border.opacity(0.55), fill: NoirTheme.slate, radius: 11)
                    }
                }

                // 15 Foreshadowing Threads (spoiler-safe until setup/payoff regions cleared!)
                Text("Q의 복선 회수표 (\(StoryCatalog.allForeshadowThreads.count)선)")
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(NoirTheme.teal)

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(StoryCatalog.allForeshadowThreads) { thread in
                        let fromKo = StoryCatalog.provinceDisplayName(for: thread.fromProvinceId)
                        let toKo = StoryCatalog.provinceDisplayName(for: thread.toProvinceId)
                        let fromCleared = isProvinceCleared(thread.fromProvinceId)
                        let toCleared = isProvinceCleared(thread.toProvinceId)
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                NoirStampBadge(text: "\(fromKo) → \(toKo)", color: (fromCleared && toCleared) ? NoirTheme.teal : NoirTheme.mutedText)
                                Spacer()
                                if !(fromCleared && toCleared) {
                                    Image(systemName: "lock.fill")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(NoirTheme.mutedText)
                                }
                            }
                            if fromCleared {
                                Text(thread.clueTitle)
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundStyle(.white)
                                    .lineLimit(1)
                                Text("복선: \(thread.setupDetail)")
                                    .font(.system(size: 9.5))
                                    .foregroundStyle(NoirTheme.mutedText)
                                    .lineLimit(2)
                                if toCleared {
                                    Text("회수: \(thread.payoffDetail)")
                                        .font(.system(size: 9.5, weight: .semibold))
                                        .foregroundStyle(NoirTheme.paperText)
                                        .lineLimit(2)
                                } else {
                                    Text("🔒 \(toKo) 클리어 시 회수 확인")
                                        .font(.system(size: 9.3, weight: .semibold))
                                        .foregroundStyle(NoirTheme.mutedText)
                                        .lineLimit(1)
                                }
                            } else {
                                Text("봉인된 단서")
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundStyle(NoirTheme.mutedText)
                                Text("🔒 \(fromKo) 클리어 시 단서 기록 해금")
                                    .font(.system(size: 9.4, weight: .semibold))
                                    .foregroundStyle(NoirTheme.mutedText)
                                    .lineLimit(2)
                            }
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .noirCard(border: (fromCleared && toCleared) ? NoirTheme.teal.opacity(0.55) : NoirTheme.border.opacity(0.45), fill: NoirTheme.slate, radius: 10)
                    }
                }
            }
            .padding(.horizontal, 22)
            .padding(.bottom, 18)
        }
    }

    private func noteBox(title: String, text: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.system(size: 10, weight: .heavy, design: .monospaced)).foregroundStyle(color)
            Text(text).font(.system(size: 11.2, weight: .medium)).foregroundStyle(NoirTheme.paperText).lineLimit(4)
        }
        .padding(8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 8).fill(NoirTheme.panel))
    }
}
