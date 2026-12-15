import SwiftUI
import BOKKICityData
import BOKKICore

public struct MatchView: View {
    @Bindable public var vm: GameSessionViewModel
    @State private var showMobileLogSheet: Bool = false

    public var body: some View {
        let pal = vm.resolvedPalette
        GeometryReader { geo in
            let isWideIPad = geo.size.width >= 679

            ZStack {
                Color(hex: pal.bgTintHex).ignoresSafeArea()

                if isWideIPad {
                    // iPad 68% SpriteKit Pixel Noir Map + 32% Persistent Inspector
                    HStack(spacing: 0) {
                        mapStage(palette: pal)
                            .frame(width: geo.size.width * 0.68)

                        Divider().overlay(NoirColor.borderBright)

                        inspectorSidebar(palette: pal)
                            .frame(width: geo.size.width * 0.32)
                            .background(NoirColor.bgPanel)
                    }
                } else {
                    // iPhone Fullscreen Map + Slim Top HUD + Recent-5 Strip + Bottom Thumb Dock
                    VStack(spacing: 0) {
                        slimTopHUD(palette: pal)
                        mapStage(palette: pal)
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
                            TransitLogPanel(vm: vm) {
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

    private var isViewingPastReplayFrame: Bool {
        vm.isViewingPastReplayFrame
    }

    // MARK: - Map Stage with Floating Banners & U3 Inline 44pt Ring Picker

    private func mapStage(palette: NoirResolvedPalette) -> some View {
        GeometryReader { stageGeo in
            ZStack(alignment: .top) {
                DaeguNoirMapView(viewModel: vm)
                    .ignoresSafeArea(edges: .horizontal)

                // U3: 44pt+ Inline Multi-Transport Ring Picker positioned near tapped station!
                if vm.showInlineRingPicker && !vm.pendingTransportChoices.isEmpty {
                    Color.black.opacity(0.28)
                        .ignoresSafeArea()
                        .onTapGesture {
                            vm.dismissTransientPickers()
                        }

                    inlineTransportRingOverlay(in: stageGeo.size, palette: palette)
                }

                VStack(spacing: 7) {
                    // Top floating badges
                    HStack(spacing: 7) {
                        if vm.isInMicroEncounter {
                            Label(
                                L10n.text("⚡ 조우 미니 추격전 진행 중", "⚡ MICRO ENCOUNTER ACTIVE", in: vm.language),
                                systemImage: "exclamationmark.triangle.fill"
                            )
                            .font(.system(size: 11, weight: .black))
                            .foregroundStyle(NoirColor.bgDeep)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(hex: palette.legalHex))
                            .clipShape(Capsule())
                        } else if vm.isExperimentalCustomMatch {
                            Text(L10n.text("🧪 실험 모드 (전적 제외)", "🧪 LAB (UNRANKED)", in: vm.language))
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color(hex: palette.shadowHex))
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .noirCard(border: Color(hex: palette.shadowHex), background: NoirColor.bgDeep.opacity(0.9))
                        }

                        if let sighted = vm.displayedSighting {
                            let stName = vm.activeBoardGraph.nodesById[sighted.nodeId]?.displayName(in: vm.language) ?? "#\(sighted.nodeId)"
                            Button {
                                vm.focusOnStation(sighted.nodeId, withPing: true)
                            } label: {
                                HStack(spacing: 5) {
                                    Image(systemName: "scope")
                                    Text(L10n.text(
                                        "목격 \(sighted.slot)턴 · #\(sighted.nodeId) \(stName)",
                                        "Sighted T\(sighted.slot) · #\(sighted.nodeId) \(stName)",
                                        in: vm.language
                                    ))
                                }
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(Color(hex: palette.alertHex).opacity(0.94))
                                .clipShape(Capsule())
                            }
                            .accessibilityLabel(L10n.text("마지막 목격 위치로 지도 이동", "Focus map on last sighting", in: vm.language))
                        }

                        Spacer()

                        if vm.isAIThinking {
                            HStack(spacing: 6) {
                                ProgressView().tint(Color(hex: palette.taxiHex)).scaleEffect(0.75)
                                Text(L10n.text("추리 중...", "Thinking...", in: vm.language))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundStyle(NoirColor.taxiLight)
                            }
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .noirCard(border: Color(hex: palette.taxiHex), background: NoirColor.bgDeep.opacity(0.9))
                        }
                    }
                    .padding(.horizontal, 10)
                    .padding(.top, 8)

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
                        .padding(10)
                        .noirCard(border: Color(hex: palette.alertHex), background: NoirColor.bgDeep.opacity(0.95))
                        .padding(.horizontal, 10)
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
                        .padding(10)
                        .noirCard(border: Color(hex: palette.alertHex), background: NoirColor.bgDeep.opacity(0.95))
                        .padding(.horizontal, 10)
                    } else if let coach = vm.tutorialCoach {
                        TutorialCoachCard(vm: vm, coach: coach)
                            .padding(.horizontal, 10)
                    } else if let banner = vm.statusBannerText {
                        Text(banner)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(NoirColor.inkPrimary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .noirCard(border: NoirColor.borderBright, background: NoirColor.bgDeep.opacity(0.9))
                            .padding(.horizontal, 10)
                    }

                    Spacer()

                    if vm.isMatchFinished {
                        PostGameReplayCard(vm: vm)
                            .padding(10)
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
                Text("#\(targetId) \(stName)")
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

    // MARK: - U4 Persistent Recent 4~5-Slot Transit Strip (iPhone Both Sides!)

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
                                Button {
                                    vm.focusOnStation(nid, withPing: true)
                                } label: {
                                    HStack(spacing: 3) {
                                        Text("T\(entry.slot)")
                                        Text(ticketEmoji(entry.publicTicket))
                                        Text("#\(nid)")
                                            .fontWeight(.black)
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
                    Text("SLOT \(vm.displayedSlot)/\(vm.activeBoardState.pub.maxSlots)")
                        .font(.system(size: 13, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))
                    if vm.shouldShowCandidateCountHUD {
                        Text("|B| \(vm.belief.exactCandidates.count)")
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color(hex: palette.corridorHex))
                    }
                    if let flex = vm.flexibleTurnCounts, vm.humanSide == .detectives {
                        Text(L10n.text("가능 \(flex.movable)/\(flex.unmoved)", "Move \(flex.movable)/\(flex.unmoved)", in: vm.language))
                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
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

            if vm.humanSide == .detectives && vm.isRadarAllowedByDifficulty {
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
                HStack(spacing: 7) {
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
                            .padding(.horizontal, 9)
                            .frame(minHeight: 44)
                            .noirCard(border: Color(hex: palette.legalHex).opacity(0.8), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.text("가능한 목적지 목록 열기", "Open Accessible Move List", in: vm.language))
                    }
                }
                SketchpadToolbar(vm: vm)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .top) { Divider().overlay(NoirColor.borderBright) }
    }

    private func activeDetectiveMiniStrip(palette: NoirResolvedPalette) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(vm.activeBoardState.pub.policeUnits) { unit in
                    let status = vm.unitTurnStatus(for: unit.index)
                    let isSelected = (status == .active)
                    let lowSub = vm.shouldShowSubwayWarning && unit.role == .detective && unit.wallet.subway <= 1

                    Button {
                        vm.selectOrFocusPoliceUnit(unit)
                    } label: {
                        HStack(spacing: 5) {
                            PixelSpriteView(.pawns, col: PixelSpriteStore.shared.pawnCol(for: unit), row: isSelected ? 1 : 0, width: 16, height: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                HStack(spacing: 3) {
                                    Text("\(unit.id) #\(unit.node)")
                                        .font(.system(size: 11, weight: .black, design: .monospaced))
                                        .foregroundStyle(NoirColor.inkPrimary)
                                    unitStatusBadge(status, palette: palette)
                                    if lowSub {
                                        Text("⚠️S\(unit.wallet.subway)")
                                            .font(.system(size: 9, weight: .black, design: .monospaced))
                                            .foregroundStyle(Color(hex: palette.alertHex))
                                    }
                                }
                                if unit.role == .bobby {
                                    Text(vm.state.pub.patrolVariant?.restrictsSubway == true
                                         ? L10n.text("∞ 🚕🚌 · 🚇금지", "∞ 🚕🚌 · No Sub", in: vm.language)
                                         : "∞ ALL")
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundStyle(NoirColor.inkSecondary)
                                } else {
                                    Text("🚕\(unit.wallet.taxi) 🚌\(unit.wallet.bus) 🚇\(unit.wallet.subway)")
                                        .font(.system(size: 9, weight: .semibold, design: .monospaced))
                                        .foregroundStyle(NoirColor.inkSecondary)
                                }
                            }
                        }
                        .padding(.horizontal, 8)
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
                .font(.system(size: 8.5, weight: .black))
                .foregroundStyle(Color(hex: palette.legalHex))
        case .movable:
            Text("○")
                .font(.system(size: 8.5, weight: .black))
                .foregroundStyle(Color(hex: palette.corridorHex))
        case .completed:
            Text("✓")
                .font(.system(size: 9, weight: .black))
                .foregroundStyle(NoirColor.line2Green)
        case .blocked:
            Text("⛔")
                .font(.system(size: 8.5))
        case .waiting:
            EmptyView()
        }
    }

    // MARK: - iPad Persistent Right Inspector Sidebar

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
                Text("SLOT \(vm.displayedSlot) / \(vm.activeBoardState.pub.maxSlots)")
                    .font(.system(size: 14, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(hex: palette.taxiHex))
                Spacer()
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
                    // Header metrics (strict U2 radar gating!)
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
                        if vm.humanSide == .detectives && vm.isRadarAllowedByDifficulty {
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
                            SketchpadToolbar(vm: vm)
                        }
                        SquadWalletsPanel(vm: vm)
                    }

                    TransitLogPanel(vm: vm, onTapFocus: nil)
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
                            "#\(first.targetNodeId) \(stName) 이동 수단 선택",
                            "Choose Ticket to #\(first.targetNodeId) \(stName)",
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
                                        Text("#\(choice.targetNodeId) \(stName)")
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
