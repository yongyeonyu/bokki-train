import SwiftUI
import BOKKICityData
import BOKKICore
import BOKKIDeduction
import BOKKIPixelRenderer

// MARK: - Case 0 Guided Coach Banner

public struct TutorialCoachCard: View {
    public let vm: GameSessionViewModel
    public let coach: TutorialCoachPrompt

    public var body: some View {
        let pal = vm.resolvedPalette
        HStack(spacing: 10) {
            PixelSpriteView(.portraits, col: coach.stepNumber == 3 ? 1 : 0, row: 0, width: 42, height: 42)
                .clipShape(RoundedRectangle(cornerRadius: 6))
                .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: pal.legalHex), lineWidth: 1.5))

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 8) {
                    Text(coach.badgeKo)
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: pal.legalHex))
                    Spacer()
                    Button {
                        vm.openHowToPlay()
                    } label: {
                        Text(L10n.text("? 규칙", "? Rules", in: vm.language))
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(Color(hex: pal.corridorHex))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .noirCard(border: Color(hex: pal.corridorHex).opacity(0.75), background: NoirColor.bgCard)
                    }
                    .buttonStyle(.plain)
                    Button(L10n.text("건너뛰기", "Skip", in: vm.language)) {
                        vm.returnToHome()
                    }
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(NoirColor.inkSecondary)
                }
                Text(coach.headlineKo)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(NoirColor.inkPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(10)
        .noirCard(border: Color(hex: pal.legalHex), background: NoirColor.bgDeep.opacity(0.94))
    }
}

// MARK: - Squad Wallets Panel (P1-2 Free Coop Statuses & P1-3 Difficulty-Gated Warnings)

public struct SquadWalletsPanel: View {
    @Bindable public var vm: GameSessionViewModel

    public var body: some View {
        let pal = vm.resolvedPalette
        let allowSubWarn = vm.shouldShowSubwayWarning

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.text("수사대 현황 & 티켓", "Squad Status & Tickets", in: vm.language))
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(NoirColor.inkPrimary)
                Spacer()
                if vm.shouldShowPhantomLiveWallet {
                    Text(L10n.text(
                        "괴도 K 잔여: 🖤\(vm.activeBoardState.pub.mrXWallet.black) ⚡\(vm.activeBoardState.pub.mrXWallet.doubleMove)",
                        "Phantom K: 🖤\(vm.activeBoardState.pub.mrXWallet.black) ⚡\(vm.activeBoardState.pub.mrXWallet.doubleMove)",
                        in: vm.language
                    ))
                    .font(.system(size: 10, weight: .bold, design: .monospaced))
                    .foregroundStyle(Color(hex: pal.shadowHex))
                } else {
                    Text(L10n.text("원본 기록표 전용 (Lv.\(vm.difficulty.rawValue))", "Raw Logbook Only (Lv.\(vm.difficulty.rawValue))", in: vm.language))
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(NoirColor.inkSecondary)
                }
            }

            if let flex = vm.flexibleTurnCounts, vm.humanSide == .detectives {
                Text(L10n.text(
                    "자유 협동 턴: 이동 가능 \(flex.movable)명 · 미이동 \(flex.unmoved)명",
                    "Free Coop Turn: \(flex.movable) movable · \(flex.unmoved) remaining",
                    in: vm.language
                ))
                .font(.system(size: 10, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(hex: pal.legalHex))
            }

            ForEach(vm.activeBoardState.pub.policeUnits) { unit in
                let status = vm.unitTurnStatus(for: unit.index)
                let isSelected = (status == .active)
                let lowSub = allowSubWarn && unit.role == .detective && unit.wallet.subway <= 1
                let stName = vm.activeBoardGraph.nodesById[unit.node]?.displayName(in: vm.language) ?? "#\(unit.node)"

                Button {
                    vm.selectOrFocusPoliceUnit(unit)
                } label: {
                    HStack(spacing: 8) {
                        let unitAccent = NoirColor.unitColor(index: unit.index, role: unit.role)
                        ZStack {
                            Circle()
                                .fill(unitAccent.opacity(0.26))
                                .overlay(Circle().stroke(isSelected ? Color(hex: pal.legalHex) : unitAccent, lineWidth: 1.6))
                            PixelSpriteView(.pawns, col: PixelSpriteStore.shared.pawnCol(for: unit), row: isSelected ? 1 : 0, width: 22, height: 28)
                        }
                        .frame(width: 31, height: 31)
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(spacing: 5) {
                                Text(DetectivePersona.label(unit.id, vm.language))
                                    .accessibilityHint(DetectivePersona.member(unit.id, vm.language).role)
                                    .lineLimit(1).minimumScaleFactor(0.7)
                                    .font(.system(size: 12, weight: .black, design: .monospaced))
                                    .foregroundStyle(NoirColor.unitColor(index: unit.index, role: unit.role))
                                Text("\(stName) (#\(unit.node))")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(NoirColor.inkPrimary)
                                    .lineLimit(1)
                                Spacer(minLength: 2)
                                statusPill(status, palette: pal)
                            }
                            if unit.role == .bobby {
                                Text(vm.state.pub.patrolVariant?.restrictsSubway == true
                                     ? L10n.text("∞ 택시·버스 · 지하철 금지", "∞ Taxi/Bus · No Subway", in: vm.language)
                                     : L10n.text("∞ 전 수단 (비귀속)", "∞ Unlimited (Non-Transfer)", in: vm.language))
                                    .font(.system(size: 10, weight: .semibold, design: .monospaced))
                                    .foregroundStyle(NoirColor.inkSecondary)
                            } else {
                                HStack(spacing: 8) {
                                    Text("🚕 \(unit.wallet.taxi)").foregroundStyle(Color(hex: pal.taxiHex))
                                    Text("🚌 \(unit.wallet.bus)").foregroundStyle(Color(hex: pal.busHex))
                                    Text("🚇 \(unit.wallet.subway)")
                                        .foregroundStyle(lowSub ? Color(hex: pal.alertHex) : Color(hex: pal.subwayHex))
                                    if lowSub {
                                        Text("⚠️ S≤1")
                                            .font(.system(size: 9, weight: .black, design: .monospaced))
                                            .foregroundStyle(.white)
                                            .padding(.horizontal, 4)
                                            .padding(.vertical, 1)
                                            .background(Color(hex: pal.alertHex))
                                            .clipShape(RoundedRectangle(cornerRadius: 3))
                                    }
                                }
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                            }
                        }
                    }
                    .padding(8)
                    .opacity(status == .completed ? 0.65 : 1.0)
                    .noirCard(
                        border: isSelected ? Color(hex: pal.legalHex) : NoirColor.border,
                        background: isSelected ? Color(hex: pal.legalHex).opacity(0.14) : NoirColor.bgCard
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(10)
        .noirCard(border: NoirColor.border, background: NoirColor.bgPanel)
    }

    @ViewBuilder
    private func statusPill(_ status: PoliceUnitTurnStatus, palette: NoirResolvedPalette) -> some View {
        switch status {
        case .active:
            Text(L10n.text("차례", "TURN", in: vm.language))
                .font(.system(size: 8.5, weight: .black, design: .monospaced))
                .foregroundStyle(NoirColor.bgDeep)
                .padding(.horizontal, 4)
                .padding(.vertical, 1)
                .background(Color(hex: palette.legalHex))
                .clipShape(RoundedRectangle(cornerRadius: 3))
        case .movable:
            Text(L10n.text("가능", "READY", in: vm.language))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(hex: palette.corridorHex))
        case .completed:
            Text(L10n.text("완료", "DONE", in: vm.language))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(NoirColor.line2Green)
        case .blocked:
            Text(L10n.text("막힘", "BLOCKED", in: vm.language))
                .font(.system(size: 8.5, weight: .bold, design: .monospaced))
                .foregroundStyle(Color(hex: palette.alertHex))
        case .waiting:
            EmptyView()
        }
    }
}

// MARK: - Transit Log Panel (U8 High-Contrast Non-Dimmed Cells + Clickable Sighting Stamps!)

public struct TransitLogPanel: View {
    public let vm: GameSessionViewModel
    public var columnsCount: Int = 4
    public let onTapFocus: (() -> Void)?

    public init(vm: GameSessionViewModel, columnsCount: Int = 4, onTapFocus: (() -> Void)? = nil) {
        self.vm = vm
        self.columnsCount = columnsCount
        self.onTapFocus = onTapFocus
    }

    public var body: some View {
        let pal = vm.resolvedPalette
        VStack(alignment: .leading, spacing: 8) {
            if let log = vm.state.pub.investigation?.radioLog, !log.isEmpty {
                DisclosureGroup(L10n.text("본부장 무전", "HQ Radio", in: vm.language)) {
                    ForEach(log.indices, id: \.self) { index in
                        Text(vm.radioText(log[index])).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .font(.caption).foregroundStyle(NoirColor.inkPrimary)
            }
            HStack {
                Text(vm.isInMicroEncounter
                     ? L10n.text("조우 미니 운행표", "Micro Encounter Log", in: vm.language)
                     : L10n.transitLogName(vm.language))
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(NoirColor.inkPrimary)
                Spacer()
                Text(L10n.text("목격 도장 탭 → 지도 포커싱", "Tap sighting stamp → Focus map", in: vm.language))
                    .font(.system(size: 9.5, weight: .semibold))
                    .foregroundStyle(NoirColor.inkSecondary)
            }

            let tableProj = (vm.route == .cafeTable) ? vm.tableSession?.visibleProjection() : nil
            let maxSlots = max(1, tableProj?.maxSlots ?? vm.activeBoardState.pub.maxSlots)
            let logEntries = tableProj?.travelLog ?? vm.activeBoardState.pub.travelLog
            let revealSlots = tableProj?.revealSlots ?? vm.activeBoardState.pub.revealSlots

            let columns = Array(repeating: GridItem(.flexible(), spacing: 5), count: max(3, columnsCount))
            LazyVGrid(columns: columns, spacing: 6) {
                ForEach(1...maxSlots, id: \.self) { slot in
                    let entry = logEntries.first(where: { $0.slot == slot })
                    let isRevealSlot = revealSlots.contains(slot) || entry?.isRevealSlot == true
                    let revealedNode = entry?.revealedNode

                    if let nid = revealedNode {
                        let sName = vm.activeBoardGraph.nodesById[nid]?.displayName(in: vm.language) ?? "#\(nid)"
                        Button {
                            vm.focusOnStation(nid, withPing: true)
                            onTapFocus?()
                        } label: {
                            slotCell(slot: slot, entry: entry, isRevealSlot: isRevealSlot, revealedNode: nid, palette: pal)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(L10n.text("\(slot)턴 목격 \(sName)(#\(nid)) 역으로 이동", "Focus Turn \(slot) sighting at \(sName) (#\(nid))", in: vm.language))
                    } else {
                        // Non-button card so SwiftUI never applies disabled opacity dimming!
                        slotCell(slot: slot, entry: entry, isRevealSlot: isRevealSlot, revealedNode: nil, palette: pal)
                    }
                }
            }
        }
        .padding(10)
        .noirCard(border: NoirColor.border, background: NoirColor.bgPanel)
    }

    private func slotCell(slot: Int, entry: TravelLogEntry?, isRevealSlot: Bool, revealedNode: Int?, palette: NoirResolvedPalette) -> some View {
        VStack(spacing: 2) {
            HStack(spacing: 2) {
                Text("\(slot)")
                    .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                    .foregroundStyle(isRevealSlot ? Color(hex: palette.alertHex) : NoirColor.inkSecondary)
                if let step = entry?.isDoubleMoveStep {
                    Text(step == 1 ? "2X①" : "2X②")
                        .font(.system(size: 8, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.legalHex))
                }
            }
            if let entry {
                Text(ticketEmoji(entry.publicTicket))
                    .font(.system(size: 13))
                if let nid = revealedNode {
                    let sName = vm.activeBoardGraph.nodesById[nid]?.displayName(in: vm.language) ?? "#\(nid)"
                    Text(sName)
                        .font(.system(size: 9.5, weight: .black))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.65)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 1)
                        .background(Color(hex: palette.alertHex))
                        .clipShape(RoundedRectangle(cornerRadius: 3))
                } else {
                    Text(entry.publicTicket.label(in: vm.language))
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(palette.ticketColor(entry.publicTicket))
                        .lineLimit(1)
                }
            } else {
                Text(isRevealSlot ? "📍" : "·")
                    .font(.system(size: 11))
                    .foregroundStyle(NoirColor.borderBright)
            }
        }
        .frame(maxWidth: .infinity)
        .frame(minHeight: 52)
        .padding(.vertical, 3)
        .noirCard(
            border: revealedNode != nil ? Color(hex: palette.alertHex)
                : (entry != nil ? palette.ticketColor(entry!.publicTicket).opacity(0.7)
                   : (isRevealSlot ? Color(hex: palette.alertHex).opacity(0.55) : NoirColor.border)),
            background: entry != nil ? NoirColor.bgCard : NoirColor.bgDeep.opacity(0.6)
        )
    }

    private func ticketEmoji(_ t: TicketType) -> String {
        switch t {
        case .taxi: return "🚕"
        case .bus: return "🚌"
        case .subway: return "🚇"
        case .black: return "🖤"
        }
    }
}

// MARK: - PT-01 & P1-1 Phantom K Tactical Toggles

public struct PhantomControlPanel: View {
    @Bindable public var vm: GameSessionViewModel
    public let onOpenAccessibleMoves: (() -> Void)?

    public var body: some View {
        let pal = vm.resolvedPalette
        let w = vm.activeBoardState.pub.mrXWallet
        let curId = vm.activeBoardState.secret.currentNode
        let curName = vm.activeBoardGraph.nodesById[curId]?.displayName(in: vm.language) ?? "#\(curId)"

        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Button {
                    vm.focusOnStation(curId, withPing: true)
                } label: {
                    HStack(spacing: 8) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 7)
                                .fill(Color(hex: 0x3B0764))
                                .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color(hex: 0xF0ABFC), lineWidth: 1.6))
                            PixelSpriteView(.pawns, col: 7, row: 1, width: 22, height: 28)
                        }
                        .frame(width: 32, height: 32)
                        VStack(alignment: .leading, spacing: 1) {
                            HStack(spacing: 4) {
                                Text("\(L10n.phantomName(vm.language)) · \(curName)(#\(curId))")
                                    .font(.system(size: 12, weight: .black))
                                    .foregroundStyle(Color(hex: 0xF0ABFC))
                                Image(systemName: "scope")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Color(hex: 0xF0ABFC).opacity(0.85))
                            }
                            Text("🚕\(w.taxi) 🚌\(w.bus) 🚇\(w.subway) 🖤\(w.black) ⚡2X:\(w.doubleMove)")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(NoirColor.inkSecondary)
                        }
                    }
                }
                .buttonStyle(.plain)
                Spacer()
                if let wp = vm.state.secret.waypoint, vm.isExperimentalCustomMatch {
                    let cleared = vm.state.secret.waypointCleared == true
                    let wpName = vm.activeBoardGraph.nodesById[wp]?.displayName(in: vm.language) ?? "#\(wp)"
                    Text(cleared ? "✅ \(wpName)" : "🎯 \(wpName)")
                        .font(.system(size: 10, weight: .black, design: .monospaced))
                        .foregroundStyle(cleared ? NoirColor.line2Green : Color(hex: pal.legalHex))
                }
                if let onOpen = onOpenAccessibleMoves, vm.isHumanTurn {
                    Button {
                        onOpen()
                    } label: {
                        Text(L10n.text("이동목록", "Moves", in: vm.language))
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(Color(hex: pal.legalHex))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .noirCard(border: Color(hex: pal.legalHex).opacity(0.8), background: NoirColor.bgCard)
                    }
                    .buttonStyle(.plain)
                }
            }

            if vm.isInExpressSecondStep {
                // P1-1 Locked 2X Step 2 banner!
                HStack(spacing: 8) {
                    Text(L10n.text("⚡ 급행 2/2 · 두 번째 이동 필수", "⚡ Express 2/2 · Mandatory 2nd Move", in: vm.language))
                        .font(.system(size: 11.5, weight: .black))
                        .foregroundStyle(NoirColor.bgDeep)
                    Spacer()
                    if vm.mustUseShadowPassNow {
                        Text(L10n.text("🖤 암행 필수", "🖤 Shadow Only", in: vm.language))
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(hex: pal.shadowHex))
                            .clipShape(RoundedRectangle(cornerRadius: 4))
                    } else if vm.canToggleShadowPass {
                        Button {
                            vm.phantomUseShadowPass.toggle()
                        } label: {
                            Text("🖤 \(L10n.shadowPassName(vm.language))")
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundStyle(vm.phantomUseShadowPass ? .white : NoirColor.bgDeep)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(vm.phantomUseShadowPass ? Color(hex: pal.shadowHex) : NoirColor.bgDeep.opacity(0.2))
                                .clipShape(RoundedRectangle(cornerRadius: 5))
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(Color(hex: pal.legalHex))
                .clipShape(RoundedRectangle(cornerRadius: 6))
            } else {
                HStack(spacing: 8) {
                    Button {
                        vm.phantomUseShadowPass.toggle()
                    } label: {
                        HStack(spacing: 4) {
                            Text("🖤")
                            Text(vm.mustUseShadowPassNow
                                 ? L10n.text("암행 필수", "Shadow Required", in: vm.language)
                                 : L10n.shadowPassName(vm.language))
                                .font(.system(size: 11, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle((vm.phantomUseShadowPass || vm.mustUseShadowPassNow) ? NoirColor.bgDeep : Color(hex: pal.shadowHex))
                        .background((vm.phantomUseShadowPass || vm.mustUseShadowPassNow) ? Color(hex: pal.shadowHex) : NoirColor.bgCard)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: pal.shadowHex), lineWidth: 1.5))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .disabled(!vm.canToggleShadowPass)
                    .opacity((vm.canToggleShadowPass || vm.mustUseShadowPassNow) ? 1 : 0.45)

                    Button {
                        vm.phantomUseExpress2X.toggle()
                    } label: {
                        HStack(spacing: 4) {
                            Text("⚡")
                            Text(L10n.express2xName(vm.language))
                                .font(.system(size: 11, weight: .bold))
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .foregroundStyle(vm.phantomUseExpress2X ? NoirColor.bgDeep : Color(hex: pal.legalHex))
                        .background(vm.phantomUseExpress2X ? Color(hex: pal.legalHex) : NoirColor.bgCard)
                        .overlay(RoundedRectangle(cornerRadius: 6).stroke(Color(hex: pal.legalHex), lineWidth: 1.5))
                        .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)
                    .disabled(!vm.canToggleExpress2X)
                    .opacity(vm.canToggleExpress2X ? 1 : 0.45)
                }
            }
        }
        .padding(10)
        .noirCard(border: Color(hex: pal.shadowHex), background: NoirColor.bgPanel)
    }
}

// MARK: - 3-Color Detective Chalk Sketchpad Toolbar (P1-6 Micro Lock + P2 Active Mode Pill!)

public struct SketchpadToolbar: View {
    @Bindable public var vm: GameSessionViewModel

    public var body: some View {
        let pal = vm.resolvedPalette
        if vm.isInMicroEncounter {
            Text(L10n.text("⚡ 조우 미니 추격전 중에는 광역 분필판이 잠깁니다.", "⚡ Macro chalk sketchpad is locked during micro encounter.", in: vm.language))
                .font(.system(size: 10, weight: .semibold, design: .monospaced))
                .foregroundStyle(NoirColor.inkSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            VStack(spacing: 5) {
                HStack(spacing: 6) {
                    Text(L10n.text("분필판", "Chalk", in: vm.language))
                        .font(.system(size: 10, weight: .bold, design: .monospaced))
                        .foregroundStyle(NoirColor.inkSecondary)

                    markButton(.suspect, symbol: "?", label: L10n.text("후보", "Pin", in: vm.language), color: Color(hex: pal.legalHex))
                    markButton(.eliminated, symbol: "✕", label: L10n.text("소거", "Elim", in: vm.language), color: NoirColor.inkSecondary)
                    markButton(.watchRoute, symbol: "◎", label: L10n.text("경계", "Watch", in: vm.language), color: Color(hex: pal.corridorHex))

                    Spacer()

                    if !vm.sketchMarks.isEmpty {
                        Button(L10n.text("지우기", "Clear", in: vm.language)) {
                            vm.sketchMarks.removeAll()
                        }
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Color(hex: pal.alertHex))
                    }
                }

                if vm.sketchMode != nil {
                    Button {
                        vm.sketchMode = nil
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: "pencil.tip.crop.circle.badge.arrow.forward")
                            Text(L10n.text("분필 표시 모드 중 · 탭하여 이동 모드로 복귀", "Chalk mode active · Tap to return to Move mode", in: vm.language))
                                .font(.system(size: 10.5, weight: .black))
                        }
                        .foregroundStyle(NoirColor.bgDeep)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 5)
                        .background(Color(hex: pal.legalHex))
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func markButton(_ mark: SketchMark, symbol: String, label: String, color: Color) -> some View {
        let active = vm.sketchMode == mark
        return Button {
            vm.sketchMode = active ? nil : mark
        } label: {
            Text("\(symbol) \(label)")
                .font(.system(size: 10.5, weight: .bold))
                .foregroundStyle(active ? NoirColor.bgDeep : color)
                .padding(.horizontal, 8)
                .padding(.vertical, 5)
                .background(active ? color : NoirColor.bgCard)
                .overlay(RoundedRectangle(cornerRadius: 5).stroke(color.opacity(0.8), lineWidth: 1.2))
                .clipShape(RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Post-Game Outcome, T0..T_end Replay Scrubber & Compact Review Card (P1-5, P1-7, U6!)

public struct PostGameReplayCard: View {
    @Bindable public var vm: GameSessionViewModel
    @State private var isMinimized: Bool = false

    public var body: some View {
        let pal = vm.resolvedPalette
        if case .finished(let winner) = vm.state.pub.phase {
            let detWon = (winner == .detectivesCaptured || winner == .detectivesSurroundedMrX || winner == .waypointMissed)
            if isMinimized {
                HStack(spacing: 10) {
                    Text(L10n.winnerHeadline(winner, in: vm.language))
                        .font(.system(size: 12.5, weight: .black))
                        .foregroundStyle(detWon ? Color(hex: pal.legalHex) : Color(hex: pal.shadowHex))
                    Spacer()
                    Button(L10n.text("결과·복기 펼치기", "Expand Review", in: vm.language)) {
                        isMinimized = false
                    }
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(NoirColor.bgDeep)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(hex: pal.taxiHex))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .padding(10)
                .noirCard(border: detWon ? Color(hex: pal.legalHex) : Color(hex: pal.shadowHex), background: NoirColor.bgDeep.opacity(0.94))
            } else {
            VStack(spacing: 9) {
                HStack(spacing: 10) {
                    PixelSpriteView(.stamps, col: detWon ? 0 : 2, row: 0, width: 68, height: 34)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L10n.winnerHeadline(winner, in: vm.language))
                            .font(.system(size: 15, weight: .black))
                            .foregroundStyle(detWon ? Color(hex: pal.legalHex) : Color(hex: pal.shadowHex))
                        Text(vm.state.pub.escapedAtGate.flatMap { vm.graph.nodesById[$0] }.map {
                            $0.displayName(in: vm.language) + L10n.text(" · 막차 탈출", " · Last train escape", in: vm.language)
                        } ?? L10n.winnerDetail(winner, slot: vm.state.pub.slot, in: vm.language))
                            .font(.system(size: 11))
                            .foregroundStyle(NoirColor.inkSecondary)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        HStack(spacing: 4) {
                            if let acc = vm.matchReview?.accuracyPercent {
                                Text(L10n.text("정확도 \(Int(acc.rounded()))%", "ACC \(Int(acc.rounded()))%", in: vm.language))
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundStyle(Color(hex: pal.taxiHex))
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .noirCard(border: Color(hex: pal.taxiHex), background: NoirColor.bgCard)
                            }
                            Button {
                                isMinimized = true
                            } label: {
                                Image(systemName: "chevron.down.circle.fill")
                                    .font(.system(size: 16))
                                    .foregroundStyle(NoirColor.inkSecondary)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(L10n.text("결과 카드 접고 지도 보기", "Minimize result card to inspect map", in: vm.language))
                        }
                        if vm.seedVerified {
                            Text("SHA-256 ✓")
                                .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                .foregroundStyle(NoirColor.line2Green)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .noirCard(border: NoirColor.line2Green, background: NoirColor.bgCard)
                        }
                    }
                }

                if vm.isExperimentalCustomMatch {
                    Text(L10n.text(
                        "🧪 실험 모드(CASE 04 · LAB) 대국 — 정규 전적 및 상세 복기 집계에서 제외됩니다.",
                        "🧪 Experimental (CASE 04 · LAB) — excluded from official Career Stats & Match Review.",
                        in: vm.language
                    ))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Color(hex: pal.shadowHex))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .noirCard(border: Color(hex: pal.shadowHex).opacity(0.65), background: NoirColor.bgCard)
                }

                // Compact Near-Miss 1-Tap Highlight + Expandable Detailed Review Toggle (U6!)
                if let firstNearMiss = vm.nearMisses.first {
                    let pName = vm.activeBoardGraph.nodesById[firstNearMiss.policeNode]?.displayName(in: vm.language) ?? "#\(firstNearMiss.policeNode)"
                    let kName = vm.activeBoardGraph.nodesById[firstNearMiss.mrXNode]?.displayName(in: vm.language) ?? "#\(firstNearMiss.mrXNode)"
                    Button {
                        vm.jumpReplay(toSlot: firstNearMiss.slot)
                    } label: {
                        HStack(spacing: 6) {
                            Text("🔥")
                            Text(L10n.text(
                                "아슬아슬한 순간 T\(firstNearMiss.slot): \(firstNearMiss.unitId) \(pName) ↔ K \(kName) · 탭하여 이동",
                                "Near-Miss T\(firstNearMiss.slot): \(firstNearMiss.unitId) \(pName) ↔ K \(kName) · Tap",
                                in: vm.language
                            ))
                            .font(.system(size: 10.5, weight: .bold))
                            .foregroundStyle(NoirColor.inkPrimary)
                            .lineLimit(1)
                            Spacer()
                            if vm.nearMisses.count > 1 {
                                Text("+\(vm.nearMisses.count - 1)")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundStyle(Color(hex: pal.taxiHex))
                            }
                        }
                        .padding(.horizontal, 9)
                        .padding(.vertical, 6)
                        .noirCard(border: Color(hex: pal.taxiHex).opacity(0.8), background: NoirColor.bgCard)
                    }
                    .buttonStyle(.plain)
                }

                // Expandable Authoritative MatchReviewSummary Drawer (CASE 01~03!)
                if let review = vm.matchReview {
                    VStack(spacing: 6) {
                        Button {
                            vm.showExpandedReview.toggle()
                        } label: {
                            HStack {
                                Image(systemName: "chart.line.uptrend.xyaxis")
                                Text(L10n.text(
                                    vm.showExpandedReview ? "상세 복기 접기" : "상세 복기 보기 (턴별 등급 · 후보·엔트로피 추이)",
                                    vm.showExpandedReview ? "Hide Detailed Review" : "Show Detailed Review (Grades · Belief Trend)",
                                    in: vm.language
                                ))
                                .font(.system(size: 11, weight: .bold))
                                Spacer()
                                Image(systemName: vm.showExpandedReview ? "chevron.up" : "chevron.down")
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(Color(hex: pal.corridorHex))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .noirCard(border: Color(hex: pal.corridorHex).opacity(0.65), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)

                        if vm.showExpandedReview {
                            detailedReviewDrawer(review, palette: pal)
                        }
                    }
                } else if vm.isComputingReview {
                    HStack(spacing: 6) {
                        ProgressView().tint(Color(hex: pal.corridorHex)).scaleEffect(0.7)
                        Text(L10n.text("상세 추리 복기 계산 중...", "Computing authoritative deduction review...", in: vm.language))
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                            .foregroundStyle(NoirColor.inkSecondary)
                    }
                }

                // P1-7: T0..T_end Replay Scrubber!
                if !vm.replayFrames.isEmpty {
                    VStack(spacing: 4) {
                        HStack {
                            Toggle(L10n.text("전체 도주 경로 리플레이", "Full Escape Replay", in: vm.language), isOn: $vm.isReplayMode)
                                .font(.system(size: 11, weight: .bold))
                                .tint(Color(hex: pal.shadowHex))
                            if vm.isReplayMode {
                                if vm.replayStep == 0 {
                                    let startNm = vm.activeBoardGraph.nodesById[vm.state.secret.startNode]?.displayName(in: vm.language) ?? "#\(vm.state.secret.startNode)"
                                    Text("T0 \(startNm)(#\(vm.state.secret.startNode))")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundStyle(Color(hex: pal.shadowHex))
                                } else {
                                    let frame = vm.replayFrames[min(vm.replayStep - 1, vm.replayFrames.count - 1)]
                                    let fromNm = vm.activeBoardGraph.nodesById[frame.mrXFromNode]?.displayName(in: vm.language) ?? "#\(frame.mrXFromNode)"
                                    let toNm = vm.activeBoardGraph.nodesById[frame.mrXToNode]?.displayName(in: vm.language) ?? "#\(frame.mrXToNode)"
                                    Text("T\(frame.slot) \(fromNm)→\(toNm)")
                                        .font(.system(size: 11, weight: .black))
                                        .foregroundStyle(Color(hex: pal.shadowHex))
                                }
                            }
                        }
                        if vm.isReplayMode {
                            Slider(
                                value: Binding(
                                    get: { Double(vm.replayStep) },
                                    set: { vm.replayStep = Int($0.rounded()) }
                                ),
                                in: 0...Double(vm.replayFrames.count),
                                step: 1
                            )
                            .tint(Color(hex: pal.shadowHex))
                        }
                    }
                }

                HStack(spacing: 8) {
                    Button {
                        vm.startRematch(swappingSide: false)
                    } label: {
                        Text(L10n.text("같은 설정 재대결", "Rematch", in: vm.language))
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(NoirColor.bgDeep)
                            .frame(maxWidth: .infinity)
                            .frame(minHeight: 44)
                            .background(Color(hex: pal.taxiHex))
                            .clipShape(RoundedRectangle(cornerRadius: 6))
                    }
                    .buttonStyle(.plain)

                    if let stage = vm.selectedScenario.stage, stage.rawValue < GameScenario.campaign.count {
                        Button {
                            vm.selectScenario(GameScenario.campaign[stage.rawValue])
                            vm.requestStartSelectedScenario()
                        } label: {
                            Text(L10n.text("다음 단계 →", "Next Stage →", in: vm.language))
                                .font(.caption.bold()).frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .buttonStyle(.borderedProminent)
                    } else if vm.selectedScenario.stage == nil {
                        Button {
                            vm.startRematch(swappingSide: true)
                        } label: {
                            Text(L10n.text("역할 교대 재대결", "Swap Sides", in: vm.language))
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(NoirColor.inkPrimary)
                                .frame(maxWidth: .infinity)
                                .frame(minHeight: 44)
                                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(12)
            .noirCard(border: detWon ? Color(hex: pal.legalHex) : Color(hex: pal.shadowHex), background: NoirColor.bgDeep.opacity(0.96))
            }
        }
    }

    private func detailedReviewDrawer(_ review: MatchReviewSummary, palette: NoirResolvedPalette) -> some View {
        let keyMoves: [(slot: Int, move: ReviewedMove)] = review.slots.flatMap { s in
            s.moves.filter { $0.evaluation.grade == .brilliant || $0.evaluation.grade == .blunder }
                .map { (slot: s.slot, move: $0) }
        }
        return ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if !keyMoves.isEmpty {
                    Text(L10n.text("⭐ 주요 분기 수 (!! 묘수 / ?? 악수)", "⭐ Key Turning Moves (!! / ??)", in: vm.language))
                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.legalHex))
                    ForEach(Array(keyMoves.prefix(4).enumerated()), id: \.offset) { _, km in
                        Button {
                            vm.jumpReplay(toSlot: km.slot)
                        } label: {
                            HStack(spacing: 6) {
                                Text("T\(km.slot)")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(Color(hex: palette.shadowHex))
                                Text(km.move.evaluation.grade.rawValue)
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundStyle(gradeColor(km.move.evaluation.grade, palette: palette))
                                let toNm = vm.activeBoardGraph.nodesById[km.move.evaluation.command.toNode]?.displayName(in: vm.language) ?? "#\(km.move.evaluation.command.toNode)"
                                Text("D\(km.move.evaluation.command.unitIndex + 1) → \(toNm)(#\(km.move.evaluation.command.toNode))")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(NoirColor.inkPrimary)
                                Spacer()
                                Text(L10n.text("이동", "Jump", in: vm.language))
                                    .font(.system(size: 9, weight: .bold))
                                    .foregroundStyle(Color(hex: palette.corridorHex))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 4)
                            .noirCard(border: gradeColor(km.move.evaluation.grade, palette: palette).opacity(0.7), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }
                }

                if review.nearMisses.count > 1 {
                    Text(L10n.text("🔥 전체 아슬아슬한 순간 (\(review.nearMisses.count)회)", "🔥 All Near-Miss Moments (\(review.nearMisses.count))", in: vm.language))
                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))
                    ForEach(Array(review.nearMisses.enumerated()), id: \.offset) { _, nm in
                        Button {
                            vm.jumpReplay(toSlot: nm.slot)
                        } label: {
                            HStack {
                                let pNm = vm.activeBoardGraph.nodesById[nm.policeNode]?.displayName(in: vm.language) ?? "#\(nm.policeNode)"
                                let kNm = vm.activeBoardGraph.nodesById[nm.mrXNode]?.displayName(in: vm.language) ?? "#\(nm.mrXNode)"
                                Text("T\(nm.slot) · \(nm.unitId) \(pNm) ↔ K \(kNm)")
                                    .font(.system(size: 9.5, weight: .bold))
                                    .foregroundStyle(NoirColor.inkPrimary)
                                Spacer()
                                Text("→").foregroundStyle(Color(hex: palette.taxiHex))
                            }
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .noirCard(border: Color(hex: palette.taxiHex).opacity(0.55), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }
                }

                ForEach(Array(review.slots.enumerated()), id: \.offset) { _, s in
                    Button {
                        vm.jumpReplay(toSlot: s.slot)
                    } label: {
                        HStack(spacing: 6) {
                            Text(s.doubleStep != nil ? "T\(s.slot)·2X\(s.doubleStep == 1 ? "①" : "②")" : "T\(s.slot)")
                                .font(.system(size: 10, weight: .black, design: .monospaced))
                                .foregroundStyle(Color(hex: palette.shadowHex))
                                .frame(width: 56, alignment: .leading)

                            Text("|B|\(s.candidateCount) · \(String(format: "%.1f", s.entropyBits))b")
                                .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                                .foregroundStyle(Color(hex: palette.corridorHex))

                            Spacer()

                            if s.moves.isEmpty {
                                Text("—")
                                    .font(.system(size: 9.5, design: .monospaced))
                                    .foregroundStyle(NoirColor.inkSecondary)
                            } else {
                                HStack(spacing: 3) {
                                    ForEach(Array(s.moves.enumerated()), id: \.offset) { _, m in
                                        Text(m.evaluation.grade.rawValue)
                                            .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                            .foregroundStyle(gradeColor(m.evaluation.grade, palette: palette))
                                    }
                                }
                                if let slotAcc = s.accuracyPercent {
                                    Text("\(Int(slotAcc.rounded()))%")
                                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                                        .foregroundStyle(NoirColor.inkPrimary)
                                }
                            }
                        }
                        .padding(.horizontal, 7)
                        .padding(.vertical, 4)
                        .noirCard(border: NoirColor.border, background: NoirColor.bgCard.opacity(0.9))
                    }
                    .buttonStyle(.plain)
                }

                // SHA-256 Commitment Proof Footnote
                Text("SHA-256: \(String(vm.state.pub.seedCommitment.prefix(20)))… · \(vm.state.pub.rulesHash)")
                    .font(.system(size: 9, weight: .medium, design: .monospaced))
                    .foregroundStyle(NoirColor.inkSecondary)
                    .padding(.top, 2)
            }
        }
        .frame(maxHeight: 165)
    }

    private func gradeColor(_ grade: MoveGrade, palette: NoirResolvedPalette) -> Color {
        switch grade {
        case .brilliant: return Color(hex: palette.legalHex)
        case .best: return NoirColor.line2Green
        case .good: return NoirColor.inkSecondary
        case .inaccuracy: return Color(hex: palette.taxiHex)
        case .blunder: return Color(hex: palette.alertHex)
        }
    }
}

// MARK: - Slim Map Route Legend Bar (Tap to Open 30-Second Visual Guide!)

public struct RouteLegendBar: View {
    public let vm: GameSessionViewModel
    public let palette: NoirResolvedPalette

    public var body: some View {
        Button {
            vm.openHowToPlay()
        } label: {
            HStack(spacing: 10) {
                legendItem(color: Color(hex: palette.taxiHex), dashed: false, thick: false, label: L10n.text("🚕택시", "🚕Taxi", in: vm.language))
                legendItem(color: Color(hex: palette.busHex), dashed: true, thick: false, label: L10n.text("🚌버스", "🚌Bus", in: vm.language))
                legendItem(color: Color(hex: palette.line1Hex), dashed: false, thick: true, label: L10n.text("🚇지하철", "🚇Subway", in: vm.language))
                if !vm.isTutorial {
                    legendItem(color: Color(hex: palette.corridorHex), dashed: true, thick: true, label: L10n.text("🌊신천", "🌊Corridor", in: vm.language))
                }
                Spacer(minLength: 4)
                HStack(spacing: 3) {
                    Image(systemName: "questionmark.circle.fill")
                    Text(L10n.text("규칙", "Rules", in: vm.language))
                }
                .font(.system(size: 9.5, weight: .black))
                .foregroundStyle(Color(hex: palette.legalHex))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(NoirColor.bgDeep.opacity(0.92))
            .overlay(RoundedRectangle(cornerRadius: 6).stroke(NoirColor.borderBright, lineWidth: 1))
            .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(L10n.text("노선 범례 및 게임 방법 열기", "Open route legend and how to play", in: vm.language))
    }

    private func legendItem(color: Color, dashed: Bool, thick: Bool, label: String) -> some View {
        HStack(spacing: 4) {
            if dashed {
                HStack(spacing: 2) {
                    Capsule().fill(color).frame(width: 6, height: thick ? 3.5 : 2.5)
                    Capsule().fill(color).frame(width: 6, height: thick ? 3.5 : 2.5)
                }
            } else {
                Capsule().fill(color).frame(width: 14, height: thick ? 4.0 : 2.2)
            }
            Text(label)
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(NoirColor.inkPrimary)
        }
    }
}

// MARK: - 30-Second Visual Illustrated How-To-Play Guide (3 Steps, Zero Jargon!)

public struct HowToPlaySheet: View {
    @Bindable public var vm: GameSessionViewModel
    @State private var page: Int = 0

    public var body: some View {
        let pal = vm.resolvedPalette
        let lang = vm.language
        NavigationStack {
            VStack(spacing: 0) {
                // Step Progress Dots
                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { idx in
                        Capsule()
                            .fill(idx == page ? Color(hex: pal.legalHex) : NoirColor.borderBright)
                            .frame(width: idx == page ? 34 : 12, height: 6)
                            .animation(.easeInOut(duration: 0.2), value: page)
                    }
                }
                .padding(.top, 10)
                .padding(.bottom, 6)

                TabView(selection: $page) {
                    page1Goal(palette: pal, lang: lang).tag(0)
                    page2LinesAndControls(palette: pal, lang: lang).tag(1)
                    page3CluesAndSightings(palette: pal, lang: lang).tag(2)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))

                // Bottom Navigation Controls
                HStack(spacing: 10) {
                    if page > 0 {
                        Button {
                            withAnimation { page -= 1 }
                        } label: {
                            Text(L10n.text("이전", "Back", in: lang))
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(NoirColor.inkPrimary)
                                .frame(minWidth: 84, minHeight: 48)
                                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }

                    Button {
                        if page < 2 {
                            withAnimation { page += 1 }
                        } else {
                            vm.markHowToPlaySeen()
                        }
                    } label: {
                        Text(page < 2
                             ? L10n.text("다음 (\(page + 1)/3) →", "Next (\(page + 1)/3) →", in: lang)
                             : L10n.text("이해했어요! 바로 플레이", "Got it! Let's Play", in: lang))
                            .font(.system(size: 15, weight: .black))
                            .foregroundStyle(NoirColor.bgDeep)
                            .frame(maxWidth: .infinity, minHeight: 48)
                            .background(page < 2 ? Color(hex: pal.taxiHex) : Color(hex: pal.legalHex))
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(NoirColor.bgPanel)
                .overlay(alignment: .top) { Divider().overlay(NoirColor.borderBright) }
            }
            .background(Color(hex: pal.bgTintHex))
            .navigationTitle(L10n.text("30초 게임 방법", "30-Second How to Play", in: lang))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("닫기", "Close", in: lang)) {
                        vm.markHowToPlaySeen()
                    }
                    .font(.system(size: 13, weight: .bold))
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func page1Goal(palette: NoirResolvedPalette, lang: BOKKILanguage) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.text("1. 목표 — 보이지 않는 괴도 K를 잡아라!", "1. Goal — Catch Invisible Phantom K!", in: lang))
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(Color(hex: palette.legalHex))

                // Visual Character Face-off Card
                HStack(spacing: 16) {
                    VStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(Color(hex: 0xF43F5E).opacity(0.28))
                                .overlay(Circle().stroke(.white, lineWidth: 2))
                            PixelSpriteView(.pawns, col: 0, row: 1, width: 34, height: 44)
                        }
                        .frame(width: 54, height: 54)
                        Text(L10n.text("형사 팀 (4~5명)", "Detectives (4–5)", in: lang))
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(NoirColor.inkPrimary)
                        Text(L10n.text("원형 핀", "Circle Pins", in: lang))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(NoirColor.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)

                    Text("VS")
                        .font(.system(size: 18, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))

                    VStack(spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 10)
                                .fill(Color(hex: 0x3B0764))
                                .overlay(RoundedRectangle(cornerRadius: 10).stroke(Color(hex: 0xF0ABFC), lineWidth: 2.2))
                            PixelSpriteView(.pawns, col: 7, row: 1, width: 34, height: 44)
                        }
                        .frame(width: 54, height: 54)
                        Text(L10n.text("괴도 K (1명)", "Phantom K (1)", in: lang))
                            .font(.system(size: 12, weight: .black))
                            .foregroundStyle(Color(hex: 0xF0ABFC))
                        Text(L10n.text("다이아 핀 (숨음!)", "Diamond (Hidden!)", in: lang))
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(NoirColor.inkSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }
                .padding(14)
                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)

                guideBullet(
                    emoji: "👻",
                    title: L10n.text("괴도 K는 평소 지도에서 안 보입니다", "Phantom K stays invisible on the map", in: lang),
                    detail: L10n.text(
                        "보이지 않는 술래잡기 추리 게임입니다. 괴도가 뭘 타고 이동했는지 단서만 보고 어디 숨었는지 추적하세요!",
                        "It's a hidden-movement chase! Deduce where Phantom K is hiding purely from the transit tickets he leaves behind.",
                        in: lang
                    ),
                    border: Color(hex: 0xF0ABFC)
                )

                guideBullet(
                    emoji: "🚨",
                    title: L10n.text("형사 승리: 24턴 안에 같은 역으로 들어가기!", "Detectives Win: Land on Phantom K's station!", in: lang),
                    detail: L10n.text(
                        "형사 한 명이라도 괴도 K가 숨어 있는 역에 도착하면 즉시 체포하며 승리합니다! (24턴을 버티면 괴도 K 승리)",
                        "Move any detective onto Phantom K's exact station within 24 turns for an instant arrest! (Survive 24 turns = Phantom K wins)",
                        in: lang
                    ),
                    border: Color(hex: palette.legalHex)
                )
            }
            .padding(16)
        }
    }

    private func page2LinesAndControls(palette: NoirResolvedPalette, lang: BOKKILanguage) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.text("2. 선 색깔 = 교통수단 & 이동 조작", "2. Line Colors = Transit & Controls", in: lang))
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(Color(hex: palette.legalHex))

                VStack(spacing: 10) {
                    routeRow(color: Color(hex: palette.taxiHex), dashed: false, thick: false,
                             title: L10n.text("🚕 택시 (얇은 노란 실선)", "🚕 Taxi (Thin Yellow Line)", in: lang),
                             desc: L10n.text("가까운 옆 역으로 1칸 이동 (가장 기본 이동)", "Short 1-hop street move (most common)", in: lang))
                    routeRow(color: Color(hex: palette.busHex), dashed: true, thick: false,
                             title: L10n.text("🚌 버스 (청록 점선)", "🚌 Bus (Teal Dashed Line)", in: lang),
                             desc: L10n.text("중거리 핵심 정류장을 빠르게 점프", "Medium-range hop across arterial stops", in: lang))
                    routeRow(color: Color(hex: palette.line1Hex), dashed: false, thick: true,
                             title: L10n.text("🚇 지하철 (굵은 빨강·초록·노랑 선)", "🚇 Subway (Thick Red/Green/Gold)", in: lang),
                             desc: L10n.text("1·2·3호선 장거리 고속 이동! (티켓이 귀하니 아껴 쓰세요)", "Fast long-range metro lines! (Limited tickets)", in: lang))
                    routeRow(color: Color(hex: palette.corridorHex), dashed: true, thick: true,
                             title: L10n.text("🌊 신천대로 (파란 네온 점선)", "🌊 Sincheon Corridor (Neon Blue)", in: lang),
                             desc: L10n.text("괴도 K만 🖤암행 패스로 탈 수 있는 전용 도주로!", "Phantom K exclusive express escape route (Shadow Pass)", in: lang))
                }
                .padding(12)
                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)

                guideBullet(
                    emoji: "👆",
                    title: L10n.text("조작 방법: 노란 원으로 빛나는 역을 탭!", "How to Move: Tap a Glowing Yellow Station!", in: lang),
                    detail: L10n.text(
                        "머리 위 ▼ 표시가 뜬 내 차례 캐릭터에서 갈 수 있는 역들이 노란 원으로 빛납니다. 원하는 역을 탭하면 이동! (하단 [이동목록] 버튼으로도 선택 가능)",
                        "Reachable stops from your active unit (marked ▼) glow yellow. Tap one to move — or tap [Moves] at the bottom for a list!",
                        in: lang
                    ),
                    border: Color(hex: palette.legalHex)
                )

                guideBullet(
                    emoji: "🎫",
                    title: L10n.text("중요 규칙: 형사가 쓴 티켓은 괴도 K에게 갑니다!", "Key Rule: Tickets You Spend Go to Phantom K!", in: lang),
                    detail: L10n.text(
                        "형사가 🚇지하철을 함부로 쓰면 괴도 K에게 지하철 티켓이 늘어나 더 멀리 도망칩니다.",
                        "Every ticket a detective spends is handed directly to Phantom K's wallet.",
                        in: lang
                    ),
                    border: Color(hex: palette.taxiHex)
                )
            }
            .padding(16)
        }
    }

    private func page3CluesAndSightings(palette: NoirResolvedPalette, lang: BOKKILanguage) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(L10n.text("3. 단서로 숨은 괴도 K 위치 찾기!", "3. Track Phantom K Using Clues!", in: lang))
                    .font(.system(size: 18, weight: .black))
                    .foregroundStyle(Color(hex: palette.legalHex))

                guideBullet(
                    emoji: "📋",
                    title: L10n.text("매 턴 공개: 하단 [최근] 티켓 기록", "Every Turn: Public Ticket Log at Bottom", in: lang),
                    detail: L10n.text(
                        "괴도 K가 이동할 때마다 '택시·버스·지하철' 중 뭘 탔는지 기록됩니다. 예를 들어 🚇지하철을 탔다면 지하철역이 없는 곳엔 절대 있을 수 없죠!",
                        "Each turn reveals which ticket K used. If K rode the 🚇 Subway, every non-subway station is ruled out!",
                        in: lang
                    ),
                    border: Color(hex: palette.corridorHex)
                )

                guideBullet(
                    emoji: "📍",
                    title: L10n.text("목격 턴 (3 · 8 · 13 · 18 · 24턴) = 위치 공개!", "Sighting Turns (3 · 8 · 13 · 18 · 24) = Reveal!", in: lang),
                    detail: L10n.text(
                        "이 5번의 턴에는 괴도 K의 실제 역이 빨갛게 공개됩니다! 상단 빨간 [목격] 배지나 기록표를 탭하면 지도가 바로 그 역으로 이동합니다.",
                        "On these 5 turns, Phantom K's exact station flashes crimson! Tap the red sighting badge anytime to focus the map.",
                        in: lang
                    ),
                    border: Color(hex: palette.alertHex)
                )

                guideBullet(
                    emoji: "🎩",
                    title: L10n.text("괴도 K의 특수 카드 2종", "Phantom K's 2 Special Cards", in: lang),
                    detail: L10n.text(
                        "• 🖤 암행 패스: 뭘 탔는지 숨기고 이동 (택시·버스·지하철·신천대로 모두 가능)\n• ⚡ 급행 2연속: 한 턴에 두 역을 연속으로 이동해 포위망 돌파!",
                        "• 🖤 Shadow Pass: Hide transport type (works on any route + corridor)\n• ⚡ Express 2X: Move twice in a single turn to break encirclement!",
                        in: lang
                    ),
                    border: Color(hex: 0xF0ABFC)
                )
            }
            .padding(16)
        }
    }

    private func guideBullet(emoji: String, title: String, detail: String, border: Color) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Text(emoji)
                .font(.system(size: 22))
                .frame(width: 30)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13.5, weight: .black))
                    .foregroundStyle(NoirColor.inkPrimary)
                Text(detail)
                    .font(.system(size: 12))
                    .foregroundStyle(NoirColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .noirCard(border: border.opacity(0.8), background: NoirColor.bgCard)
    }

    private func routeRow(color: Color, dashed: Bool, thick: Bool, title: String, desc: String) -> some View {
        HStack(spacing: 10) {
            Group {
                if dashed {
                    HStack(spacing: 3) {
                        Capsule().fill(color).frame(width: 11, height: thick ? 5 : 3.5)
                        Capsule().fill(color).frame(width: 11, height: thick ? 5 : 3.5)
                    }
                } else {
                    Capsule().fill(color).frame(width: 26, height: thick ? 5.5 : 3.0)
                }
            }
            .frame(width: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .black))
                    .foregroundStyle(NoirColor.inkPrimary)
                Text(desc)
                    .font(.system(size: 11))
                    .foregroundStyle(NoirColor.inkSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
    }
}
