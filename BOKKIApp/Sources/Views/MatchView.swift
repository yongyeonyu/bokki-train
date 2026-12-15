import SwiftUI
import UIKit
import BOKKICityData
import BOKKICore

/// 5-Mode Adaptive Layout Resolver (Gemini × Codex Agreed Spec):
/// - `phonePortrait`:  One-handed thumb play (default iPhone)
/// - `phoneLandscape`: Two-handed 3-column panorama (Left Info · Center Full-Height Map · Right Actions)
/// - `padLandscape`:   Flagship Tabletop War Room (Left 68% Map · Right 32% Persistent Inspector)
/// - `padPortrait`:    Full-width 1:1 Large Map (2.16x area!) + Bottom 2-Column Command Deck (6x4 24-Slot Log)
/// - `compactWindow`:  Narrow iPad Split View / Slide Over adaptive mobile stack
public enum MatchLayout: Equatable, Sendable {
    case phonePortrait
    case phoneLandscape
    case padLandscape
    case padPortrait
    case compactWindow
}

public struct MatchView: View {
    @Bindable public var vm: GameSessionViewModel
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var showMobileLogSheet: Bool = false

    public var body: some View {
        let pal = vm.resolvedPalette
        VStack(spacing: 0) {
            if !vm.isMatchFinished && !vm.isInMicroEncounter {
                InvestigationHUD(vm: vm)
            }
            matchContent(pal)
        }
    }

    private func matchContent(_ pal: NoirResolvedPalette) -> some View {
        GeometryReader { geo in
            let layout = resolveLayout(geo.size)

            ZStack {
                Color(hex: pal.bgTintHex).ignoresSafeArea()

                switch layout {
                case .padLandscape:
                    // Flagship Tabletop War Room: Left Expansive Map + Right Persistent Inspector (320~430pt)
                    let inspectorWidth = min(430, max(320, geo.size.width * 0.32))
                    HStack(spacing: 0) {
                        mapStage(palette: pal, compactOverlay: false)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        Divider().overlay(NoirColor.borderBright)

                        inspectorSidebar(palette: pal)
                            .frame(width: inspectorWidth)
                            .background(NoirColor.bgPanel)
                    }

                case .padPortrait:
                    // Adaptive iPad Portrait: Top Full-Width 1:1 Large Map (2.16x area!) + Bottom 2-Column Command Deck
                    let deckHeight = min(390, max(310, geo.size.height * 0.30))
                    VStack(spacing: 0) {
                        iPadPortraitTopBar(palette: pal)
                        mapStage(palette: pal, compactOverlay: false)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        Divider().overlay(NoirColor.borderBright)
                        iPadPortraitBottomDeck(palette: pal)
                            .frame(height: deckHeight)
                            .background(NoirColor.bgPanel)
                    }

                case .phoneLandscape:
                    // Dedicated Two-Handed iPhone Landscape: Left Info Rail · Center Full-Height Map · Right Action Rail
                    HStack(spacing: 0) {
                        phoneLandscapeLeftRail(palette: pal)
                            .frame(width: min(168, max(136, geo.size.width * 0.20)))
                            .background(NoirColor.bgPanel)

                        Divider().overlay(NoirColor.borderBright)

                        mapStage(palette: pal, compactOverlay: true)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)

                        Divider().overlay(NoirColor.borderBright)

                        phoneLandscapeRightRail(palette: pal)
                            .frame(width: min(192, max(158, geo.size.width * 0.23)))
                            .background(NoirColor.bgPanel)
                    }

                case .phonePortrait, .compactWindow:
                    // One-Handed iPhone Portrait & Narrow iPad Split View
                    VStack(spacing: 0) {
                        slimTopHUD(palette: pal)
                        mapStage(palette: pal, compactOverlay: false)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                        if !vm.isInMicroEncounter {
                            recentTransitStrip(palette: pal)
                        }
                        iPhoneBottomDock(palette: pal)
                    }
                }
            }
            .sheet(isPresented: $showMobileLogSheet) {
                NavigationStack {
                    ScrollView {
                        VStack(spacing: 14) {
                            if !isViewingPastReplayFrame {
                                SquadWalletsPanel(vm: vm)
                            }
                            TransitLogPanel(vm: vm, columnsCount: 4) {
                                showMobileLogSheet = false
                            }
                        }
                        .padding(14)
                    }
                    .background(Color(hex: pal.bgTintHex))
                    .navigationTitle(L10n.transitLogName(vm.language))
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .topBarTrailing) {
                            Button(L10n.text("닫기", "Done", in: vm.language)) {
                                showMobileLogSheet = false
                            }
                        }
                    }
                }
                .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $vm.showTransportSheet) {
                transportPickerSheet(palette: pal)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $vm.showHubLoupe) {
                hubLoupeSheet(palette: pal)
                    .presentationDetents([.medium, .large])
            }
            .sheet(isPresented: $vm.showAccessibleMoveList) {
                accessibleMoveListSheet(palette: pal)
                    .presentationDetents([.medium, .large])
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
                    "실전 대구 100역 대국을 시작하면 저장된 진행 대국이 종료 처리됩니다. 계속할까요?",
                    "Starting Classic Daegu will replace your saved active match. Continue?",
                    in: vm.language
                ))
            }
        }
    }

    public func resolveLayout(_ size: CGSize) -> MatchLayout {
        Self.resolveLayout(
            size: size,
            isPad: UIDevice.current.userInterfaceIdiom == .pad,
            horizontalSizeClass: horizontalSizeClass,
            verticalSizeClass: verticalSizeClass
        )
    }

    public static func resolveLayout(
        size: CGSize,
        isPad: Bool,
        horizontalSizeClass: UserInterfaceSizeClass?,
        verticalSizeClass: UserInterfaceSizeClass?
    ) -> MatchLayout {
        let width = size.width
        let height = max(1, size.height)
        let ratio = width / height

        if !isPad {
            return ratio > 1.05 ? .phoneLandscape : .phonePortrait
        }

        guard horizontalSizeClass == .regular,
              verticalSizeClass != .compact,
              width >= 700,
              height >= 650 else {
            return .compactWindow
        }

        if ratio >= 1.08 && width >= 900 {
            return .padLandscape
        }
        if height >= 850 && ratio < 1.08 {
            return .padPortrait
        }
        return .compactWindow
    }

    private var isViewingPastReplayFrame: Bool {
        vm.isViewingPastReplayFrame
    }

    /// Clear 1-line "what do I tap right now?" guidance for real matches (zero confusion!).
    private var liveActionHint: String? {
        guard vm.isHumanTurn, !vm.isMatchFinished, !vm.isReplayMode else { return nil }
        if vm.humanSide == .phantom {
            let curId = vm.activeBoardState.secret.currentNode
            let curNm = vm.activeBoardGraph.nodesById[curId]?.displayName(in: vm.language) ?? "#\(curId)"
            return L10n.text(
                "👉 내 차례 · 괴도 K(\(curNm))가 도주할 노란 역을 탭하세요",
                "👉 Your turn · Tap a glowing yellow station to move Phantom K (\(curNm))",
                in: vm.language
            )
        } else if let uIdx = vm.activeDetectiveUnitIndex, vm.activeBoardState.pub.policeUnits.indices.contains(uIdx) {
            let u = vm.activeBoardState.pub.policeUnits[uIdx]
            let uNm = vm.activeBoardGraph.nodesById[u.node]?.displayName(in: vm.language) ?? "#\(u.node)"
            return L10n.text(
                "👉 내 차례 · \(u.id)(\(uNm))이 이동할 노란 역을 탭하세요",
                "👉 Your turn · Tap a glowing yellow station to move \(u.id) (\(uNm))",
                in: vm.language
            )
        }
        return nil
    }

    // MARK: - Map Stage with Floating Banners & U3 Inline 44pt Ring Picker

    private func mapStage(palette: NoirResolvedPalette, compactOverlay: Bool) -> some View {
        GeometryReader { stageGeo in
            ZStack(alignment: .top) {
                DaeguNoirMapView(viewModel: vm)

                // U3: 44pt+ Inline Multi-Transport Ring Picker positioned near tapped station!
                if vm.showInlineRingPicker && !vm.pendingTransportChoices.isEmpty {
                    Color.black.opacity(0.28)
                        .onTapGesture {
                            vm.dismissTransientPickers()
                        }

                    inlineTransportRingOverlay(in: stageGeo.size, palette: palette)
                }

                VStack(spacing: compactOverlay ? 4 : 7) {
                    // Top floating badges
                    HStack(spacing: 6) {
                        if vm.isInMicroEncounter {
                            Label(
                                L10n.text("⚡ 조우 미니 추격전", "⚡ MICRO ENCOUNTER", in: vm.language),
                                systemImage: "exclamationmark.triangle.fill"
                            )
                            .font(.system(size: compactOverlay ? 10 : 11, weight: .black))
                            .foregroundStyle(NoirColor.bgDeep)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Color(hex: palette.legalHex))
                            .clipShape(Capsule())
                        } else if vm.isExperimentalCustomMatch {
                            Text(L10n.text("🧪 실험 모드 (전적 제외)", "🧪 LAB (UNRANKED)", in: vm.language))
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(hex: palette.shadowHex))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 4)
                                .noirCard(border: Color(hex: palette.shadowHex), background: NoirColor.bgDeep.opacity(0.9))
                        }

                        if let sighted = vm.displayedSighting {
                            let stName = vm.activeBoardGraph.nodesById[sighted.nodeId]?.displayName(in: vm.language) ?? "#\(sighted.nodeId)"
                            Button {
                                vm.focusOnStation(sighted.nodeId, withPing: true)
                            } label: {
                                HStack(spacing: 4) {
                                    Image(systemName: "scope")
                                    Text(L10n.text(
                                        "목격 \(sighted.slot)턴 · \(stName)(#\(sighted.nodeId))",
                                        "Sighted T\(sighted.slot) · \(stName) (#\(sighted.nodeId))",
                                        in: vm.language
                                    ))
                                    .lineLimit(1)
                                }
                                .font(.system(size: compactOverlay ? 10 : 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 5)
                                .background(Color(hex: palette.alertHex).opacity(0.94))
                                .clipShape(Capsule())
                            }
                            .accessibilityLabel(L10n.text("마지막 목격 위치로 지도 이동", "Focus map on last sighting", in: vm.language))
                        }

                        Spacer()

                        if vm.isAIThinking {
                            HStack(spacing: 5) {
                                ProgressView().tint(Color(hex: palette.taxiHex)).scaleEffect(0.7)
                                Text(L10n.text("추리 중...", "Thinking...", in: vm.language))
                                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                    .foregroundStyle(NoirColor.taxiLight)
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .noirCard(border: Color(hex: palette.taxiHex), background: NoirColor.bgDeep.opacity(0.9))
                        }

                        // 1-Tap Reset Camera to Full Board Fit
                        Button {
                            vm.requestFitBoardToView()
                        } label: {
                            Image(systemName: "arrow.up.left.and.arrow.down.right")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(NoirColor.inkSecondary)
                                .padding(7)
                                .noirCard(border: NoirColor.border, background: NoirColor.bgDeep.opacity(0.86))
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.text("지도 전체 보기", "Fit Full Map", in: vm.language))
                    }
                    .padding(.horizontal, 8)
                    .padding(.top, compactOverlay ? 5 : 8)

                    // P0-B: Persistence Failure Explicit Recovery Banner!
                    if let persistErr = vm.persistenceErrorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "externaldrive.badge.exclamationmark")
                                .foregroundStyle(.white)
                            Text(persistErr)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .fixedSize(horizontal: false, vertical: true)
                            Spacer()
                            if vm.canRetryPersistence {
                                Button(L10n.text("재시도", "Retry", in: vm.language)) {
                                    vm.retryFailedPersistence()
                                }
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(NoirColor.bgDeep)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(hex: palette.taxiHex))
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                            }
                        }
                        .padding(9)
                        .noirCard(border: Color(hex: palette.alertHex), background: NoirColor.bgDeep.opacity(0.95))
                        .padding(.horizontal, 8)
                    }

                    // P0-3: AI Stalled Recovery Banner
                    if vm.aiHasStalled {
                        HStack(spacing: 8) {
                            Text(L10n.renderBanner(.aiStalled, in: vm.language))
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(.white)
                            Spacer()
                            Button(L10n.text("재시도", "Retry", in: vm.language)) {
                                vm.retryStalledAI()
                            }
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(NoirColor.bgDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color(hex: palette.taxiHex))
                            .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .padding(9)
                        .noirCard(border: Color(hex: palette.alertHex), background: NoirColor.bgDeep.opacity(0.95))
                        .padding(.horizontal, 8)
                    } else if let coach = vm.tutorialCoach {
                        TutorialCoachCard(vm: vm, coach: coach)
                            .padding(.horizontal, 8)
                    } else if let banner = vm.statusBannerText {
                        VStack(spacing: 3) {
                            Text(banner)
                                .font(.system(size: compactOverlay ? 10.5 : 11.5, weight: .semibold))
                                .foregroundStyle(NoirColor.inkPrimary)
                                .lineLimit(compactOverlay ? 1 : 2)
                            if let hint = liveActionHint {
                                Text(hint)
                                    .font(.system(size: compactOverlay ? 10 : 11, weight: .black))
                                    .foregroundStyle(Color(hex: palette.legalHex))
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.85)
                            }
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, compactOverlay ? 4 : 6)
                        .noirCard(border: vm.isHumanTurn ? Color(hex: palette.legalHex).opacity(0.85) : NoirColor.borderBright, background: NoirColor.bgDeep.opacity(0.92))
                        .padding(.horizontal, 8)
                    }

                    Spacer()

                    if !vm.isMatchFinished && !vm.isInMicroEncounter {
                        RouteLegendBar(vm: vm, palette: palette)
                            .padding(.horizontal, 8)
                            .padding(.bottom, compactOverlay ? 4 : 6)
                    }

                    if vm.isMatchFinished {
                        PostGameReplayCard(vm: vm)
                            .padding(compactOverlay ? 6 : 10)
                    }
                }
            }
        }
    }

    private func inlineTransportRingOverlay(in stageSize: CGSize, palette: NoirResolvedPalette) -> some View {
        let anchor = vm.inlinePickerScreenPoint ?? CGPoint(x: stageSize.width * 0.5, y: stageSize.height * 0.5)
        let cardW: CGFloat = min(280, max(190, CGFloat(vm.pendingTransportChoices.count) * 84 + 28))
        let clampedX = min(max(cardW * 0.5 + 12, anchor.x), max(cardW * 0.5 + 12, stageSize.width - cardW * 0.5 - 12))
        let preferredY = anchor.y > 150 ? anchor.y - 76 : anchor.y + 76
        let clampedY = min(max(92, preferredY), max(92, stageSize.height - 90))
        let targetId = vm.pendingTransportChoices.first?.targetNodeId ?? 0
        let stName = vm.activeBoardGraph.nodesById[targetId]?.displayName(in: vm.language) ?? "#\(targetId)"

        return VStack(spacing: 8) {
            HStack {
                Text("\(stName) (#\(targetId))")
                    .font(.system(size: 12, weight: .black, design: .monospaced))
                    .foregroundStyle(NoirColor.inkPrimary)
                    .lineLimit(1)
                Spacer()
                Button {
                    vm.dismissTransientPickers()
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(NoirColor.inkSecondary)
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 8) {
                let ringSnap = vm.activePickerSnapshot
                ForEach(vm.pendingTransportChoices) { choice in
                    Button {
                        vm.commitChoice(choice, expectedSnapshot: ringSnap)
                    } label: {
                        VStack(spacing: 3) {
                            Text(transportEmoji(choice.transport))
                                .font(.system(size: 18))
                            Text(choice.transport.label(in: vm.language))
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundStyle(NoirColor.inkPrimary)
                        }
                        .frame(minWidth: 68, minHeight: 50)
                        .padding(.horizontal, 6)
                        .background(palette.transportColor(choice.transport).opacity(0.22))
                        .overlay(RoundedRectangle(cornerRadius: 8).stroke(palette.transportColor(choice.transport), lineWidth: 2))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("\(stName) \(choice.transport.label(in: vm.language))")
                }
            }
        }
        .padding(10)
        .frame(width: cardW)
        .noirCard(border: Color(hex: palette.legalHex), background: NoirColor.bgDeep.opacity(0.96))
        .shadow(color: .black.opacity(0.55), radius: 12, y: 4)
        .position(x: clampedX, y: clampedY)
    }

    // MARK: - Dedicated iPhone Landscape Rails (Left Info · Right Actions)

    private func phoneLandscapeLeftRail(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 7) {
            HStack(spacing: 6) {
                Button {
                    vm.returnToHome()
                } label: {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(NoirColor.inkPrimary)
                        .frame(width: 34, height: 34)
                        .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
                }
                .buttonStyle(.plain)

                Spacer()

                if vm.humanSide == .detectives && vm.isRadarAllowedByDifficulty && !vm.isTutorial {
                    Button {
                        vm.userRadarEnabled.toggle()
                    } label: {
                        Image(systemName: vm.userRadarEnabled ? "dot.radiowaves.left.and.right" : "eye.slash")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(vm.userRadarEnabled ? Color(hex: palette.corridorHex) : NoirColor.inkSecondary)
                            .frame(width: 34, height: 34)
                            .noirCard(border: vm.userRadarEnabled ? Color(hex: palette.corridorHex) : NoirColor.border, background: NoirColor.bgCard)
                    }
                    .buttonStyle(.plain)
                }

                Button {
                    vm.openHowToPlay()
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(hex: palette.legalHex))
                        .frame(width: 34, height: 34)
                        .noirCard(border: Color(hex: palette.legalHex).opacity(0.75), background: NoirColor.bgCard)
                }
                .buttonStyle(.plain)

                Button {
                    vm.showAudioSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 12))
                        .foregroundStyle(NoirColor.taxiLight)
                        .frame(width: 34, height: 34)
                        .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
                }
                .buttonStyle(.plain)
            }

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 5) {
                    Text(L10n.text("\(vm.displayedSlot)/\(vm.activeBoardState.pub.maxSlots)턴", "T\(vm.displayedSlot)/\(vm.activeBoardState.pub.maxSlots)", in: vm.language))
                        .font(.system(size: 12, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))
                    if vm.shouldShowCandidateCountHUD {
                        Text(L10n.text("후보 \(vm.belief.exactCandidates.count)곳", "\(vm.belief.exactCandidates.count) Spots", in: vm.language))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Color(hex: palette.corridorHex))
                    }
                }
                Text(nextRevealLabel)
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(NoirColor.inkSecondary)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(7)
            .noirCard(border: NoirColor.border, background: NoirColor.bgCard)

            // Recent Transit Log Mini List (Vertical)
            let recent = Array(vm.activeBoardState.pub.travelLog.suffix(4))
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(L10n.text("최근 기록", "RECENT", in: vm.language))
                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                        .foregroundStyle(NoirColor.inkSecondary)
                    Spacer()
                    Button(L10n.text("전체", "All", in: vm.language)) {
                        showMobileLogSheet = true
                    }
                    .font(.system(size: 9.5, weight: .black))
                    .foregroundStyle(NoirColor.taxiLight)
                }
                if recent.isEmpty {
                    Text(L10n.text("대기 중", "Waiting", in: vm.language))
                        .font(.system(size: 9.5, design: .monospaced))
                        .foregroundStyle(NoirColor.inkSecondary)
                } else {
                    ForEach(recent, id: \.slot) { entry in
                        let stepTag: String? = entry.isDoubleMoveStep.map { $0 == 1 ? "2X①" : "2X②" }
                        if let nid = entry.revealedNode {
                            let sName = vm.activeBoardGraph.nodesById[nid]?.displayName(in: vm.language) ?? "#\(nid)"
                            Button {
                                vm.focusOnStation(nid, withPing: true)
                            } label: {
                                HStack(spacing: 4) {
                                    Text("T\(entry.slot)")
                                    Text(ticketEmoji(entry.publicTicket))
                                    Text(sName).fontWeight(.black).lineLimit(1)
                                    if let stepTag { Text(stepTag).foregroundStyle(Color(hex: palette.legalHex)) }
                                    Spacer()
                                }
                                .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 4)
                                .background(Color(hex: palette.alertHex))
                                .clipShape(RoundedRectangle(cornerRadius: 4))
                            }
                            .buttonStyle(.plain)
                        } else {
                            HStack(spacing: 4) {
                                Text("T\(entry.slot)").foregroundStyle(NoirColor.inkSecondary)
                                Text(ticketEmoji(entry.publicTicket))
                                Text(entry.publicTicket.label(in: vm.language))
                                    .foregroundStyle(palette.ticketColor(entry.publicTicket))
                                    .lineLimit(1)
                                if let stepTag { Text(stepTag).foregroundStyle(Color(hex: palette.legalHex)) }
                                Spacer()
                            }
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 4)
                            .noirCard(border: palette.ticketColor(entry.publicTicket).opacity(0.55), background: NoirColor.bgCard)
                        }
                    }
                }
            }

            Spacer(minLength: 2)

            if vm.humanSide == .detectives && !isViewingPastReplayFrame {
                compactVerticalChalkBar(palette: palette)
            }
        }
        .padding(8)
    }

    private func compactVerticalChalkBar(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                compactChalkChip(.suspect, icon: "?", caption: L10n.text("후보", "Sus", in: vm.language), color: Color(hex: palette.legalHex))
                compactChalkChip(.eliminated, icon: "✕", caption: L10n.text("소거", "Out", in: vm.language), color: NoirColor.inkSecondary)
                compactChalkChip(.watchRoute, icon: "◎", caption: L10n.text("경계", "Pin", in: vm.language), color: Color(hex: palette.corridorHex))
            }
            if vm.sketchMode != nil {
                Button(L10n.text("이동 복귀", "Move Mode", in: vm.language)) {
                    vm.sketchMode = nil
                }
                .font(.system(size: 9.5, weight: .black))
                .foregroundStyle(NoirColor.bgDeep)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
                .background(Color(hex: palette.legalHex))
                .clipShape(RoundedRectangle(cornerRadius: 4))
            }
        }
    }

    private func compactChalkChip(_ mark: SketchMark, icon: String, caption: String, color: Color) -> some View {
        let active = vm.sketchMode == mark
        return Button {
            vm.sketchMode = active ? nil : mark
        } label: {
            VStack(spacing: 1) {
                Text(icon)
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                Text(caption)
                    .font(.system(size: 8.5, weight: .bold))
            }
            .foregroundStyle(active ? NoirColor.bgDeep : color)
            .frame(maxWidth: .infinity, minHeight: 34)
            .background(active ? color : NoirColor.bgCard)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(color.opacity(0.8), lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 4))
        }
        .buttonStyle(.plain)
    }

    private func phoneLandscapeRightRail(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 7) {
            if isViewingPastReplayFrame {
                Text(L10n.text("리플레이 T\(vm.displayedSlot) 관전 중", "Replay T\(vm.displayedSlot)", in: vm.language))
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(hex: palette.shadowHex))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(8)
                    .noirCard(border: Color(hex: palette.shadowHex).opacity(0.6), background: NoirColor.bgCard)
                Spacer()
            } else if vm.humanSide == .phantom {
                ScrollView {
                    PhantomControlPanel(vm: vm, onOpenAccessibleMoves: nil)
                }
            } else {
                if let flex = vm.flexibleTurnCounts {
                    Text(L10n.text("가능 \(flex.movable) / 미이동 \(flex.unmoved)", "Move \(flex.movable)/\(flex.unmoved)", in: vm.language))
                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.legalHex))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 5) {
                        ForEach(vm.activeBoardState.pub.policeUnits) { unit in
                            let status = vm.unitTurnStatus(for: unit.index)
                            let isSelected = (status == .active)
                            let lowSub = vm.shouldShowSubwayWarning && unit.role == .detective && unit.wallet.subway <= 1
                            Button {
                                vm.selectOrFocusPoliceUnit(unit)
                            } label: {
                                HStack(spacing: 5) {
                                    let unitAccent = NoirColor.unitColor(index: unit.index, role: unit.role)
                                    ZStack {
                                        Circle()
                                            .fill(unitAccent.opacity(0.24))
                                            .overlay(Circle().stroke(isSelected ? Color(hex: palette.legalHex) : unitAccent, lineWidth: 1.4))
                                        PixelSpriteView(.pawns, col: PixelSpriteStore.shared.pawnCol(for: unit), row: isSelected ? 1 : 0, width: 18, height: 24)
                                    }
                                    .frame(width: 26, height: 26)
                                    VStack(alignment: .leading, spacing: 1) {
                                        HStack(spacing: 3) {
                                            let uStName = vm.activeBoardGraph.nodesById[unit.node]?.displayName(in: vm.language) ?? "#\(unit.node)"
                                            Text("\(DetectivePersona.label(unit.id, vm.language)) · \(uStName)")
                                                .font(.system(size: 10.5, weight: .black))
                                                .foregroundStyle(NoirColor.inkPrimary)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.8)
                                            unitStatusBadge(status, palette: palette)
                                            if lowSub {
                                                Text("⚠️S\(unit.wallet.subway)")
                                                    .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                                    .foregroundStyle(Color(hex: palette.alertHex))
                                            }
                                        }
                                        if unit.role == .bobby {
                                            Text(vm.state.pub.patrolVariant?.restrictsSubway == true ? "∞ 🚕🚌 · No Sub" : "∞ ALL")
                                                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                                                .foregroundStyle(NoirColor.inkSecondary)
                                        } else {
                                            Text("🚕\(unit.wallet.taxi) 🚌\(unit.wallet.bus) 🚇\(unit.wallet.subway)")
                                                .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                                                .foregroundStyle(NoirColor.inkSecondary)
                                        }
                                    }
                                    Spacer(minLength: 0)
                                }
                                .padding(.horizontal, 6)
                                .padding(.vertical, 5)
                                .opacity(status == .completed ? 0.62 : 1.0)
                                .noirCard(
                                    border: isSelected ? Color(hex: palette.legalHex) : (lowSub ? Color(hex: palette.alertHex) : NoirColor.border),
                                    background: isSelected ? Color(hex: palette.legalHex).opacity(0.16) : NoirColor.bgCard
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }

            if vm.isHumanTurn {
                Button {
                    vm.showAccessibleMoveList = true
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                        Text(L10n.text("이동목록 (\(vm.currentHumanLegalDestinationSet.count))", "Moves (\(vm.currentHumanLegalDestinationSet.count))", in: vm.language))
                            .font(.system(size: 11.5, weight: .black))
                    }
                    .foregroundStyle(NoirColor.bgDeep)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background(Color(hex: palette.legalHex))
                    .clipShape(RoundedRectangle(cornerRadius: 7))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(8)
    }

    // MARK: - Adaptive iPad Portrait Top Bar & Bottom 2-Column Command Deck (2.16x Larger Map!)

    private func iPadPortraitTopBar(palette: NoirResolvedPalette) -> some View {
        HStack(spacing: 10) {
            Button {
                vm.returnToHome()
            } label: {
                Label(L10n.text("홈", "Home", in: vm.language), systemImage: "chevron.left")
                    .font(.system(size: 12.5, weight: .bold))
                    .foregroundStyle(NoirColor.inkPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }

            Text(L10n.text("\(vm.displayedSlot) / \(vm.activeBoardState.pub.maxSlots)턴", "TURN \(vm.displayedSlot) / \(vm.activeBoardState.pub.maxSlots)", in: vm.language))
                .font(.system(size: 14, weight: .black, design: .monospaced))
                .foregroundStyle(Color(hex: palette.taxiHex))

            Text(nextRevealLabel)
                .font(.system(size: 11.5, weight: .semibold))
                .foregroundStyle(NoirColor.inkSecondary)

            if vm.shouldShowEntropyHUD {
                Text(L10n.text("· 괴도 후보 \(vm.belief.exactCandidates.count)곳 · 불확실도 \(String(format: "%.1f", vm.belief.entropyBits))", "· \(vm.belief.exactCandidates.count) Spots · H \(String(format: "%.1f", vm.belief.entropyBits))b", in: vm.language))
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(Color(hex: palette.corridorHex))
            } else if vm.shouldShowCandidateCountHUD {
                Text(L10n.text("· 괴도 후보 \(vm.belief.exactCandidates.count)곳", "· \(vm.belief.exactCandidates.count) Spots", in: vm.language))
                    .font(.system(size: 11.5, weight: .bold))
                    .foregroundStyle(Color(hex: palette.corridorHex))
            }

            Spacer()

            if vm.isHumanTurn {
                Button {
                    vm.showAccessibleMoveList = true
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                        Text(L10n.text("이동목록 (\(vm.currentHumanLegalDestinationSet.count))", "Moves (\(vm.currentHumanLegalDestinationSet.count))", in: vm.language))
                            .font(.system(size: 11.5, weight: .black))
                    }
                    .foregroundStyle(Color(hex: palette.legalHex))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .noirCard(border: Color(hex: palette.legalHex).opacity(0.8), background: NoirColor.bgCard)
                }
                .buttonStyle(.plain)
            }

            if vm.humanSide == .detectives && vm.isRadarAllowedByDifficulty && !vm.isTutorial {
                HStack(spacing: 5) {
                    Text(L10n.text("레이더", "Radar", in: vm.language))
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(NoirColor.inkSecondary)
                    Toggle(L10n.text("레이더", "Radar", in: vm.language), isOn: $vm.userRadarEnabled)
                        .labelsHidden()
                        .tint(Color(hex: palette.corridorHex))
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }

            Button {
                vm.openHowToPlay()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "questionmark.circle.fill")
                    Text(L10n.text("규칙", "Rules", in: vm.language))
                }
                .font(.system(size: 11.5, weight: .black))
                .foregroundStyle(Color(hex: palette.legalHex))
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .noirCard(border: Color(hex: palette.legalHex).opacity(0.75), background: NoirColor.bgCard)
            }
            .buttonStyle(.plain)

            Button {
                vm.showAudioSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13))
                    .foregroundStyle(NoirColor.taxiLight)
                    .padding(8)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .bottom) { Divider().overlay(NoirColor.borderBright) }
    }

    private func iPadPortraitBottomDeck(palette: NoirResolvedPalette) -> some View {
        HStack(spacing: 0) {
            // Left Deck (45%): Controls + Squad Wallets
            ScrollView {
                VStack(spacing: 9) {
                    if isViewingPastReplayFrame {
                        Text(L10n.text(
                            "리플레이 과거 프레임 (T\(vm.displayedSlot)) 확인 중 — 종료 시점 위치·지갑 숨김",
                            "Viewing Replay Frame T\(vm.displayedSlot) — final positions & wallets hidden",
                            in: vm.language
                        ))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .noirCard(border: Color(hex: palette.shadowHex).opacity(0.6), background: NoirColor.bgCard)
                    } else {
                        if vm.humanSide == .phantom {
                            PhantomControlPanel(vm: vm, onOpenAccessibleMoves: nil)
                        } else {
                            if !vm.isTutorial {
                    SketchpadToolbar(vm: vm)
                }
                        }
                        SquadWalletsPanel(vm: vm)
                    }
                }
                .padding(10)
            }
            .frame(maxWidth: .infinity)

            Divider().overlay(NoirColor.borderBright)

            // Right Deck (55%): 6x4 Full 24-Slot Transit Log visible at a single glance!
            ScrollView {
                TransitLogPanel(vm: vm, columnsCount: 6, onTapFocus: nil)
                    .padding(10)
            }
            .frame(maxWidth: .infinity)
        }
    }

    // MARK: - U4 Persistent Recent 4~5-Slot Transit Strip (iPhone Portrait Both Sides!)

    private func recentTransitStrip(palette: NoirResolvedPalette) -> some View {
        let log = vm.activeBoardState.pub.travelLog
        let recent = Array(log.suffix(5))
        return HStack(spacing: 6) {
            Text(L10n.text("최근", "LOG", in: vm.language))
                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                .foregroundStyle(NoirColor.inkSecondary)

            if recent.isEmpty {
                Text(L10n.text("첫 운행 대기 중", "Awaiting Turn 1", in: vm.language))
                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    .foregroundStyle(NoirColor.inkSecondary)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 5) {
                        ForEach(recent, id: \.slot) { entry in
                            let stepTag: String? = entry.isDoubleMoveStep.map { $0 == 1 ? "2X①" : "2X②" }
                            if let nid = entry.revealedNode {
                                let sName = vm.activeBoardGraph.nodesById[nid]?.displayName(in: vm.language) ?? "#\(nid)"
                                Button {
                                    vm.focusOnStation(nid, withPing: true)
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("T\(entry.slot)")
                                        Text(ticketEmoji(entry.publicTicket))
                                        Text(sName)
                                            .fontWeight(.black)
                                            .lineLimit(1)
                                        if let stepTag {
                                            Text(stepTag)
                                                .foregroundStyle(Color(hex: palette.legalHex))
                                        }
                                    }
                                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 7)
                                    .frame(minHeight: 34)
                                    .background(Color(hex: palette.alertHex))
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                .buttonStyle(.plain)
                            } else {
                                HStack(spacing: 3) {
                                    Text("T\(entry.slot)")
                                        .foregroundStyle(NoirColor.inkSecondary)
                                    Text(ticketEmoji(entry.publicTicket))
                                    if let stepTag {
                                        Text(stepTag)
                                            .foregroundStyle(Color(hex: palette.legalHex))
                                    }
                                }
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .padding(.horizontal, 6)
                                .frame(minHeight: 34)
                                .noirCard(border: palette.ticketColor(entry.publicTicket).opacity(0.65), background: NoirColor.bgCard)
                            }
                        }
                    }
                }
            }

            Spacer(minLength: 2)

            Button {
                showMobileLogSheet = true
            } label: {
                HStack(spacing: 3) {
                    Image(systemName: "list.bullet.rectangle")
                    Text(L10n.text("전체", "All", in: vm.language))
                }
                .font(.system(size: 10.5, weight: .black))
                .foregroundStyle(NoirColor.taxiLight)
                .padding(.horizontal, 9)
                .frame(minHeight: 36)
                .noirCard(border: Color(hex: palette.taxiHex), background: NoirColor.bgCard)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.transitLogName(vm.language))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(NoirColor.bgDeep.opacity(0.96))
        .overlay(alignment: .top) { Divider().overlay(NoirColor.border) }
    }

    // MARK: - iPhone Slim Top HUD (Strict U2 Difficulty Assist Gating!)

    private func slimTopHUD(palette: NoirResolvedPalette) -> some View {
        HStack(spacing: 8) {
            Button {
                vm.returnToHome()
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(NoirColor.inkPrimary)
                    .padding(7)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }
            .accessibilityLabel(L10n.text("타이틀로 돌아가기", "Return to Title", in: vm.language))

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 6) {
                    Text(L10n.text("\(vm.displayedSlot)/\(vm.activeBoardState.pub.maxSlots)턴", "T\(vm.displayedSlot)/\(vm.activeBoardState.pub.maxSlots)", in: vm.language))
                        .font(.system(size: 13, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))
                    if vm.shouldShowCandidateCountHUD {
                        Text(L10n.text("후보 \(vm.belief.exactCandidates.count)곳", "\(vm.belief.exactCandidates.count) Spots", in: vm.language))
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(Color(hex: palette.corridorHex))
                    }
                    if let flex = vm.flexibleTurnCounts, vm.humanSide == .detectives {
                        Text(L10n.text("이동 \(flex.movable)/\(flex.unmoved)", "Move \(flex.movable)/\(flex.unmoved)", in: vm.language))
                            .font(.system(size: 9.5, weight: .black))
                            .foregroundStyle(Color(hex: palette.legalHex))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 1)
                            .noirCard(border: Color(hex: palette.legalHex).opacity(0.7), background: NoirColor.bgCard)
                    }
                }
                Text(nextRevealLabel)
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(NoirColor.inkSecondary)
            }

            Spacer()

            if vm.humanSide == .detectives && vm.isRadarAllowedByDifficulty && !vm.isTutorial {
                Button {
                    vm.userRadarEnabled.toggle()
                } label: {
                    Image(systemName: vm.userRadarEnabled ? "dot.radiowaves.left.and.right" : "eye.slash")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(vm.userRadarEnabled ? Color(hex: palette.corridorHex) : NoirColor.inkSecondary)
                        .padding(7)
                        .noirCard(border: vm.userRadarEnabled ? Color(hex: palette.corridorHex) : NoirColor.border, background: NoirColor.bgCard)
                }
                .accessibilityLabel(L10n.text("추리 레이더 토글", "Toggle Deduction Radar", in: vm.language))
            }

            Button {
                vm.openHowToPlay()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "questionmark.circle.fill")
                    Text(L10n.text("규칙", "Rules", in: vm.language))
                }
                .font(.system(size: 11.5, weight: .black))
                .foregroundStyle(Color(hex: palette.legalHex))
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .noirCard(border: Color(hex: palette.legalHex).opacity(0.75), background: NoirColor.bgCard)
            }
            .buttonStyle(.plain)

            Button {
                vm.showAudioSheet = true
            } label: {
                Image(systemName: "slider.horizontal.3")
                    .font(.system(size: 13))
                    .foregroundStyle(NoirColor.taxiLight)
                    .padding(7)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }
            .accessibilityLabel(L10n.text("사운드 및 설정", "Sound & Settings", in: vm.language))
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .bottom) { Divider().overlay(NoirColor.border) }
    }

    // MARK: - iPhone Thumb Bottom Action Dock

    private func iPhoneBottomDock(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 7) {
            if isViewingPastReplayFrame {
                HStack {
                    Text(L10n.text("리플레이 T\(vm.displayedSlot) 관전 중 · 종료 시점 지갑 숨김", "Replay T\(vm.displayedSlot) View · Final wallets hidden", in: vm.language))
                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                    Spacer()
                }
                .padding(.vertical, 6)
            } else if vm.humanSide == .phantom {
                PhantomControlPanel(vm: vm, onOpenAccessibleMoves: {
                    vm.showAccessibleMoveList = true
                })
            } else {
                HStack(spacing: 6) {
                    activeDetectiveMiniStrip(palette: palette)

                    if vm.isHumanTurn {
                        Button {
                            vm.showAccessibleMoveList = true
                        } label: {
                            VStack(spacing: 2) {
                                Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                    .font(.system(size: 14, weight: .bold))
                                Text(L10n.text("이동목록", "Moves", in: vm.language))
                                    .font(.system(size: 9.5, weight: .bold))
                            }
                            .foregroundStyle(Color(hex: palette.legalHex))
                            .padding(.horizontal, 8)
                            .frame(minHeight: 44)
                            .noirCard(border: Color(hex: palette.legalHex).opacity(0.8), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.text("가능한 목적지 목록 열기", "Open Accessible Move List", in: vm.language))
                    }
                }
                if !vm.isTutorial {
                    SketchpadToolbar(vm: vm)
                }
            }
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .top) { Divider().overlay(NoirColor.borderBright) }
    }

    private func activeDetectiveMiniStrip(palette: NoirResolvedPalette) -> some View {
        // Compact sizing so all 4 detectives remain cleanly scannable on 393pt iPhone width!
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                ForEach(vm.activeBoardState.pub.policeUnits) { unit in
                    let status = vm.unitTurnStatus(for: unit.index)
                    let isSelected = (status == .active)
                    let lowSub = vm.shouldShowSubwayWarning && unit.role == .detective && unit.wallet.subway <= 1

                    Button {
                        vm.selectOrFocusPoliceUnit(unit)
                    } label: {
                        HStack(spacing: 3) {
                            let unitAccent = NoirColor.unitColor(index: unit.index, role: unit.role)
                            ZStack {
                                Circle()
                                    .fill(unitAccent.opacity(0.26))
                                    .overlay(Circle().stroke(isSelected ? Color(hex: palette.legalHex) : unitAccent, lineWidth: 1.3))
                                PixelSpriteView(.pawns, col: PixelSpriteStore.shared.pawnCol(for: unit), row: isSelected ? 1 : 0, width: 14, height: 18)
                            }
                            .frame(width: 19, height: 19)
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 2) {
                                    let uStName = vm.activeBoardGraph.nodesById[unit.node]?.displayName(in: vm.language) ?? "#\(unit.node)"
                                    Text("\(DetectivePersona.label(unit.id, vm.language)) · \(uStName)")
                                        .font(.system(size: 9.5, weight: .black))
                                        .foregroundStyle(NoirColor.inkPrimary)
                                        .lineLimit(1)
                                        .minimumScaleFactor(0.75)
                                    unitStatusBadge(status, palette: palette)
                                    if lowSub {
                                        Text("⚠️S\(unit.wallet.subway)")
                                            .font(.system(size: 8.5, weight: .black, design: .monospaced))
                                            .foregroundStyle(Color(hex: palette.alertHex))
                                    }
                                }
                                if unit.role == .bobby {
                                    Text(vm.state.pub.patrolVariant?.restrictsSubway == true
                                         ? L10n.text("∞택버·🚇X", "∞TB·NoS", in: vm.language)
                                         : "∞ALL")
                                        .font(.system(size: 8, weight: .bold, design: .monospaced))
                                        .foregroundStyle(NoirColor.inkSecondary)
                                } else {
                                    Text("🚕\(unit.wallet.taxi)🚌\(unit.wallet.bus)🚇\(unit.wallet.subway)")
                                        .font(.system(size: 8, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(NoirColor.inkSecondary)
                                }
                            }
                        }
                        .padding(.horizontal, 5)
                        .padding(.vertical, 5)
                        .opacity(status == .completed ? 0.62 : 1.0)
                        .noirCard(
                            border: isSelected ? Color(hex: palette.legalHex) : (lowSub ? Color(hex: palette.alertHex) : NoirColor.border),
                            background: isSelected ? Color(hex: palette.legalHex).opacity(0.16) : NoirColor.bgCard
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    @ViewBuilder
    private func unitStatusBadge(_ status: PoliceUnitTurnStatus, palette: NoirResolvedPalette) -> some View {
        switch status {
        case .active:
            Text("●")
                .font(.system(size: 8, weight: .black))
                .foregroundStyle(Color(hex: palette.legalHex))
        case .movable:
            Text("○")
                .font(.system(size: 8, weight: .black))
                .foregroundStyle(Color(hex: palette.corridorHex))
        case .completed:
            Text("✓")
                .font(.system(size: 8.5, weight: .black))
                .foregroundStyle(NoirColor.line2Green)
        case .blocked:
            Text("⛔")
                .font(.system(size: 8))
        case .waiting:
            EmptyView()
        }
    }

    // MARK: - iPad Landscape Persistent Right Inspector Sidebar

    private func inspectorSidebar(palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 0) {
            HStack {
                Button {
                    vm.returnToHome()
                } label: {
                    Label(L10n.text("홈", "Home", in: vm.language), systemImage: "chevron.left")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(NoirColor.inkPrimary)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
                }
                Spacer()
                Text(L10n.text("\(vm.displayedSlot) / \(vm.activeBoardState.pub.maxSlots)턴", "TURN \(vm.displayedSlot) / \(vm.activeBoardState.pub.maxSlots)", in: vm.language))
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(hex: palette.taxiHex))
                Spacer()
                Button {
                    vm.openHowToPlay()
                } label: {
                    Image(systemName: "questionmark.circle")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Color(hex: palette.legalHex))
                        .frame(width: 34, height: 34)
                        .noirCard(border: Color(hex: palette.legalHex).opacity(0.75), background: NoirColor.bgCard)
                }
                .buttonStyle(.plain)

                Button {
                    vm.showAudioSheet = true
                } label: {
                    Image(systemName: "slider.horizontal.3")
                        .font(.system(size: 13))
                        .foregroundStyle(NoirColor.taxiLight)
                        .padding(7)
                        .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
                }
            }
            .padding(12)
            .overlay(alignment: .bottom) { Divider().overlay(NoirColor.border) }

            ScrollView {
                VStack(spacing: 11) {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(nextRevealLabel)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(NoirColor.inkSecondary)

                            if vm.shouldShowEntropyHUD {
                                Text(L10n.text(
                                    "후보역 \(vm.belief.exactCandidates.count)곳 · 엔트로피 \(String(format: "%.2f", vm.belief.entropyBits))b",
                                    "Candidates: \(vm.belief.exactCandidates.count) · Entropy \(String(format: "%.2f", vm.belief.entropyBits))b",
                                    in: vm.language
                                ))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color(hex: palette.corridorHex))
                            } else if vm.shouldShowCandidateCountHUD {
                                Text(L10n.text(
                                    "후보역 \(vm.belief.exactCandidates.count)곳 (균일 링)",
                                    "Candidates: \(vm.belief.exactCandidates.count) (Uniform Rings)",
                                    in: vm.language
                                ))
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color(hex: palette.corridorHex))
                            } else if vm.humanSide == .detectives && !vm.isInMicroEncounter {
                                Text(L10n.text("순수 추리 · 레이더 OFF (Lv.\(vm.difficulty.rawValue))", "Pure Deduction · Radar OFF (Lv.\(vm.difficulty.rawValue))", in: vm.language))
                                    .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(NoirColor.inkSecondary)
                            }
                        }
                        Spacer()
                        if vm.humanSide == .detectives && vm.isRadarAllowedByDifficulty && !vm.isTutorial {
                            Toggle(L10n.text("레이더", "Radar", in: vm.language), isOn: $vm.userRadarEnabled)
                                .labelsHidden()
                                .tint(Color(hex: palette.corridorHex))
                        }
                    }
                    .padding(10)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)

                    if vm.isHumanTurn {
                        Button {
                            vm.showAccessibleMoveList = true
                        } label: {
                            HStack {
                                Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                                Text(L10n.text("이동 가능한 역 목록 보기", "Browse All Legal Moves", in: vm.language))
                                    .font(.system(size: 11.5, weight: .bold))
                                Spacer()
                                Text("\(vm.currentHumanLegalDestinationSet.count)")
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                            }
                            .foregroundStyle(Color(hex: palette.legalHex))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                            .noirCard(border: Color(hex: palette.legalHex).opacity(0.65), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }

                    if isViewingPastReplayFrame {
                        Text(L10n.text(
                            "리플레이 과거 프레임 (T\(vm.displayedSlot)) 확인 중 — 종료 시점 위치·지갑 숨김",
                            "Viewing Replay Frame T\(vm.displayedSlot) — final positions & wallets hidden",
                            in: vm.language
                        ))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .noirCard(border: Color(hex: palette.shadowHex).opacity(0.6), background: NoirColor.bgCard)
                    } else {
                        if vm.humanSide == .phantom {
                            PhantomControlPanel(vm: vm, onOpenAccessibleMoves: nil)
                        } else {
                            if !vm.isTutorial {
                    SketchpadToolbar(vm: vm)
                }
                        }
                        SquadWalletsPanel(vm: vm)
                    }

                    TransitLogPanel(vm: vm, columnsCount: 4, onTapFocus: nil)
                }
                .padding(12)
            }
        }
    }

    // MARK: - Transport Choice Sheet (Scrollable Dynamic-Type-Safe!)

    private func transportPickerSheet(palette: NoirResolvedPalette) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    if let first = vm.pendingTransportChoices.first {
                        let stName = vm.activeBoardGraph.nodesById[first.targetNodeId]?.displayName(in: vm.language) ?? "#\(first.targetNodeId)"
                        Text(L10n.text(
                            "\(stName)(#\(first.targetNodeId)) 이동 수단 선택",
                            "Choose Ticket to \(stName) (#\(first.targetNodeId))",
                            in: vm.language
                        ))
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(NoirColor.inkPrimary)
                    }

                    let sheetSnap = vm.activePickerSnapshot
                    ForEach(vm.pendingTransportChoices) { choice in
                        Button {
                            vm.commitChoice(choice, expectedSnapshot: sheetSnap)
                        } label: {
                            HStack {
                                Circle()
                                    .fill(palette.transportColor(choice.transport))
                                    .frame(width: 12, height: 12)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(choice.transport.label(in: vm.language))
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(NoirColor.inkPrimary)
                                    if choice.triggersBusTransferWarning {
                                        Text(L10n.text(
                                            "⚠ 동일 구간 택시 가능 · 버스 선택 시 괴도 K에게 버스 +1 귀속!",
                                            "⚠ Taxi available · Bus transfers +1 Bus ticket to Phantom K!",
                                            in: vm.language
                                        ))
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(Color(hex: palette.taxiHex))
                                        .fixedSize(horizontal: false, vertical: true)
                                    }
                                    if choice.triggersLowSubwayWarning {
                                        Text(L10n.text(
                                            "🚨 마지막 지하철 티켓입니다! (S≤1 경고)",
                                            "🚨 Final Subway ticket! (S≤1 Alert)",
                                            in: vm.language
                                        ))
                                        .font(.system(size: 11, weight: .bold))
                                        .foregroundStyle(Color(hex: palette.alertHex))
                                        .fixedSize(horizontal: false, vertical: true)
                                    }
                                }
                                Spacer()
                                Image(systemName: "arrow.right.circle.fill")
                                    .foregroundStyle(palette.transportColor(choice.transport))
                            }
                            .padding(12)
                            .noirCard(border: palette.transportColor(choice.transport), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Color(hex: palette.bgTintHex))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("취소", "Cancel", in: vm.language)) {
                        vm.dismissTransientPickers()
                    }
                }
            }
        }
    }

    // MARK: - 2x Dense Hub Loupe Sheet (P0-1 Snapshot-Guarded!)

    private func hubLoupeSheet(palette: NoirResolvedPalette) -> some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 10) {
                    Text(L10n.text("🔍 밀집 환승 구역 확대 선택", "🔍 Dense Hub Station Picker", in: vm.language))
                        .font(.system(size: 15, weight: .black))
                        .foregroundStyle(Color(hex: palette.legalHex))

                    ForEach(vm.hubLoupeCandidates) { item in
                        Button {
                            vm.selectHubLoupeCandidate(item)
                        } label: {
                            HStack {
                                Text("#\(item.id)")
                                    .font(.system(size: 13, weight: .black, design: .monospaced))
                                    .foregroundStyle(item.isLegalDestination ? Color(hex: palette.legalHex) : NoirColor.inkSecondary)
                                Text(item.node.displayName(in: vm.language))
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(NoirColor.inkPrimary)
                                Spacer()
                                if item.isRecommended {
                                    Text(L10n.text("추천", "GUIDE", in: vm.language))
                                        .font(.system(size: 10, weight: .black))
                                        .foregroundStyle(NoirColor.bgDeep)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 3)
                                        .background(Color(hex: palette.legalHex))
                                        .clipShape(Capsule())
                                } else if item.isLegalDestination {
                                    Text(L10n.text("이동 선택", "SELECT MOVE", in: vm.language))
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundStyle(NoirColor.taxiLight)
                                } else {
                                    Text(L10n.text("위치 확인", "INSPECT", in: vm.language))
                                        .font(.system(size: 10, weight: .semibold))
                                        .foregroundStyle(NoirColor.inkSecondary)
                                }
                            }
                            .padding(12)
                            .noirCard(
                                border: item.isLegalDestination ? Color(hex: palette.legalHex) : NoirColor.border,
                                background: NoirColor.bgCard
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
            }
            .background(Color(hex: palette.bgTintHex))
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("닫기", "Close", in: vm.language)) {
                        vm.dismissTransientPickers()
                    }
                }
            }
        }
    }

    // MARK: - U8 Accessible Full Legal Move List Sheet (No Pinch-Zoom Required!)

    private func accessibleMoveListSheet(palette: NoirResolvedPalette) -> some View {
        let choices = vm.currentAccessibleMoveChoices()
        let snap = vm.currentSnapshot
        return NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 9) {
                    if choices.isEmpty {
                        Text(L10n.text("현재 차례에 선택 가능한 이동이 없습니다.", "No legal moves available right now.", in: vm.language))
                            .font(.system(size: 13))
                            .foregroundStyle(NoirColor.inkSecondary)
                    } else {
                        ForEach(choices) { choice in
                            let stName = vm.activeBoardGraph.nodesById[choice.targetNodeId]?.displayName(in: vm.language) ?? "#\(choice.targetNodeId)"
                            Button {
                                vm.commitChoice(choice, expectedSnapshot: snap)
                            } label: {
                                HStack(spacing: 10) {
                                    Text(transportEmoji(choice.transport))
                                        .font(.system(size: 17))
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(stName) (#\(choice.targetNodeId))")
                                            .font(.system(size: 14, weight: .bold))
                                            .foregroundStyle(NoirColor.inkPrimary)
                                        Text(choice.transport.label(in: vm.language))
                                            .font(.system(size: 11, weight: .semibold))
                                            .foregroundStyle(palette.transportColor(choice.transport))
                                    }
                                    Spacer()
                                    if choice.triggersLowSubwayWarning {
                                        Text("S≤1")
                                            .font(.system(size: 10, weight: .black, design: .monospaced))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color(hex: palette.alertHex))
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                    } else if choice.triggersBusTransferWarning {
                                        Text("⚠+1")
                                            .font(.system(size: 10, weight: .black, design: .monospaced))
                                            .foregroundStyle(NoirColor.bgDeep)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color(hex: palette.taxiHex))
                                            .clipShape(RoundedRectangle(cornerRadius: 4))
                                    }
                                    Image(systemName: "chevron.right")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundStyle(NoirColor.inkSecondary)
                                }
                                .padding(12)
                                .noirCard(border: palette.transportColor(choice.transport), background: NoirColor.bgCard)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
                .padding(14)
            }
            .background(Color(hex: palette.bgTintHex))
            .navigationTitle(L10n.text("이동 가능한 역 목록", "Legal Moves", in: vm.language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("닫기", "Done", in: vm.language)) {
                        vm.showAccessibleMoveList = false
                    }
                }
            }
        }
    }

    private func transportEmoji(_ t: TransportType) -> String {
        switch t {
        case .taxi: return "🚕"
        case .bus: return "🚌"
        case .subway: return "🚇"
        case .corridor: return "🌊"
        }
    }

    private func ticketEmoji(_ t: TicketType) -> String {
        switch t {
        case .taxi: return "🚕"
        case .bus: return "🚌"
        case .subway: return "🚇"
        case .black: return "🖤"
        }
    }

    private var nextRevealLabel: String {
        let slot = vm.displayedSlot
        if let next = vm.activeBoardState.pub.revealSlots.first(where: { $0 > slot }) {
            let diff = next - slot
            return L10n.text("다음 목격: \(next)턴 (\(diff)턴 후)", "Next Sighting: Turn \(next) (in \(diff))", in: vm.language)
        }
        return L10n.text("최종 목격 구간", "Final Sighting Window", in: vm.language)
    }
}

extension GameSessionViewModel {
    func radioText(_ event: InvestigationRules.Event) -> String {
        func station(_ node: Int) -> String { graph.nodesById[node]?.displayName(in: language) ?? "#\(node)" }
        switch event {
        case let .canvass(slot, origin, nearby):
            return "T\(slot) · \(station(origin)) · " + (nearby
                ? L10n.text("두 정거장 이내 감지", "K within two hops", in: language)
                : L10n.text("두 정거장 이내 없음", "No K within two hops", in: language))
        case let .checkpoint(slot, origin):
            return "T\(slot) · \(station(origin)) · " + L10n.text("검문 2턴", "Checkpoint for two turns", in: language)
        case let .alarm(slot, node):
            return "T\(slot) · \(station(node)) · " + L10n.text("검문 경보!", "Checkpoint alarm!", in: language)
        }
    }
}

private struct InvestigationHUD: View {
    let vm: GameSessionViewModel
    private func tr(_ ko: String, _ en: String) -> String { L10n.text(ko, en, in: vm.language) }

    private func bulletin(_ pub: PublicGameState) -> String {
        var lines: [String] = []
        if pub.slot <= 1 {
            lines.append(pub.escapeGateOpenSlot == nil ? DetectivePersona.member("D1", vm.language).line
                         : tr("동대구역과 서대구역을 지켜라.", "Guard Dongdaegu and Seodaegu."))
        }
        if pub.maxSlots - pub.slot == 5 { lines.append(tr("5턴 남았다!", "Five turns left!")) }
        if let opening = pub.escapeGateOpenSlot {
            lines.append(pub.gatesOpen ? tr("🚨 탈출구 개방됨!", "🚨 Gates open!")
                : tr("탈출구 개방까지 \(opening - pub.slot)턴", "Gates in \(opening - pub.slot) turns"))
        }
        if let event = pub.investigation?.radioLog.last {
            switch event {
            case let .alarm(slot, _) where slot == pub.slot,
                 let .canvass(slot, _, _) where slot == pub.slot,
                 let .checkpoint(slot, _) where slot == pub.slot:
                lines.append(vm.radioText(event))
            default: break
            }
        }
        if pub.lastRevealedSlot == pub.slot, pub.slot > 0, let node = pub.lastRevealedNode,
           let station = vm.graph.nodesById[node] {
            lines.append(station.displayName(in: vm.language) + tr(" 목격!", " sighting!"))
        }
        return lines.joined(separator: " · ")
    }

    var body: some View {
        let pub = vm.state.pub
        let message = bulletin(pub)
        VStack(spacing: 0) {
            HStack(spacing: 6) {
                if !message.isEmpty {
                    Text(tr("본부장 무전 · ", "HQ · ") + message)
                        .font(.caption.bold()).foregroundStyle(NoirColor.taxiLight)
                        .lineLimit(2).minimumScaleFactor(0.8).allowsHitTesting(false)
                }
                Spacer(minLength: 0)
                ChiefButton(vm: vm)
            }
            .padding(.horizontal, 8)
            if let rules = pub.investigation, let unit = vm.activeDetectiveUnitIndex.map({ pub.policeUnits[$0] }) ?? pub.policeUnits.first {
                HStack {
                    Text(DetectivePersona.label(unit.id, vm.language))
                    Button("🔍 " + tr("탐문", "Canvass") + " (\(rules.canvasses))") { vm.investigate(.canvass) }
                        .disabled(rules.canvasses == 0)
                        .accessibilityHint(tr("두 정거장 이내에 괴도 K가 있는지 확인합니다.", "Check for K within two hops."))
                    Button("🛡️ " + tr("검문", "Checkpoint") + " (\(rules.checkpoints))") { vm.investigate(.checkpoint) }
                        .disabled(rules.checkpoints == 0 || rules.expiresAfter[unit.node] != nil)
                        .accessibilityHint(tr("현재 역에서 두 턴 동안 검문합니다.", "Monitor this station for two turns."))
                }
                .font(.caption.bold()).lineLimit(1).minimumScaleFactor(0.75)
                .buttonStyle(.bordered).disabled(!vm.isHumanTurn)
                .opacity(vm.activeDetectiveUnitIndex == nil ? 0 : 1)
                .frame(minHeight: 44)
            }
        }
        .foregroundStyle(NoirColor.inkPrimary)
        .frame(maxWidth: .infinity).background(NoirColor.bgPanel)
    }
}

struct ChiefButton: View {
    let vm: GameSessionViewModel
    var masked = false
    @State private var brief: HQMediationAdvice?
    @State private var deferredStation: Int?

    private func tr(_ ko: String, _ en: String) -> String { L10n.text(ko, en, in: vm.language) }

    var body: some View {
        Button {
            brief = HQMediatorEngine.advise(graph: vm.graph, publicState: vm.state.pub,
                                             belief: vm.belief, language: vm.language)
        } label: {
            Text(tr("📻 본부장 중재", "📻 Chief"))
                .font(.caption.bold()).foregroundStyle(NoirColor.taxiLight)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(NoirColor.bgCard, in: Capsule())
                .overlay(Capsule().stroke(NoirColor.borderBright))
                .frame(minHeight: 40)
        }
        .buttonStyle(.plain)
        .popover(isPresented: Binding(get: { brief != nil }, set: { if !$0 { brief = nil } })) {
            if let advice = brief {
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .top) {
                        Text("📻 " + advice.headline).font(.headline).foregroundStyle(NoirColor.taxiLight)
                        Spacer()
                        Button { brief = nil } label: {
                            Image(systemName: "xmark.circle.fill").font(.title2)
                        }.accessibilityLabel(tr("닫기", "Close"))
                    }
                    Text(advice.body).font(.subheadline).fixedSize(horizontal: false, vertical: true)
                    if let id = advice.focusStationId {
                        Button {
                            brief = nil
                            if masked { deferredStation = id } else { vm.focusOnStation(id) }
                        } label: {
                            Label(tr("해당 역 보기", "View station"), systemImage: "scope")
                                .font(.subheadline.bold()).frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        if masked {
                            Text(tr("커튼을 열면 해당 역을 보여 드려요.", "The station comes into view after Hold-to-Peek."))
                                .font(.caption)
                        }
                    }
                }
                .foregroundStyle(NoirColor.inkPrimary)
                .padding(16).frame(width: 292)
                .rotationEffect(.degrees(vm.route == .cafeTable && vm.tableSession?.activeSeat()?.rotated180 == true ? 180 : 0))
                .presentationBackground(NoirColor.bgPanel)
                .presentationCompactAdaptation(.popover)
            }
        }
        .onChange(of: vm.matchRevision) { _, _ in
            brief = nil
            deferredStation = nil
        }
        .onChange(of: masked) { _, hidden in
            brief = nil
            if !hidden, let id = deferredStation {
                deferredStation = nil
                vm.focusOnStation(id)
            }
        }
    }
}
