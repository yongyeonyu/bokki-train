import SwiftUI
import BOKKICore
import BOKKIAI
import BOKKIPixelRenderer

/// Dedicated Scenario Selection & Operation Briefing Screen (Case 00 ~ Case 04).
public struct ScenarioSelectView: View {
    @Bindable public var vm: GameSessionViewModel

    public var body: some View {
        let pal = vm.resolvedPalette
        GeometryReader { geo in
            let isTwoColumn = geo.size.width >= 820

            VStack(spacing: 0) {
                topBar

                if isTwoColumn {
                    // iPad Wide / Landscape 2-Column Split: Left Dossier List + Right Sticky Config & Start!
                    HStack(spacing: 0) {
                        ScrollView {
                            VStack(alignment: .leading, spacing: 11) {
                                if let fail = vm.startFailureMessage {
                                    startErrorBanner(fail, palette: pal)
                                }
                                Text(L10n.text("사건 파일 선택 (SCENARIOS)", "SELECT CASE DOSSIER", in: vm.language))
                                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(Color(hex: pal.taxiHex))
                                VStack(spacing: 9) {
                                    scenarioList(pal)
                                }
                            }
                            .padding(16)
                        }
                        .frame(width: geo.size.width * 0.52)

                        Divider().overlay(NoirColor.borderBright)

                        VStack(spacing: 0) {
                            ScrollView {
                                VStack(alignment: .leading, spacing: 14) {
                                    selectedScenarioBriefingBox(palette: pal)
                                    if vm.selectedScenario.stage == nil {
                                        operationOptionsCard(palette: pal)
                                    }
                                }
                                .padding(16)
                            }
                            bottomStartDock(palette: pal)
                        }
                        .frame(maxWidth: .infinity)
                        .background(NoirColor.bgPanel.opacity(0.4))
                    }
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 14) {
                            if let fail = vm.startFailureMessage {
                                startErrorBanner(fail, palette: pal)
                            }

                            Text(L10n.text("사건 파일 선택 (SCENARIOS)", "SELECT CASE DOSSIER", in: vm.language))
                                .font(.system(size: 11.5, weight: .black, design: .monospaced))
                                .foregroundStyle(Color(hex: pal.taxiHex))

                            VStack(spacing: 9) {
                                scenarioList(pal)
                            }

                            if vm.selectedScenario.stage == nil {
                                operationOptionsCard(palette: pal)
                            }
                        }
                        .padding(14)
                        .frame(maxWidth: 740)
                        .frame(maxWidth: .infinity)
                    }

                    bottomStartDock(palette: pal)
                }
            }
            .background(Color(hex: pal.bgTintHex).ignoresSafeArea())
        }
        .task(id: "\(vm.humanSide.rawValue)-\(vm.difficulty.rawValue)-\(vm.turnOrder.rawValue)") {
            await vm.refreshCareerStats()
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
    }

    private func startErrorBanner(_ message: String, palette: NoirResolvedPalette) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.white)
            Text(message)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.white)
            Spacer()
        }
        .padding(10)
        .noirCard(border: Color(hex: palette.alertHex), background: Color(hex: palette.alertHex).opacity(0.3))
    }

    private func selectedScenarioBriefingBox(palette: NoirResolvedPalette) -> some View {
        let sc = vm.selectedScenario
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("\(sc.caseCode) · \(sc.specLine(in: vm.language))")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(hex: palette.taxiHex))
                Spacer()
            }
            Text(sc.title(in: vm.language))
                .font(.system(size: 17, weight: .black))
                .foregroundStyle(NoirColor.inkPrimary)
            Text(sc.summary(in: vm.language))
                .font(.system(size: 12))
                .foregroundStyle(NoirColor.inkSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)
    }

    private var topBar: some View {
        HStack {
            Button {
                vm.returnToHome()
            } label: {
                HStack(spacing: 5) {
                    Image(systemName: "chevron.left")
                    Text(L10n.text("타이틀", "Title", in: vm.language))
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(NoirColor.inkPrimary)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }

            Spacer()

            Text(L10n.text("시나리오 선택", "SCENARIO SELECT", in: vm.language))
                .font(.system(size: 15, weight: .black, design: .monospaced))
                .foregroundStyle(NoirColor.inkPrimary)

            Spacer()

            Button {
                vm.showAudioSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(NoirColor.taxiLight)
                    .padding(8)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .bottom) { Divider().overlay(NoirColor.borderBright) }
    }

    @ViewBuilder private func scenarioList(_ palette: NoirResolvedPalette) -> some View {
        Text(L10n.text("🗺️ 대구 5단계 캠페인", "🗺️ Daegu 5-Stage Campaign", in: vm.language))
            .font(.headline).foregroundStyle(NoirColor.inkPrimary)
        Text(L10n.text("수사대 · 표준 교대 · 저장 및 전적 기록 없음",
                       "Detectives · Fixed order · No saves or standings", in: vm.language))
            .font(.caption).foregroundStyle(NoirColor.inkSecondary)
        ForEach(GameScenario.campaign) { scenario in
            scenarioCard(scenario, palette: palette)
        }
        Text(L10n.text("클래식 · 실험실", "Classic · Lab", in: vm.language))
            .font(.headline).foregroundStyle(NoirColor.inkPrimary)
        ForEach(GameScenario.allCases.filter { $0.stage == nil }) { scenario in
            scenarioCard(scenario, palette: palette)
        }
    }

    private func scenarioCard(_ scenario: GameScenario, palette: NoirResolvedPalette) -> some View {
        let selected = vm.selectedScenario == scenario
        let accent: Color = scenario.isExperimental ? Color(hex: palette.shadowHex)
            : (scenario.isTutorial ? Color(hex: palette.legalHex) : Color(hex: palette.corridorHex))

        return Button {
            vm.selectScenario(scenario)
        } label: {
            HStack(alignment: .top, spacing: 11) {
                PixelSpriteView(.portraits, col: scenario.portraitCol, row: 0, width: 44, height: 44)
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? accent : NoirColor.border, lineWidth: 1.5))

                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 5) {
                        Text(scenario.isTutorial ? "STAGE 1 · CASE 00" : scenario.caseCode)
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundStyle(selected ? NoirColor.bgDeep : accent)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(selected ? accent : accent.opacity(0.18))
                            .clipShape(RoundedRectangle(cornerRadius: 3))

                        if scenario == .classicDaegu4D {
                            Text(L10n.text("추천 메인", "MAIN", in: vm.language))
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .foregroundStyle(NoirColor.bgDeep)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color(hex: palette.taxiHex))
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                        } else if scenario.isExperimental {
                            Text(L10n.text("실험 · 전적 제외", "LAB · UNRANKED", in: vm.language))
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .foregroundStyle(NoirColor.bgDeep)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(Color(hex: palette.shadowHex))
                                .clipShape(RoundedRectangle(cornerRadius: 3))
                        }

                        Spacer(minLength: 4)
                        Text(scenario.specLine(in: vm.language))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(NoirColor.inkSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Text(scenario.title(in: vm.language))
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(NoirColor.inkPrimary)
                        .multilineTextAlignment(.leading)

                    Text(scenario.summary(in: vm.language))
                        .font(.system(size: 11))
                        .foregroundStyle(NoirColor.inkSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)

                    // U1 Live CareerStats Strip per Scenario!
                    if scenario.stage == nil && !scenario.isExperimental {
                        careerStatsBadge(for: scenario, palette: palette)
                    }
                }
            }
            .padding(11)
            .frame(maxWidth: .infinity, alignment: .leading)
            .noirCard(
                border: selected ? accent : NoirColor.border,
                background: selected ? accent.opacity(0.14) : NoirColor.bgPanel
            )
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func careerStatsBadge(for scenario: GameScenario, palette: NoirResolvedPalette) -> some View {
        let stats = vm.careerStatsByScenario[scenario]
        let orderLabel = vm.turnOrder == .fixed1983
            ? L10n.text("표준", "Std", in: vm.language)
            : L10n.text("자유", "Free", in: vm.language)
        let sideLabel = vm.humanSide == .detectives
            ? L10n.text("수사대", "Det", in: vm.language)
            : L10n.phantomName(vm.language)

        if let st = stats, st.games > 0 {
            let bestText: String = {
                if vm.humanSide == .detectives, let fast = st.fastestCaptureSlot {
                    return L10n.text(" · 최단 검거 T\(fast)", " · Best T\(fast)", in: vm.language)
                } else if vm.humanSide == .phantom {
                    return L10n.text(" · 탈출 \(st.escapeWins)승", " · \(st.escapeWins) Escapes", in: vm.language)
                }
                return ""
            }()
            Text(L10n.text(
                "📊 [\(sideLabel)·Lv.\(vm.difficulty.rawValue)·\(orderLabel)] \(st.games)판 \(st.wins)승\(bestText)",
                "📊 [\(sideLabel)·Lv.\(vm.difficulty.rawValue)·\(orderLabel)] \(st.wins)/\(st.games)W\(bestText)",
                in: vm.language
            ))
            .font(.system(size: 10, weight: .bold, design: .monospaced))
            .foregroundStyle(Color(hex: palette.taxiHex))
            .padding(.top, 2)
        } else {
            Text(L10n.text(
                "📊 [\(sideLabel)·Lv.\(vm.difficulty.rawValue)·\(orderLabel)] 전적 없음",
                "📊 [\(sideLabel)·Lv.\(vm.difficulty.rawValue)·\(orderLabel)] No matches yet",
                in: vm.language
            ))
            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
            .foregroundStyle(NoirColor.inkSecondary.opacity(0.85))
            .padding(.top, 2)
        }
    }

    private func operationOptionsCard(palette: NoirResolvedPalette) -> some View {
        let assists = DifficultyUIAssists.preset(for: vm.difficulty)
        return VStack(alignment: .leading, spacing: 11) {
            Text(L10n.text("작전 옵션 (진영 · 무료 6단계 AI · 교대 순서)", "OPERATION CONFIG (ROLE · FREE 6-TIER AI · ORDER)", in: vm.language))
                .font(.system(size: 11, weight: .black, design: .monospaced))
                .foregroundStyle(NoirColor.taxiLight)

            // Role Selection
            HStack(spacing: 10) {
                roleButton(
                    side: .detectives,
                    title: L10n.text("수사대 지휘", "Detectives", in: vm.language),
                    subtitle: L10n.text("포위 검거", "Hunt & Trap", in: vm.language),
                    col: 0,
                    accent: Color(hex: palette.corridorHex)
                )
                roleButton(
                    side: .phantom,
                    title: L10n.phantomName(vm.language),
                    subtitle: L10n.text("24턴 탈출", "24-Turn Escape", in: vm.language),
                    col: 7,
                    accent: Color(hex: palette.shadowHex)
                )
            }

            // 6-Tier Local AI Difficulty
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.text("상대 AI 난이도 (전원 무료)", "Opponent AI Tier (All Free)", in: vm.language))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(NoirColor.inkSecondary)
                    Spacer()
                    Text("Lv.\(vm.difficulty.rawValue) · ~\(vm.difficulty.estimatedELO) ELO")
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))
                }

                LazyVGrid(columns: [GridItem(.adaptive(minimum: 94), spacing: 7)], spacing: 7) {
                    ForEach(DifficultyLevel.allCases, id: \.rawValue) { level in
                        let selected = vm.difficulty == level
                        Button {
                            vm.selectDifficulty(level)
                        } label: {
                            VStack(spacing: 2) {
                                Text("Lv.\(level.rawValue)")
                                    .font(.system(size: 12, weight: .black, design: .monospaced))
                                Text(vm.language == .ko ? (level.titleKo.components(separatedBy: " · ").first ?? level.titleKo) : level.titleEn)
                                    .font(.system(size: 10, weight: .semibold))
                                    .lineLimit(1)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                            .foregroundStyle(selected ? NoirColor.bgDeep : NoirColor.inkPrimary)
                            .background(selected ? (level == .apex ? Color(hex: palette.alertHex) : Color(hex: palette.taxiHex)) : NoirColor.bgCard)
                            .overlay(RoundedRectangle(cornerRadius: 5).stroke(selected ? Color(hex: palette.legalHex) : NoirColor.border, lineWidth: 1.2))
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .buttonStyle(.plain)
                    }
                }

                // Accurate U2 Difficulty Assist Policy Summary!
                Text(assistPolicyDescription(for: assists))
                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    .foregroundStyle(NoirColor.inkSecondary)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgDeep.opacity(0.65))
            }

            // Turn Order (preserves manual override across difficulty changes!)
            Picker("Order", selection: Binding(
                get: { vm.turnOrder },
                set: { vm.selectTurnOrder($0) }
            )) {
                Text(L10n.text("표준 교대 순", "Standard Rotation", in: vm.language)).tag(DetectiveTurnOrder.fixed1983)
                Text(L10n.text("자유 협동 순", "Free Cooperative", in: vm.language)).tag(DetectiveTurnOrder.freeCooperative)
            }
            .pickerStyle(.segmented)
        }
        .padding(13)
        .noirCard(border: NoirColor.borderBright, background: NoirColor.bgPanel)
    }

    private func assistPolicyDescription(for assists: DifficultyUIAssists) -> String {
        switch assists.radar {
        case .fullWithHeatmap:
            return L10n.text(
                "보조 UI: 후보 히트맵 · 엔트로피 · 2칸 미리보기 · 티켓 귀속 경고 ON",
                "Assists: Candidate Heatmap · Entropy · 2-Hop Preview · Transfer Warnings ON",
                in: vm.language
            )
        case .exactRingsOnly:
            return L10n.text(
                "보조 UI: 후보역 균일 링(|B|) · 지하철 1장 경고 ON (확률 히트맵 OFF)",
                "Assists: Uniform Exact Rings (|B|) · S≤1 Alert ON (Probability Heatmap OFF)",
                in: vm.language
            )
        case .off:
            if assists.corridorHint != .off {
                return L10n.text(
                    "보조 UI: 레이더·후보수·티켓 경고 OFF (신천 회랑 지형 강조만 유지)",
                    "Assists: Radar, Candidate Count & Warnings OFF (Corridor highlight only)",
                    in: vm.language
                )
            }
            return L10n.text(
                "보조 UI: 순수 추리 모드 (레이더·후보수·경고 전체 OFF · 분필판 수동 추리)",
                "Assists: Pure Deduction (All Radar & Warnings OFF · Manual Chalk Sketchpad)",
                in: vm.language
            )
        }
    }

    private func roleButton(side: HumanSide, title: String, subtitle: String, col: Int, accent: Color) -> some View {
        let selected = vm.humanSide == side
        return Button {
            vm.humanSide = side
        } label: {
            HStack(spacing: 8) {
                PixelSpriteView(.pawns, col: col, row: selected ? 1 : 0, width: 22, height: 30)
                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                        .font(.system(size: 12.5, weight: .black))
                        .foregroundStyle(selected ? NoirColor.inkPrimary : NoirColor.inkSecondary)
                    Text(subtitle)
                        .font(.system(size: 10))
                        .foregroundStyle(NoirColor.inkSecondary)
                }
                Spacer()
            }
            .padding(9)
            .frame(maxWidth: .infinity)
            .noirCard(border: selected ? accent : NoirColor.border, background: selected ? accent.opacity(0.18) : NoirColor.bgCard)
        }
        .buttonStyle(.plain)
    }

    private func bottomStartDock(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 6) {
            if vm.selectedScenario.stage == nil {
                let sideText = vm.humanSide == .detectives ? L10n.detectiveSquadName(vm.language) : L10n.phantomName(vm.language)
                let orderText = vm.turnOrder == .fixed1983
                    ? L10n.text("표준 교대", "Standard", in: vm.language)
                    : L10n.text("자유 협동", "Free Coop", in: vm.language)
                let tailText: String = {
                    if vm.humanSide == .phantom {
                        return L10n.text("괴도 K 작전", "Phantom K Op", in: vm.language)
                    }
                    return DifficultyUIAssists.preset(for: vm.difficulty).radar == .off
                        ? L10n.text("레이더 OFF", "Radar OFF", in: vm.language)
                        : L10n.text("레이더 ON", "Radar ON", in: vm.language)
                }()

                Text("\(sideText) · Lv.\(vm.difficulty.rawValue) · \(orderText) · \(tailText)")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(NoirColor.inkSecondary)
            }

            Button {
                vm.requestStartSelectedScenario()
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "play.fill")
                    Text("\(vm.selectedScenario.caseCode) · " + L10n.text("시나리오 시작하기", "START SCENARIO", in: vm.language))
                        .font(.system(size: 15.5, weight: .black))
                }
                .foregroundStyle(NoirColor.bgDeep)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .background(vm.selectedScenario.isExperimental ? Color(hex: palette.shadowHex) : Color(hex: palette.taxiHex))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
            .frame(maxWidth: 740)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 9)
        .frame(maxWidth: .infinity)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .top) { Divider().overlay(NoirColor.borderBright) }
    }
}
