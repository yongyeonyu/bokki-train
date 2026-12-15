import SwiftUI
import BOKKICityData
import BOKKICore
import BOKKIPixelRenderer

// MARK: - Cafe Table 2~6P Setup Sheet

public struct CafeTableSetupSheet: View {
    @Bindable public var vm: GameSessionViewModel
    @Environment(\.dismiss) private var dismiss

    public var body: some View {
        let pal = vm.resolvedPalette
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(L10n.text("☕ 카페 원탁 모드 (로컬 2~6인 Pass-and-Play)", "☕ Cafe Table Mode (Local 2–6P Pass-and-Play)", in: vm.language))
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(NoirColor.inkPrimary)
                        Text(L10n.text(
                            "한 기기를 돌려가며 플레이합니다. 좌석 전달 시 비밀 커튼이 자동 차폐되며 400ms 길게 눌러야 본인 턴이 열립니다.",
                            "Pass one device around the table. A privacy curtain auto-masks every handoff and requires a 400ms Hold-to-Peek.",
                            in: vm.language
                        ))
                        .font(.system(size: 12))
                        .foregroundStyle(NoirColor.inkSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .noirCard(border: Color(hex: pal.corridorHex), background: NoirColor.bgCard)

                    // Player Count Picker (Official 2..6P!)
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.text("참여 인원 (공식 2~6인 규칙)", "Player Count (Official 2–6P Rules)", in: vm.language))
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(hex: pal.taxiHex))

                        HStack(spacing: 8) {
                            ForEach(2...6, id: \.self) { count in
                                let selected = vm.tablePlayerCount == count
                                Button {
                                    vm.tablePlayerCount = count
                                } label: {
                                    VStack(spacing: 2) {
                                        Text("\(count)P")
                                            .font(.system(size: 15, weight: .black, design: .monospaced))
                                        Text(presetSubtitle(count))
                                            .font(.system(size: 9, weight: .bold))
                                            .lineLimit(1)
                                    }
                                    .frame(maxWidth: .infinity, minHeight: 48)
                                    .foregroundStyle(selected ? NoirColor.bgDeep : NoirColor.inkPrimary)
                                    .background(selected ? Color(hex: pal.taxiHex) : NoirColor.bgCard)
                                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(selected ? Color(hex: pal.legalHex) : NoirColor.border, lineWidth: 1.4))
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    // Turn Order
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.text("수사대 교대 순서", "Detective Turn Order", in: vm.language))
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(hex: pal.taxiHex))
                        Picker("TableOrder", selection: Binding(
                            get: { vm.turnOrder },
                            set: { vm.selectTurnOrder($0) }
                        )) {
                            Text(L10n.text("표준 교대 순", "Standard Rotation", in: vm.language)).tag(DetectiveTurnOrder.fixed1983)
                            Text(L10n.text("자유 협동 순", "Free Cooperative", in: vm.language)).tag(DetectiveTurnOrder.freeCooperative)
                        }
                        .pickerStyle(.segmented)
                    }

                    // Seat Roster
                    VStack(alignment: .leading, spacing: 8) {
                        Text(L10n.text("좌석 배정 (P1 = 괴도 K · P2~ = 수사대)", "Seat Roster (P1 = Phantom K · P2+ = Detectives)", in: vm.language))
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(hex: pal.taxiHex))

                        ForEach(0..<vm.tablePlayerCount, id: \.self) { idx in
                            HStack(spacing: 10) {
                                Text(idx == 0 ? "K" : "P\(idx + 1)")
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .foregroundStyle(NoirColor.bgDeep)
                                    .frame(width: 28, height: 28)
                                    .background(idx == 0 ? Color(hex: pal.shadowHex) : Color(hex: pal.corridorHex))
                                    .clipShape(RoundedRectangle(cornerRadius: 5))

                                TextField(
                                    idx == 0 ? L10n.phantomName(vm.language) : "\(L10n.detectiveSquadName(vm.language)) \(idx)",
                                    text: Binding(
                                        get: { vm.tableSeatNames.indices.contains(idx) ? vm.tableSeatNames[idx] : "P\(idx + 1)" },
                                        set: { newVal in
                                            while vm.tableSeatNames.count <= idx { vm.tableSeatNames.append("P\(vm.tableSeatNames.count + 1)") }
                                            vm.tableSeatNames[idx] = newVal
                                        }
                                    )
                                )
                                .textFieldStyle(.plain)
                                .font(.system(size: 13.5, weight: .bold))
                                .foregroundStyle(NoirColor.inkPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 8)
                                .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
                            }
                        }
                    }

                    // Apple Watch Role Companion Option
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L10n.text("⌚ Apple Watch 손목 바이저 역할 연동", "⌚ Apple Watch Wrist Visor Role", in: vm.language))
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .foregroundStyle(Color(hex: pal.corridorHex))
                        Picker("WatchRole", selection: $vm.watchRoleBinding) {
                            Text(L10n.phantomName(vm.language)).tag(WatchRole.phantom)
                            Text(L10n.detectiveSquadName(vm.language)).tag(WatchRole.detective)
                            Text(L10n.text("관전(공개만)", "Spectator", in: vm.language)).tag(WatchRole.spectator)
                        }
                        .pickerStyle(.segmented)
                    }

                    Button {
                        vm.startCafeTableSession()
                        dismiss()
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "person.2.fill")
                            Text(L10n.text("\(vm.tablePlayerCount)인 카페 원탁 대국 시작", "START \(vm.tablePlayerCount)P CAFE TABLE MATCH", in: vm.language))
                                .font(.system(size: 15.5, weight: .black))
                        }
                        .foregroundStyle(NoirColor.bgDeep)
                        .frame(maxWidth: .infinity, minHeight: 50)
                        .background(Color(hex: pal.taxiHex))
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
                .padding(16)
            }
            .background(Color(hex: pal.bgTintHex))
            .navigationTitle(L10n.text("카페 원탁 설정", "Cafe Table Setup", in: vm.language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("닫기", "Close", in: vm.language)) { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func presetSubtitle(_ count: Int) -> String {
        switch count {
        case 2: return "3D+2P"
        case 3: return "2D+2P"
        case 4: return "3D"
        case 5: return "4D"
        default: return "5D"
        }
    }
}

// MARK: - Active Cafe Table Pass-and-Play Screen (180° Flip + 400ms Hold-to-Peek Curtain!)

public struct CafeTableMatchView: View {
    @Bindable public var vm: GameSessionViewModel
    @State private var peekProgress: CGFloat = 0
    @State private var isHoldingPeek: Bool = false
    @State private var peekTimerTask: Task<Void, Never>? = nil
    @State private var showTableLogSheet: Bool = false

    public var body: some View {
        let pal = vm.resolvedPalette
        let session = vm.tableSession
        let activeSeat = session?.activeSeat()
        let isFlipped = activeSeat?.rotated180 ?? false
        let projection = session?.visibleProjection()
        let isFinished: Bool = {
            if case .finished = projection?.phase { return true }
            return false
        }()
        let isCurtainOpen: Bool = {
            guard let session else { return false }
            if isFinished { return true }
            guard let seat = activeSeat else { return false }
            return session.curtain == .revealed(seatId: seat.id)
        }()

        ZStack {
            Color(hex: pal.bgTintHex).ignoresSafeArea()

            VStack(spacing: 0) {
                tableTopBar(projection: projection, seat: activeSeat, isCurtainOpen: isCurtainOpen, isFinished: isFinished, palette: pal)

                if !isFinished {
                    HStack {
                        Text(L10n.text("수사대 공개 브리핑", "Public squad briefing", in: vm.language))
                            .font(.caption.bold()).foregroundStyle(NoirColor.inkSecondary)
                        Spacer()
                        ChiefButton(vm: vm, masked: !isCurtainOpen)
                    }
                    .padding(.horizontal, 12)
                    .background(NoirColor.bgPanel)
                }
                ZStack {
                    DaeguNoirMapView(viewModel: vm)

                    // Public Sighting Pill (Strictly from TableVisibleProjection — Zero-Leak!)
                    VStack {
                        if let sighting = projection?.travelLog.last(where: { $0.revealedNode != nil }),
                           let rNode = sighting.revealedNode {
                            let stName = vm.graph.nodesById[rNode]?.displayName(in: vm.language) ?? "#\(rNode)"
                            HStack {
                                Button {
                                    vm.focusOnStation(rNode, withPing: true)
                                } label: {
                                    HStack(spacing: 5) {
                                        Image(systemName: "scope")
                                        Text(L10n.text("목격 \(sighting.slot)턴 · \(stName)(#\(rNode))", "Sighted T\(sighting.slot) · \(stName) (#\(rNode))", in: vm.language))
                                    }
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 6)
                                    .background(Color(hex: pal.alertHex).opacity(0.92))
                                    .clipShape(Capsule())
                                }
                                Spacer()
                            }
                            .padding(10)
                        }
                        Spacer()
                        if isFinished, case .finished(let winner) = projection?.phase {
                            tableFinishedBanner(winner: winner, trajectoryCount: projection?.phantomTrajectory?.count ?? 0, palette: pal)
                                .padding(12)
                        }
                    }

                    // FULL-SCREEN PRIVACY CURTAIN (400ms Hold-to-Peek!) when masked!
                    if !isCurtainOpen, let seat = activeSeat {
                        privacyCurtainOverlay(seat: seat, palette: pal)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if isCurtainOpen, let seat = activeSeat, let projection, !isFinished {
                    tableBottomControlBar(seat: seat, projection: projection, palette: pal)
                }
            }
            // Internal 180° opposite-side rotation (never forces OS orientation!)
            .rotationEffect(.degrees(isFlipped ? 180 : 0))
            .animation(.easeInOut(duration: 0.25), value: isFlipped)
        }
        .sheet(isPresented: $showTableLogSheet) {
            NavigationStack {
                ScrollView {
                    TransitLogPanel(vm: vm, columnsCount: 4) { showTableLogSheet = false }
                        .padding(14)
                }
                .background(Color(hex: pal.bgTintHex))
                .navigationTitle(L10n.transitLogName(vm.language))
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(L10n.text("닫기", "Done", in: vm.language)) { showTableLogSheet = false }
                    }
                }
            }
            .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $vm.showAccessibleMoveList) {
            tableLegalMovesSheet(palette: pal)
                .presentationDetents([.medium, .large])
        }
        .onDisappear {
            peekTimerTask?.cancel()
            vm.tableRemaskImmediately()
        }
    }

    private func tableTopBar(projection: TableVisibleProjection?, seat: TableSeat?, isCurtainOpen: Bool, isFinished: Bool, palette: NoirResolvedPalette) -> some View {
        HStack(spacing: 8) {
            Button {
                vm.exitCafeTableToHome()
            } label: {
                Label(L10n.text("나가기", "Exit", in: vm.language), systemImage: "chevron.left")
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(NoirColor.inkPrimary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 7)
                    .noirCard(border: NoirColor.border, background: NoirColor.bgCard)
            }

            if let projection {
                Text("☕ SLOT \(projection.slot)/\(projection.maxSlots)")
                    .font(.system(size: 13, weight: .black, design: .monospaced))
                    .foregroundStyle(Color(hex: palette.taxiHex))
            }

            if let seat {
                let roleStr = seatRoleLabel(seat.role)
                let label = (seat.displayName == roleStr) ? seat.displayName : "\(seat.displayName) · \(roleStr)"
                Text(label)
                    .font(.system(size: 11.5, weight: .black))
                    .foregroundStyle(seat.role == .phantom ? Color(hex: palette.shadowHex) : Color(hex: palette.corridorHex))
                    .lineLimit(1)
            }

            Spacer()

            // 180° Opposite-Side Flip Button
            Button {
                vm.tableToggleActiveSeatRotation()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "arrow.triangle.2.circlepath")
                    Text("180°")
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                }
                .foregroundStyle(NoirColor.inkPrimary)
                .padding(.horizontal, 9)
                .padding(.vertical, 7)
                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(L10n.text("상대편 방향 180도 화면 반전", "Flip tabletop display 180 degrees", in: vm.language))

            Button {
                showTableLogSheet = true
            } label: {
                Text(L10n.text("기록표", "Log", in: vm.language))
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(NoirColor.taxiLight)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 7)
                    .noirCard(border: Color(hex: palette.taxiHex), background: NoirColor.bgCard)
            }
            .buttonStyle(.plain)

            if isCurtainOpen && !isFinished {
                Button {
                    vm.tableRemaskImmediately()
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "eye.slash.fill")
                        Text(L10n.text("가리기", "Mask", in: vm.language))
                    }
                    .font(.system(size: 11, weight: .black))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 7)
                    .background(Color(hex: palette.alertHex))
                    .clipShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .bottom) { Divider().overlay(NoirColor.borderBright) }
    }

    private func privacyCurtainOverlay(seat: TableSeat, palette: NoirResolvedPalette) -> some View {
        let isPhantom = (seat.role == .phantom)
        let accent = isPhantom ? Color(hex: palette.shadowHex) : Color(hex: palette.corridorHex)

        return ZStack {
            // 100% opaque privacy curtain (P0-01 zero-leak: zero map or camera position bleeds through!)
            Color(hex: palette.bgTintHex)

            VStack(spacing: 18) {
                Image(systemName: isPhantom ? "theatermasks.fill" : "shield.lefthalf.filled")
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(accent)

                VStack(spacing: 6) {
                    Text(L10n.text("비밀 보호 커튼 · 기기를 전달해 주세요", "PRIVACY CURTAIN · PASS THE DEVICE", in: vm.language))
                        .font(.system(size: 11, weight: .black, design: .monospaced))
                        .foregroundStyle(Color(hex: palette.taxiHex))

                    Text("\(seat.displayName)")
                        .font(.system(size: 28, weight: .black))
                        .foregroundStyle(NoirColor.inkPrimary)

                    Text(isPhantom
                         ? L10n.text("괴도 K 차례 — 주변 플레이어가 화면을 보지 않도록 확인하세요.", "Phantom K's Turn — make sure Detectives look away.", in: vm.language)
                         : L10n.text("수사대 차례 — 본인 담당 형사의 이동을 확인합니다.", "Detective Turn — reveal your squad controls.", in: vm.language))
                        .font(.system(size: 12.5))
                        .foregroundStyle(NoirColor.inkSecondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                }

                // 400ms Hold-to-Peek Interactive Button!
                ZStack {
                    Circle()
                        .stroke(NoirColor.borderBright, lineWidth: 5)
                        .frame(width: 128, height: 128)

                    Circle()
                        .trim(from: 0, to: peekProgress)
                        .stroke(accent, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                        .frame(width: 128, height: 128)

                    VStack(spacing: 4) {
                        Image(systemName: "hand.tap.fill")
                            .font(.system(size: 24, weight: .bold))
                            .foregroundStyle(accent)
                        Text(L10n.text("꾹 눌러 열기", "HOLD 0.4s", in: vm.language))
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .foregroundStyle(NoirColor.inkPrimary)
                        Text("400ms")
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .foregroundStyle(NoirColor.inkSecondary)
                    }
                }
                .contentShape(Circle())
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { _ in
                            guard !isHoldingPeek else { return }
                            startHoldToPeek(seat: seat)
                        }
                        .onEnded { _ in
                            cancelHoldToPeekIfIncomplete()
                        }
                )
                .accessibilityLabel(L10n.text("0.4초간 길게 눌러 내 차례 화면 열기", "Hold for 400 milliseconds to reveal your turn", in: vm.language))

                Button {
                    vm.tableToggleActiveSeatRotation()
                } label: {
                    Label(L10n.text("마주 본 플레이어용 180° 화면 반전", "Flip 180° for Opposite Seat", in: vm.language), systemImage: "arrow.triangle.2.circlepath")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(NoirColor.inkPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 9)
                        .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)
                }
                .buttonStyle(.plain)
            }
            .padding(24)
        }
    }

    private func startHoldToPeek(seat: TableSeat) {
        isHoldingPeek = true
        peekProgress = 0
        vm.tableBeginPeek(seatId: seat.id)
        peekTimerTask?.cancel()
        peekTimerTask = Task { @MainActor in
            let steps = 16
            let stepNs: UInt64 = 26_000_000 // 16 * 26ms = 416ms (>= 400ms required!)
            for i in 1...steps {
                try? await Task.sleep(nanoseconds: stepNs)
                guard !Task.isCancelled, isHoldingPeek else { return }
                peekProgress = CGFloat(i) / CGFloat(steps)
            }
            vm.tableCompletePeek(seatId: seat.id)
            isHoldingPeek = false
            peekProgress = 0
        }
    }

    private func cancelHoldToPeekIfIncomplete() {
        peekTimerTask?.cancel()
        peekTimerTask = nil
        if isHoldingPeek {
            isHoldingPeek = false
            peekProgress = 0
            vm.tableRemaskImmediately()
        }
    }

    private func tableFinishedBanner(winner: GameWinner, trajectoryCount: Int, palette: NoirResolvedPalette) -> some View {
        let title: String
        let accent: Color
        switch winner {
        case .detectivesCaptured:
            title = L10n.text("🚨 수사대 승리 · 괴도 K 현장 검거!", "🚨 Detectives Win · Phantom K arrested!", in: vm.language)
            accent = Color(hex: palette.legalHex)
        case .detectivesSurroundedMrX:
            title = L10n.text("🚨 수사대 승리 · 괴도 K 도주로 완전 차단!", "🚨 Detectives Win · Phantom K cornered!", in: vm.language)
            accent = Color(hex: palette.legalHex)
        case .waypointMissed:
            title = L10n.text("🚨 수사대 승리 · 필수 경유지 미달성!", "🚨 Detectives Win · Waypoint missed!", in: vm.language)
            accent = Color(hex: palette.legalHex)
        case .mrXSurvived24Slots:
            title = L10n.text("🎭 괴도 K 승리 · 24턴 완전 도주 성공!", "🎭 Phantom K Wins · Survived 24 turns!", in: vm.language)
            accent = Color(hex: palette.shadowHex)
        case .mrXAllPoliceStuck:
            title = L10n.text("🎭 괴도 K 승리 · 수사대 전원 이동 불가!", "🎭 Phantom K Wins · Squad stranded!", in: vm.language)
            accent = Color(hex: palette.shadowHex)
        }

        return VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13.5, weight: .black))
                .foregroundStyle(NoirColor.inkPrimary)
            Text(L10n.text("전체 이동 경로 \(trajectoryCount)스텝이 지도 위에 공개되었습니다.", "Full \(trajectoryCount)-step Phantom K trajectory revealed on the map.", in: vm.language))
                .font(.system(size: 11))
                .foregroundStyle(NoirColor.inkSecondary)
            HStack(spacing: 8) {
                Button(L10n.text("다시 한 판", "Play Again", in: vm.language)) {
                    vm.startCafeTableSession()
                }
                .font(.system(size: 12, weight: .black))
                .foregroundStyle(NoirColor.bgDeep)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .background(accent)
                .clipShape(RoundedRectangle(cornerRadius: 7))

                Button(L10n.text("타이틀로", "Home", in: vm.language)) {
                    vm.exitCafeTableToHome()
                }
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(NoirColor.inkPrimary)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
                .noirCard(border: NoirColor.borderBright, background: NoirColor.bgCard)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .noirCard(border: accent, background: NoirColor.bgPanel.opacity(0.95))
    }

    private func tableBottomControlBar(seat: TableSeat, projection: TableVisibleProjection, palette: NoirResolvedPalette) -> some View {
        HStack(spacing: 10) {
            if seat.role == .phantom, let kNode = projection.phantomCurrentNode, let w = projection.phantomWallet {
                let stName = vm.graph.nodesById[kNode]?.displayName(in: vm.language) ?? "#\(kNode)"
                VStack(alignment: .leading, spacing: 2) {
                    Text("🎭 \(seat.displayName) · \(stName)(#\(kNode))")
                        .font(.system(size: 12.5, weight: .black))
                        .foregroundStyle(Color(hex: palette.shadowHex))
                    Text("🚕\(w.taxi) 🚌\(w.bus) 🚇\(w.subway) 🖤\(w.black) ⚡2X:\(w.doubleMove)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundStyle(NoirColor.inkSecondary)
                }
            } else if case .detectiveSquad(let indices) = seat.role {
                let activeIdx = vm.tableActiveDetectiveUnitIndex()
                let unit = activeIdx.flatMap { idx in projection.policeUnits.indices.contains(idx) ? projection.policeUnits[idx] : nil }
                VStack(alignment: .leading, spacing: 2) {
                    if let u = unit {
                        let stName = vm.graph.nodesById[u.node]?.displayName(in: vm.language) ?? "#\(u.node)"
                        Text("🕵️ \(seat.displayName) · \(u.id) \(stName)(#\(u.node))")
                            .font(.system(size: 12.5, weight: .black))
                            .foregroundStyle(Color(hex: palette.corridorHex))
                        if u.role == .bobby {
                            Text(L10n.text("순찰대 (∞ 🚕🚌 · 지하철 금지)", "Patrol (∞ Taxi/Bus · No Subway)", in: vm.language))
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(NoirColor.inkSecondary)
                        } else {
                            Text("🚕\(u.wallet.taxi) 🚌\(u.wallet.bus) 🚇\(u.wallet.subway) · \(L10n.text("담당", "Units", in: vm.language)) \(indices.map { "D\($0 + 1)" }.joined(separator: ","))")
                                .font(.system(size: 10, weight: .bold, design: .monospaced))
                                .foregroundStyle(NoirColor.inkSecondary)
                        }
                    }
                }
            }

            Spacer()

            Button {
                vm.showAccessibleMoveList = true
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "arrow.triangle.turn.up.right.diamond.fill")
                    Text(L10n.text("이동 선택 (\(vm.tableLegalMoveChoices().count))", "Choose Move (\(vm.tableLegalMoveChoices().count))", in: vm.language))
                        .font(.system(size: 13, weight: .black))
                }
                .foregroundStyle(NoirColor.bgDeep)
                .padding(.horizontal, 14)
                .frame(minHeight: 44)
                .background(Color(hex: palette.legalHex))
                .clipShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(NoirColor.bgPanel)
        .overlay(alignment: .top) { Divider().overlay(NoirColor.borderBright) }
    }

    private func tableLegalMovesSheet(palette: NoirResolvedPalette) -> some View {
        let choices = vm.tableLegalMoveChoices()
        return NavigationStack {
            ScrollView {
                VStack(spacing: 9) {
                    ForEach(choices) { choice in
                        let stName = vm.graph.nodesById[choice.targetNodeId]?.displayName(in: vm.language) ?? "#\(choice.targetNodeId)"
                        let isShadow = choice.phantomCommand?.useBlackTicket == true
                        let is2X = choice.phantomCommand?.activateDoubleMove == true
                        Button {
                            vm.commitTableMoveChoice(choice)
                            vm.showAccessibleMoveList = false
                        } label: {
                            HStack(spacing: 10) {
                                Text(isShadow ? "🖤" : (choice.transport == .taxi ? "🚕" : (choice.transport == .bus ? "🚌" : (choice.transport == .subway ? "🚇" : "🌊"))))
                                    .font(.system(size: 17))
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(stName) (#\(choice.targetNodeId))")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(NoirColor.inkPrimary)
                                    Text(choice.transport.label(in: vm.language)
                                         + (isShadow ? " · \(L10n.shadowPassName(vm.language))" : "")
                                         + (is2X ? " · ⚡2X" : ""))
                                        .font(.system(size: 11, weight: .semibold))
                                        .foregroundStyle(isShadow ? Color(hex: palette.shadowHex) : palette.transportColor(choice.transport))
                                }
                                Spacer()
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color(hex: palette.legalHex))
                            }
                            .padding(12)
                            .noirCard(border: isShadow ? Color(hex: palette.shadowHex) : palette.transportColor(choice.transport), background: NoirColor.bgCard)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(14)
            }
            .background(Color(hex: palette.bgTintHex))
            .navigationTitle(L10n.text("원탁 차례 이동 선택", "Select Seat Move", in: vm.language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("닫기", "Done", in: vm.language)) { vm.showAccessibleMoveList = false }
                }
            }
        }
    }

    private func seatRoleLabel(_ role: TableSeatRole) -> String {
        switch role {
        case .phantom: return L10n.phantomName(vm.language)
        case .detectiveSquad: return L10n.detectiveSquadName(vm.language)
        }
    }
}
