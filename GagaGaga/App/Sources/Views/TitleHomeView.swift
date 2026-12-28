import SwiftUI
import GagaCore

struct TitleHomeView: View {
    @ObservedObject var vm: GameViewModel
    @State private var kenBurnsExpanded: Bool = false
    @State private var sirenPulse: Bool = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // Full-bleed living K-Noir background art with subtle Ken Burns drift
                Image("cutscene_daegu_finale")
                    .resizable()
                    .scaledToFill()
                    .scaleEffect(kenBurnsExpanded ? 1.075 : 1.0)
                    .offset(x: kenBurnsExpanded ? -14 : 10, y: kenBurnsExpanded ? -6 : 6)
                    .frame(width: geo.size.width, height: geo.size.height)
                    .clipped()
                    .opacity(0.50)
                    .overlay(
                        LinearGradient(
                            colors: [
                                NoirTheme.abyss.opacity(0.92),
                                NoirTheme.abyss.opacity(0.48),
                                NoirTheme.abyss.opacity(0.88)
                            ],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .overlay(
                        LinearGradient(
                            colors: [.clear, NoirTheme.abyss.opacity(0.92)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )

                // Alternating crimson & siren-blue atmospheric police wash
                HStack {
                    RadialGradient(
                        colors: [NoirTheme.crimson.opacity(sirenPulse ? 0.30 : 0.14), .clear],
                        center: .topLeading, startRadius: 20, endRadius: 380
                    )
                    Spacer()
                    RadialGradient(
                        colors: [NoirTheme.sirenBlue.opacity(sirenPulse ? 0.15 : 0.32), .clear],
                        center: .bottomTrailing, startRadius: 20, endRadius: 380
                    )
                }
                .allowsHitTesting(false)

                // Diagonal K-Noir animated rain streaks
                TimelineView(.animation(minimumInterval: 1.0 / 30.0)) { timeline in
                    let t = timeline.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, size in
                        let dropCount = 38
                        for i in 0..<dropCount {
                            let seed = Double(i) * 1.6180339
                            let speed = 360.0 + (seed.truncatingRemainder(dividingBy: 1.0)) * 260.0
                            let yBase = (t * speed + Double(i) * 97.0).truncatingRemainder(dividingBy: Double(size.height + 80)) - 40
                            let xBase = (Double(i) * 43.0 + yBase * 0.22).truncatingRemainder(dividingBy: Double(size.width + 80)) - 40
                            let len = 18.0 + (Double(i % 4) * 7.0)
                            var p = Path()
                            p.move(to: CGPoint(x: xBase, y: yBase))
                            p.addLine(to: CGPoint(x: xBase - len * 0.28, y: yBase + len))
                            let alpha = 0.08 + Double(i % 3) * 0.05
                            ctx.stroke(p, with: .color(Color(red: 0.72, green: 0.86, blue: 1.0).opacity(alpha)), lineWidth: 1.1)
                        }
                    }
                }
                .allowsHitTesting(false)

                HStack(spacing: 24) {
                    // LEFT COLUMN — Branding, Quote Hook & Portrait Strip
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 8) {
                            NoirStampBadge(text: "EP.01 DAEGU", color: NoirTheme.amber)
                            NoirStampBadge(text: "ZERO ADS · 0% P2W", color: NoirTheme.teal)
                            if vm.progressSnapshot.isFullGameUnlocked {
                                NoirStampBadge(text: "FULL EDITION", color: NoirTheme.gold)
                            }
                        }

                        VStack(alignment: .leading, spacing: 4) {
                            Text("가가 가가?")
                                .font(.system(size: min(56, geo.size.height * 0.145), weight: .black, design: .rounded))
                                .foregroundStyle(
                                    LinearGradient(
                                        colors: [.white, NoirTheme.inkPaper],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                                .shadow(color: NoirTheme.crimson.opacity(0.45), radius: 14, x: 0, y: 4)

                            Text("“형사님, 피해자와 아는 사이십니까?”  —  “아니요. 저기 담 넘는 놈이요.”")
                                .font(.system(size: 12.5, weight: .semibold))
                                .foregroundStyle(NoirTheme.amber)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)

                            Text("실시간 택시 블러핑 · 경광등 양방향 포위 · 은색 새 보물찾기")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(NoirTheme.mutedText)
                        }

                        // Character portrait ribbon
                        HStack(spacing: -8) {
                            ForEach(["portrait_taesu", "portrait_donggu", "portrait_okbun", "portrait_q", "portrait_haejin"], id: \.self) { asset in
                                Image(asset)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 44, height: 44)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(NoirTheme.abyss, lineWidth: 2))
                                    .overlay(Circle().stroke(NoirTheme.amber.opacity(0.5), lineWidth: 0.8))
                                    .shadow(color: .black.opacity(0.5), radius: 6, y: 2)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text("전국 \(NationalScenarios.provinces.count)개 광역·도·도서 · 총 \(NationalScenarios.allChapters.count)구역")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(NoirTheme.paperText)
                                Text("수집한 유물 \(vm.progressSnapshot.collectedRelicIds.count)/\(NationalScenarios.allRelics.count) · 클리어 \(vm.progressSnapshot.clearedDistrictCount)/\(NationalScenarios.allChapters.count)")
                                    .font(.system(size: 10, weight: .medium, design: .monospaced))
                                    .foregroundStyle(NoirTheme.sirenBlue)
                                HStack(spacing: 5) {
                                    NoirStampBadge(text: "형사 \(vm.progressSnapshot.policeCareerRank.koreanLabel)", color: NoirTheme.color(hex: vm.progressSnapshot.policeCareerRank.colorHex))
                                    NoirStampBadge(text: "수배 \(vm.progressSnapshot.thiefBountyTier.bountyText)", color: NoirTheme.color(hex: vm.progressSnapshot.thiefBountyTier.colorHex))
                                }
                            }
                            .padding(.leading, 18)
                        }
                        .padding(.top, 4)

                        Spacer(minLength: 0)

                        // Bottom bar: Difficulty & Settings
                        HStack(spacing: 10) {
                            ForEach(Difficulty.allCases, id: \.self) { diff in
                                Button {
                                    vm.selectedDifficulty = diff
                                    vm.audio.play(.uiTap, volumeScale: 0.6)
                                } label: {
                                    Text(diff.displayName)
                                        .font(.system(size: 11.5, weight: .heavy))
                                        .foregroundStyle(vm.selectedDifficulty == diff ? NoirTheme.abyss : NoirTheme.paperText)
                                        .padding(.horizontal, 11)
                                        .padding(.vertical, 6)
                                        .background(
                                            Capsule().fill(vm.selectedDifficulty == diff ? NoirTheme.sirenBlue : NoirTheme.panel.opacity(0.85))
                                        )
                                        .overlay(Capsule().strokeBorder(NoirTheme.border.opacity(0.6), lineWidth: 1))
                                }
                            }

                            Spacer()

                            Button {
                                vm.showSettingsSheet = true
                                vm.audio.play(.uiTap)
                            } label: {
                                Label("설정", systemImage: "slider.horizontal.3")
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(NoirTheme.paperText)
                                    .padding(.horizontal, 11)
                                    .padding(.vertical, 6)
                                    .noirCard(radius: 99)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // RIGHT COLUMN — Primary Commercial Action Deck
                    VStack(spacing: 10) {
                        Button {
                            vm.audio.play(.uiConfirm)
                            vm.startCampaignChapter(DaeguScenarios.ch01Junggu, role: .police)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 18, weight: .black))
                                    .frame(width: 30)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("중구 사건 바로 출동")
                                        .font(.system(size: 15.5, weight: .black))
                                    Text(vm.progressSnapshot.isFullGameUnlocked ? "경찰 / 도둑 즉시 플레이" : "무료 체험 · 경찰 시점 + 유물 1호")
                                        .font(.system(size: 10.5, weight: .semibold))
                                        .opacity(0.82)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 13, weight: .bold))
                            }
                            .foregroundStyle(NoirTheme.abyss)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(LinearGradient(colors: [NoirTheme.gold, NoirTheme.amber], startPoint: .topLeading, endPoint: .bottomTrailing))
                                    .shadow(color: NoirTheme.amber.opacity(0.45), radius: 12, y: 4)
                            )
                        }

                        menuTile(
                            title: "전국 사건 캠페인",
                            subtitle: "8대 광역·자치시 + 전국 10개 도·도서",
                            icon: "map.fill",
                            accent: NoirTheme.sirenBlue,
                            badge: "\(vm.progressSnapshot.clearedDistrictCount)/\(NationalScenarios.allChapters.count)"
                        ) {
                            vm.route = .campaign
                            vm.audio.play(.uiTap)
                        }

                        menuTile(
                            title: "3분 보물 레이드",
                            subtitle: "수수께끼 · 핫/콜드 레이더 · 타임어택",
                            icon: "sparkles.rectangle.stack.fill",
                            accent: NoirTheme.gold,
                            badge: vm.progressSnapshot.isFullGameUnlocked ? "RAID" : "본편"
                        ) {
                            vm.startTreasureRaid(DaeguScenarios.ch03Suseong)
                        }

                        menuTile(
                            title: "은색 새 유물 보관함",
                            subtitle: vm.progressSnapshot.isTrueEndingUnlocked ? "트루 엔딩 해금 · 훈장 \(NationalScenarios.allMedals.count) · 도장 \(NationalScenarios.allStamps.count)" : "6개 수집 시 Q 트루 엔딩 공개",
                            icon: "archivebox.fill",
                            accent: NoirTheme.teal,
                            badge: "\(vm.progressSnapshot.collectedRelicIds.count)/\(NationalScenarios.allRelics.count)"
                        ) {
                            vm.route = .vault
                            vm.audio.play(.uiTap)
                        }

                        if !vm.progressSnapshot.isFullGameUnlocked {
                            Button {
                                vm.showPaywall = true
                                vm.audio.play(.uiTap)
                            } label: {
                                HStack(spacing: 8) {
                                    Image(systemName: "crown.fill")
                                        .foregroundStyle(NoirTheme.gold)
                                    Text("본편 일시불 해금 · \(vm.store.displayPriceText)")
                                        .font(.system(size: 12.5, weight: .black))
                                        .foregroundStyle(NoirTheme.gold)
                                    Spacer()
                                    Text("광고 없음")
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(NoirTheme.mutedText)
                                }
                                .padding(.horizontal, 14)
                                .padding(.vertical, 9)
                                .noirCard(border: NoirTheme.gold.opacity(0.65), fill: NoirTheme.panel.opacity(0.92), radius: 12)
                            }
                        } else {
                            menuTile(
                                title: "자유 대결 (샌드박스)",
                                subtitle: "원하는 구역 · 경찰/도둑 자유 선택",
                                icon: "arrow.triangle.2.circlepath.circle.fill",
                                accent: NoirTheme.magentaClue,
                                badge: "OPEN"
                            ) {
                                vm.route = .campaign
                                vm.audio.play(.uiTap)
                            }
                        }
                    }
                    .frame(width: min(310, geo.size.width * 0.37))
                }
                .padding(.horizontal, 28)
                .padding(.vertical, 20)
            }
            .onAppear {
                withAnimation(.easeInOut(duration: 14).repeatForever(autoreverses: true)) {
                    kenBurnsExpanded = true
                }
                withAnimation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true)) {
                    sirenPulse = true
                }
            }
        }
    }

    private func menuTile(title: String, subtitle: String, icon: String, accent: Color, badge: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8).fill(accent.opacity(0.16)))
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(NoirTheme.paperText)
                    Text(subtitle)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(NoirTheme.mutedText)
                        .lineLimit(1)
                }
                Spacer()
                NoirStampBadge(text: badge, color: accent)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .noirCard(border: accent.opacity(0.35), radius: 12)
        }
    }
}
