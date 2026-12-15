import SwiftUI
import UIKit
import BOKKICore
import BOKKIPixelRenderer

/// Device-Differentiated 16-Bit Pixel Noir Title Screen:
/// - iPhone Portrait:  Focused vertical thumb stack
/// - iPhone Landscape: Clean 2-column horizontal layout fitting 393pt height with zero clipping
/// - iPad Wide/Land:   2-Column Tabletop Desk (Left: Brand + Continue + Actions / Right: Daegu GIS Briefing Board)
public struct HomeView: View {
    @Bindable public var vm: GameSessionViewModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulseBeacon: Bool = false

    public var body: some View {
        let pal = vm.resolvedPalette
        GeometryReader { geo in
            let isPad = UIDevice.current.userInterfaceIdiom == .pad
            let isLandscape = geo.size.width > geo.size.height
            let isPadTabletop = isPad && geo.size.width >= 820
            let isPhoneLandscape = !isPad && isLandscape
            let isCompact = geo.size.height < 720

            VStack(spacing: 0) {
                topUtilityBar
                    .padding(.horizontal, 18)
                    .padding(.top, isPhoneLandscape ? 6 : 10)

                if isPadTabletop {
                    // iPad 2-Column Tabletop War Room Entry!
                    Spacer(minLength: 16)
                    HStack(alignment: .center, spacing: 26) {
                        VStack(spacing: 16) {
                            titleEmblem(compact: false, palette: pal)
                            mainMenuButtons(palette: pal)
                        }
                        .frame(maxWidth: 440)

                        iPadTacticalBoardPreview(palette: pal)
                            .frame(maxWidth: 560)
                    }
                    .padding(.horizontal, 30)
                    Spacer(minLength: 16)
                } else if isPhoneLandscape {
                    // iPhone Landscape Clean 2-Column Split (fits 393pt height cleanly!)
                    HStack(alignment: .center, spacing: 16) {
                        titleEmblem(compact: true, palette: pal)
                            .frame(maxWidth: 330)

                        ScrollView(showsIndicators: false) {
                            mainMenuButtons(palette: pal)
                                .padding(.vertical, 6)
                        }
                        .frame(maxWidth: 400)
                    }
                    .padding(.horizontal, 18)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // iPhone Portrait & iPad Portrait Vertical Stack
                    Spacer(minLength: isCompact ? 8 : 18)
                    VStack(spacing: isPad ? 22 : (isCompact ? 12 : 18)) {
                        titleEmblem(compact: isCompact, palette: pal)
                        mainMenuButtons(palette: pal)
                    }
                    .padding(.horizontal, 20)
                    .frame(maxWidth: 490)
                    Spacer(minLength: isCompact ? 8 : 18)
                }

                if !isPhoneLandscape {
                    footerStatusStrip
                        .padding(.bottom, 14)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                ZStack {
                    Color(hex: pal.bgTintHex)
                    if let gisImg = PixelSpriteStore.shared.fullImage(.daeguRealGIS) {
                        Image(uiImage: gisImg)
                            .interpolation(.none)
                            .resizable()
                            .scaledToFill()
                            .opacity(isPadTabletop ? 0.16 : 0.26)
                    }
                    LinearGradient(
                        colors: [
                            Color(hex: pal.bgTintHex).opacity(0.84),
                            Color(hex: pal.bgTintHex).opacity(0.45),
                            Color(hex: pal.bgTintHex).opacity(0.94)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                }
                .ignoresSafeArea()
            }
            .alert(
                L10n.text("진행 중인 대국이 있습니다", "Active Match in Progress", in: vm.language),
                isPresented: $vm.showOverwriteConfirm
            ) {
                Button(L10n.text("이어하기", "Resume Saved", in: vm.language)) {
                    vm.cancelOverwritePrompt()
                    vm.resumeActiveSavedMatch()
                }
                Button(L10n.text("덮어쓰고 새 대국", "Start New (Overwrite)", in: vm.language), role: .destructive) {
                    vm.confirmOverwriteAndStart()
                }
                Button(L10n.text("취소", "Cancel", in: vm.language), role: .cancel) {
                    vm.cancelOverwritePrompt()
                }
            } message: {
                Text(L10n.text(
                    "새 대국을 시작하면 저장된 진행 대국이 종료 처리됩니다. 계속할까요?",
                    "Starting a new match will replace your saved active match. Continue?",
                    in: vm.language
                ))
            }
            .onAppear {
                if !reduceMotion {
                    withAnimation(.easeInOut(duration: 1.4).repeatForever(autoreverses: true)) {
                        pulseBeacon = true
                    }
                }
            }
        }
    }

    // MARK: - iPad Exclusive Right-Side Tactical Briefing Map Card

    private func iPadTacticalBoardPreview(palette: NoirResolvedPalette) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(L10n.text("대구 광역철도 작전 상황판", "DAEGU METRO TACTICAL BRIEFING", in: vm.language))
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(hex: palette.taxiHex))
                Spacer()
                Text("100 STATIONS · 3 LINES + SINCHEON")
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(NoirColor.inkSecondary)
            }

            ZStack(alignment: .bottomLeading) {
                if let mapImg = PixelSpriteStore.shared.fullImage(.daeguMapPreview) ?? PixelSpriteStore.shared.fullImage(.daeguRealGIS) {
                    Image(uiImage: mapImg)
                        .interpolation(.none)
                        .resizable()
                        .scaledToFit()
                        .frame(maxWidth: .infinity, maxHeight: 380)
                        .background(Color(hex: palette.bgTintHex))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(NoirColor.borderBright, lineWidth: 1.5))
                }

                HStack(spacing: 8) {
                    badgePill(L10n.text("1·2·3호선 + 신천대로", "Lines 1·2·3 + Corridor", in: vm.language), color: Color(hex: palette.corridorHex))
                    badgePill(L10n.text("6단계 무료 AI", "6 Free AI Tiers", in: vm.language), color: Color(hex: palette.taxiHex))
                    badgePill(L10n.text("24턴 추격 · 5회 목격", "24 Turns · 5 Sightings", in: vm.language), color: Color(hex: palette.alertHex))
                }
                .padding(10)
            }

            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(L10n.text("iPad 테이블 워룸 최적화", "iPad Tabletop War Room", in: vm.language))
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(NoirColor.inkPrimary)
                    Text(L10n.text(
                        "가로에서는 초대형 지도와 24턴 기록표를 동시에, 세로에서는 풀폭 1:1 지도와 하단 2열 작전 독으로 플레이합니다.",
                        "Play with full map + 24-turn log side-by-side in Landscape, or full-width 1:1 map + 2-column deck in Portrait.",
                        in: vm.language
                    ))
                    .font(.system(size: 11))
                    .foregroundStyle(NoirColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(10)
            .noirCard(border: NoirColor.border, background: NoirColor.bgCard.opacity(0.9))
        }
        .padding(16)
        .noirCard(border: NoirColor.borderBright, background: NoirColor.bgPanel.opacity(0.9))
    }

    private func badgePill(_ text: String, color: Color) -> some View {
        Text(text)
            .font(.system(size: 10, weight: .black, design: .monospaced))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .padding(.vertical, 4)
            .background(NoirColor.bgDeep.opacity(0.88))
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(color, lineWidth: 1.2))
            .clipShape(RoundedRectangle(cornerRadius: 4))
    }

    private var topUtilityBar: some View {
        HStack {
            Text("v1.0 · STAGE 1")
                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                .foregroundStyle(NoirColor.taxi)
                .padding(.horizontal, 9)
                .padding(.vertical, 6)
                .noirCard(border: NoirColor.border, background: NoirColor.bgPanel.opacity(0.88))

            Spacer()

            Button {
                vm.openHowToPlay()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "questionmark.circle.fill")
                    Text(L10n.text("게임 방법", "How to Play", in: vm.language))
                }
                .font(.system(size: 11.5, weight: .black))
                .foregroundStyle(NoirColor.accentGold)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .noirCard(border: NoirColor.accentGold.opacity(0.8), background: NoirColor.bgCard.opacity(0.92))
            }
            .accessibilityLabel(L10n.text("30초 게임 방법 열기", "Open 30-second How to Play guide", in: vm.language))

            Button {
                vm.toggleLanguage()
            } label: {
                Text(vm.language.displayBadge)
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(NoirColor.inkPrimary)
                    .padding(.horizontal, 11)
                    .padding(.vertical, 7)
                    .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard.opacity(0.92))
            }
            .accessibilityLabel(L10n.text("언어 전환", "Switch Language", in: vm.language))

            Button {
                vm.showAudioSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(NoirColor.taxiLight)
                    .padding(9)
                    .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard.opacity(0.92))
            }
            .accessibilityLabel(L10n.text("사운드 및 설정", "Sound & Settings", in: vm.language))
        }
    }

    private func titleEmblem(compact: Bool, palette: NoirResolvedPalette) -> some View {
        VStack(spacing: compact ? 8 : 14) {
            HStack(spacing: 22) {
                VStack(spacing: 4) {
                    PixelSpriteView(.pawns, col: 0, row: 1, width: compact ? 32 : 44, height: compact ? 42 : 58)
                    Text(L10n.detectiveSquadName(vm.language))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.corridorHex))
                }

                ZStack {
                    Circle()
                        .stroke(Color(hex: palette.alertHex).opacity(pulseBeacon ? 0.85 : 0.35), lineWidth: 2)
                        .frame(width: compact ? 54 : 76, height: compact ? 54 : 76)
                        .scaleEffect((!reduceMotion && pulseBeacon) ? 1.12 : 0.96)

                    Circle()
                        .fill(NoirColor.bgPanel.opacity(0.92))
                        .frame(width: compact ? 46 : 64, height: compact ? 46 : 64)
                        .overlay(Circle().stroke(Color(hex: palette.taxiHex), lineWidth: 2))

                    Image(systemName: "tram.fill")
                        .font(.system(size: compact ? 20 : 28, weight: .black))
                        .foregroundStyle(Color(hex: palette.taxiHex))
                }

                VStack(spacing: 4) {
                    PixelSpriteView(.pawns, col: 7, row: 1, width: compact ? 32 : 44, height: compact ? 42 : 58)
                    Text(L10n.phantomName(vm.language))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                }
            }

            VStack(spacing: 5) {
                Text("BOKKI Train")
                    .font(.system(size: compact ? 28 : 40, weight: .black, design: .monospaced))
                    .tracking(1.5)
                    .foregroundStyle(NoirColor.inkPrimary)
                    .shadow(color: Color(hex: palette.taxiHex).opacity(0.45), radius: 10, y: 2)

                Text(L10n.text("대구 막차 추격전 · 16-BIT PIXEL NOIR", "DAEGU MIDNIGHT CHASE · 16-BIT PIXEL NOIR", in: vm.language))
                    .font(.system(size: compact ? 10.5 : 11.5, weight: .heavy, design: .monospaced))
                    .foregroundStyle(NoirColor.taxiLight)
                    .multilineTextAlignment(.center)

                Text(L10n.text(
                    "100개 대구 실명 역 위에서 벌어지는 불완전 정보 추리 보드게임",
                    "Hidden-movement deduction across 100 real Daegu metro stations",
                    in: vm.language
                ))
                .font(.system(size: compact ? 11 : 12.5, weight: .medium))
                .foregroundStyle(NoirColor.inkSecondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
            }
        }
        .padding(.vertical, compact ? 11 : 18)
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity)
        .noirCard(border: NoirColor.borderBright, background: NoirColor.bgPanel.opacity(0.86))
    }

    private func mainMenuButtons(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 11) {
            if let saveErr = vm.saveLoadError {
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.shield.fill")
                        .foregroundStyle(Color(hex: palette.legalHex))
                    Text(saveErr)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(NoirColor.inkPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .noirCard(border: Color(hex: palette.legalHex), background: NoirColor.bgPanel.opacity(0.95))
            }

            if let persistErr = vm.persistenceErrorMessage {
                HStack(spacing: 8) {
                    Image(systemName: "externaldrive.badge.exclamationmark")
                        .foregroundStyle(.white)
                    Text(persistErr)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 4)
                    if vm.canRetryPersistence {
                        Button(L10n.text("재시도", "Retry", in: vm.language)) {
                            vm.retryFailedPersistence()
                        }
                        .font(.system(size: 10.5, weight: .black))
                        .foregroundStyle(NoirColor.bgDeep)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .background(Color(hex: palette.taxiHex))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .noirCard(border: Color(hex: palette.alertHex), background: Color(hex: palette.alertHex).opacity(0.32))
            }

            if let fail = vm.startFailureMessage {
                Text(fail)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .noirCard(border: Color(hex: palette.alertHex), background: Color(hex: palette.alertHex).opacity(0.28))
            }

            if let save = vm.activeSavedMatch {
                continueMatchCard(save, palette: palette)
            }

            Button {
                vm.requestQuickStartClassic()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "play.fill")
                        .font(.system(size: 16, weight: .black))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(vm.activeSavedMatch == nil
                             ? L10n.text("시작하기", "START GAME", in: vm.language)
                             : L10n.text("새 대국 시작", "NEW CLASSIC MATCH", in: vm.language))
                            .font(.system(size: 16.5, weight: .black))
                        Text(L10n.text("클래식 대구 100역 바로 출동", "Jump into Classic Daegu 100-Station Chase", in: vm.language))
                            .font(.system(size: 11, weight: .semibold))
                            .opacity(0.86)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .black))
                }
                .foregroundStyle(NoirColor.bgDeep)
                .padding(.horizontal, 18)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity)
                .background(Color(hex: palette.taxiHex))
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(NoirColor.taxiLight, lineWidth: 1.5))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)

            Button {
                vm.openScenarioSelect()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "folder.fill")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(Color(hex: palette.corridorHex))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.text("시나리오 선택", "SELECT SCENARIO", in: vm.language))
                            .font(.system(size: 15.5, weight: .heavy))
                            .foregroundStyle(NoirColor.inkPrimary)
                        Text(L10n.text("사건 00~04 · 진영 · 6단계 무료 AI · 교대 순서", "Case 00–04 · Role, Free 6-Tier AI & Rules", in: vm.language))
                            .font(.system(size: 11))
                            .foregroundStyle(NoirColor.inkSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(hex: palette.corridorHex))
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .frame(maxWidth: .infinity)
                .noirCard(border: Color(hex: palette.corridorHex), background: NoirColor.bgCard.opacity(0.95))
            }
            .buttonStyle(.plain)

            Button {
                vm.openCafeTableSetup()
            } label: {
                HStack(spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.text("카페 원탁 · 로컬 2~6인", "CAFE TABLE · LOCAL 2–6P", in: vm.language))
                            .font(.system(size: 14.5, weight: .heavy))
                            .foregroundStyle(NoirColor.inkPrimary)
                        Text(L10n.text("한 기기 교대 플레이 · 180° 반전 · 400ms 비밀 커튼 · Watch 연동", "Pass-and-Play · 180° Flip · 400ms Privacy Curtain · Watch", in: vm.language))
                            .font(.system(size: 10.5))
                            .foregroundStyle(NoirColor.inkSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity)
                .noirCard(border: Color(hex: palette.shadowHex), background: NoirColor.bgCard.opacity(0.95))
            }
            .buttonStyle(.plain)

            Button {
                vm.startCase0Tutorial()
            } label: {
                HStack(spacing: 12) {
                    PixelSpriteView(.portraits, col: 1, row: 0, width: 32, height: 32)
                        .clipShape(RoundedRectangle(cornerRadius: 4))
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.text("튜토리얼 · 사건 0호 (처음이라면 여기서 시작!)", "TUTORIAL · CASE 0 (START HERE!)", in: vm.language))
                            .font(.system(size: 13.5, weight: .black))
                            .foregroundStyle(Color(hex: palette.legalHex))
                        Text(L10n.text("30초 규칙 안내 + 3턴 실습으로 반월당 괴도 K 직접 검거하기", "30s visual guide + 3-turn hands-on arrest around Banwoldang", in: vm.language))
                            .font(.system(size: 11))
                            .foregroundStyle(NoirColor.inkSecondary)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Color(hex: palette.legalHex))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgPanel.opacity(0.92))
            }
            .buttonStyle(.plain)
        }
    }

    private func continueMatchCard(_ save: LocalMatchSave, palette: NoirResolvedPalette) -> some View {
        let scenario = GameScenario(soloCase: save.scenario)
        let sideLabel = save.side == .detectives ? L10n.detectiveSquadName(vm.language) : L10n.phantomName(vm.language)
        let isMid2X = (save.state.pub.phase == .mrXDoubleMoveSecondStep)
        return HStack(spacing: 8) {
            Button {
                vm.resumeActiveSavedMatch()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "arrow.clockwise.circle.fill")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(NoirColor.bgDeep)
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 5) {
                            Text(L10n.text("이어하기", "CONTINUE", in: vm.language))
                                .font(.system(size: 16, weight: .black))
                                .foregroundStyle(NoirColor.bgDeep)
                            if isMid2X {
                                Text("⚡ 2X 2/2")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 5)
                                    .padding(.vertical, 1.5)
                                    .background(Color(hex: palette.alertHex))
                                    .clipShape(RoundedRectangle(cornerRadius: 3))
                            }
                        }
                        Text("\(scenario.caseCode) · \(sideLabel) · SLOT \(save.state.pub.slot)/\(save.state.pub.maxSlots) · Lv.\(save.difficultyRaw)")
                            .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(NoirColor.bgDeep.opacity(0.85))
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                    }
                    Spacer()
                    Image(systemName: "chevron.right")
                        .font(.system(size: 14, weight: .black))
                        .foregroundStyle(NoirColor.bgDeep)
                }
                .padding(.horizontal, 15)
                .padding(.vertical, 13)
                .frame(maxWidth: .infinity)
                .background(NoirColor.line2Green)
                .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.45), lineWidth: 1.2))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)

            Button {
                vm.discardActiveSavedMatch()
            } label: {
                Image(systemName: "trash.fill")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Color(hex: palette.alertHex))
                    .frame(width: 44, height: 54)
                    .noirCard(border: Color(hex: palette.alertHex).opacity(0.7), background: NoirColor.bgPanel.opacity(0.95))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("저장된 대국 폐기", "Discard Saved Match", in: vm.language))
        }
    }

    private var footerStatusStrip: some View {
        HStack(spacing: 8) {
            pill("ZERO-ADS")
            pill("0% P2W")
            pill("LV.1–6 FREE AI")
            pill("KO · EN")
        }
    }

    private func pill(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
            .foregroundStyle(NoirColor.inkSecondary)
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .noirCard(border: NoirColor.border, background: NoirColor.bgPanel.opacity(0.8))
    }
}
