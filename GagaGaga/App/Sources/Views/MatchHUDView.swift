import SwiftUI
import SpriteKit
import GagaCore

/// Crisp springy press feedback for tactile mobile "손맛".
struct TactilePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.90 : 1.0)
            .brightness(configuration.isPressed ? 0.08 : 0.0)
            .animation(.spring(response: 0.16, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

/// Full-bleed (>90% visible diorama map!) commercial tactical HUD with 7 dopamine layers.
struct MatchHUDView: View {
    @ObservedObject var vm: GameViewModel

    private var clockString: String {
        let secs = Int(vm.raidRemainingSeconds ?? vm.elapsedSeconds)
        return String(format: "%02d:%02d", secs / 60, secs % 60)
    }

    var body: some View {
        ZStack {
            // FULL-BLEED 60fps SpriteKit 2.5D NationalTileKit Diorama Canvas
            SpriteView(scene: vm.scene)
                .ignoresSafeArea()

            // Fever Time Golden Rim Glow
            if vm.isFeverTime {
                RoundedRectangle(cornerRadius: 0)
                    .strokeBorder(
                        LinearGradient(colors: [NoirTheme.gold.opacity(0.75), NoirTheme.amber.opacity(0.65), NoirTheme.gold.opacity(0.75)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 6
                    )
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // Tactical Slow-Mo edge pulse
            if vm.isSlowMoActive {
                RoundedRectangle(cornerRadius: 0)
                    .strokeBorder(
                        LinearGradient(colors: [NoirTheme.crimson.opacity(0.6), NoirTheme.sirenBlue.opacity(0.6)], startPoint: .leading, endPoint: .trailing),
                        lineWidth: 6
                    )
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }

            // Heartbeat Crimson Proximity Edge Vignette when tension >= 0.45
            if vm.chaseTension >= 0.45 {
                let norm = max(0, min(1, (vm.chaseTension - 0.45) / 0.55))
                TimelineView(.animation(minimumInterval: 0.05)) { tl in
                    let freq = 4.0 + norm * 6.5
                    let pulse = 0.5 + 0.5 * sin(tl.date.timeIntervalSinceReferenceDate * freq)
                    RoundedRectangle(cornerRadius: 0)
                        .strokeBorder(
                            NoirTheme.crimson.opacity((0.20 + norm * 0.48) * (0.45 + 0.55 * pulse)),
                            lineWidth: CGFloat(8 + norm * 14)
                        )
                        .shadow(color: NoirTheme.crimson.opacity(0.65 * norm), radius: 18)
                        .ignoresSafeArea()
                }
                .allowsHitTesting(false)
            }

            // Ace-Attorney-style Mind-Game Counter Cut-In!
            if let cutIn = vm.activeCutIn {
                cutInOverlay(cutIn)
                    .allowsHitTesting(false)
                    .transition(.move(edge: .trailing).combined(with: .opacity))
            }

            // Signature B&W Crimson Slash / Clutch Hit-Stop Flash
            if let slashTitle = vm.slashFlashTitle {
                ZStack {
                    Color.black.opacity(0.55).ignoresSafeArea()
                    Rectangle()
                        .fill(NoirTheme.crimson)
                        .frame(height: 54)
                        .rotationEffect(.degrees(-4))
                        .overlay(
                            Text(slashTitle)
                                .font(.system(size: 24, weight: .black))
                                .foregroundStyle(.white)
                                .tracking(2)
                        )
                        .shadow(color: NoirTheme.crimson.opacity(0.8), radius: 18)
                }
                .allowsHitTesting(false)
                .transition(.opacity)
            }

            // 0.85s Cinematic Finisher Slam Banner ("검거 완료!" / "완벽 탈출!")
            if let finisher = vm.finisherBanner {
                let finColor = finisher.isWin ? NoirTheme.gold : NoirTheme.crimson
                ZStack {
                    Color.black.opacity(0.45).ignoresSafeArea()
                    VStack(spacing: 6) {
                        Text(finisher.title)
                            .font(.system(size: 40, weight: .black))
                            .foregroundStyle(.white)
                            .shadow(color: finColor, radius: 18)
                        Text(finisher.subtitle)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(finColor)
                    }
                    .padding(.horizontal, 44)
                    .padding(.vertical, 18)
                    .background(
                        Rectangle()
                            .fill(NoirTheme.abyss.opacity(0.94))
                            .overlay(VStack { Rectangle().fill(finColor).frame(height: 4); Spacer(); Rectangle().fill(finColor).frame(height: 4) })
                    )
                    .rotationEffect(.degrees(-3.5))
                    .shadow(color: finColor.opacity(0.75), radius: 24)
                }
                .allowsHitTesting(false)
                .transition(.scale.combined(with: .opacity))
            }

            // Floating HUD overlays (keeps center map >90% clear!)
            VStack(spacing: 0) {
                topTickerBar
                    .padding(.horizontal, 12)
                    .padding(.top, 8)

                HStack {
                    if vm.engine?.mode != .treasureRaid {
                        extractionCountdownStrip
                    }
                    if let ev = vm.activeCityEvent {
                        liveCityEventPill(ev)
                    }
                    Spacer()
                    roadLegendPill
                }
                .padding(.horizontal, 14)
                .padding(.top, 5)
                .allowsHitTesting(false)

                // Compact 3-Step FTUE Coach Pill (auto-advances and disappears permanently once learned)
                if let step = vm.ftueStep {
                    ftueCoachPill(step: step)
                        .padding(.top, 5)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Live Neutral Mediator Q Broadcast Pill
                if let qMsg = vm.mediatorQBanner {
                    HStack(spacing: 8) {
                        Image("portrait_q")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 28, height: 28)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color(red: 0.66, green: 0.45, blue: 0.98), lineWidth: 1.6))
                        VStack(alignment: .leading, spacing: 1) {
                            Text(qMsg.headline)
                                .font(.system(size: 10, weight: .black))
                                .foregroundStyle(Color(red: 0.80, green: 0.68, blue: 1.0))
                            Text(qMsg.detail)
                                .font(.system(size: 11.5, weight: .heavy))
                                .foregroundStyle(.white)
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(Color(red: 0.14, green: 0.08, blue: 0.24).opacity(0.94)))
                    .overlay(Capsule().strokeBorder(NoirTheme.gold.opacity(0.85), lineWidth: 1.3))
                    .shadow(color: Color(red: 0.56, green: 0.30, blue: 0.96).opacity(0.55), radius: 10)
                    .padding(.top, 6)
                    .allowsHitTesting(false)
                    .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Live Non-Blocking Radio Clash Banner
                if let clash = vm.activeRadioClash {
                    radioClashBanner(clash)
                        .padding(.top, 6)
                        .allowsHitTesting(false)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Near-Miss Flash Pill
                if let nm = vm.nearMissBanner {
                    HStack(spacing: 6) {
                        Image(systemName: "bolt.fill").foregroundStyle(NoirTheme.gold)
                        Text(nm)
                            .font(.system(size: 12.5, weight: .black))
                            .foregroundStyle(.white)
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .background(Capsule().fill(NoirTheme.crimson.opacity(0.92)))
                    .overlay(Capsule().strokeBorder(NoirTheme.gold, lineWidth: 1.5))
                    .shadow(color: NoirTheme.crimson.opacity(0.6), radius: 12)
                    .padding(.top, 6)
                    .transition(.scale.combined(with: .opacity))
                } else if let toast = vm.toastMessage {
                    Text(toast)
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(NoirTheme.abyss.opacity(0.9)))
                        .overlay(Capsule().strokeBorder(NoirTheme.amber.opacity(0.85), lineWidth: 1.2))
                        .padding(.top, 6)
                        .transition(.move(edge: .top).combined(with: .opacity))
                }

                // Hot Pursuit Alert Bar (instant face-to-face detection!)
                if vm.isHotPursuitActive {
                    hotPursuitAlertBar
                        .padding(.top, 6)
                        .allowsHitTesting(false)
                        .transition(.scale.combined(with: .opacity))
                }

                // Surround Capture Gauge
                if vm.surroundPercent > 0 {
                    surroundGaugeBar
                        .padding(.top, 6)
                        .transition(.scale.combined(with: .opacity))
                }

                Spacer()

                // Bottom Edge Dock Row
                HStack(alignment: .bottom, spacing: 10) {
                    leftQRadioPanel
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 6) {
                        if vm.isClutchWindowOpen {
                            clutchSurgeButton
                                .transition(.scale.combined(with: .opacity))
                        }
                        transportAndUTurnBar
                        rightCommandDock
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }

            // Tactical Pause Overlay (3-Star Missions + Resume/Restart/Settings/Home)
            if vm.isMatchPaused {
                matchPauseOverlay
                    .transition(.opacity)
                    .zIndex(80)
            }
        }
        .animation(.spring(response: 0.28), value: vm.activeCutIn?.id)
        .animation(.spring(response: 0.26), value: vm.activeRadioClash?.id)
        .animation(.easeOut(duration: 0.2), value: vm.nearMissBanner)
        .animation(.easeOut(duration: 0.2), value: vm.surroundPercent > 0)
        .animation(.easeOut(duration: 0.2), value: vm.isHotPursuitActive)
        .animation(.easeOut(duration: 0.2), value: vm.toastMessage)
    }

    private var hotPursuitAlertBar: some View {
        let tip = vm.selectedRole == .police ? "동료 형사로 퇴로 협공!" : "변장·연막·비밀통로로 따돌리세요!"
        return TimelineView(.animation(minimumInterval: 0.12)) { tl in
            let isRed = Int(tl.date.timeIntervalSinceReferenceDate * 6.0) % 2 == 0
            let accent = isRed ? NoirTheme.crimson : NoirTheme.sirenBlue
            HStack(spacing: 8) {
                Text(String(format: "🚨 추격전 발동 · 실시간 추격 중 (%.1f초)", max(0, vm.hotPursuitRemaining)))
                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                Text("· \(tip)")
                    .font(.system(size: 10.5, weight: .heavy))
                    .foregroundStyle(NoirTheme.gold)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 6)
            .background(Capsule().fill(NoirTheme.abyss.opacity(0.94)))
            .overlay(Capsule().strokeBorder(accent, lineWidth: 2.0))
            .shadow(color: accent.opacity(0.75), radius: 12)
        }
    }

    private var extractionCountdownStrip: some View {
        let secs = Int(ceil(vm.secondsUntilBroker))
        let urgent = vm.brokerArrived || secs <= 15
        let color = urgent ? NoirTheme.crimson : NoirTheme.gold
        return HStack(spacing: 6) {
            Image(systemName: vm.brokerArrived ? "exclamationmark.triangle.fill" : "car.fill")
                .font(.system(size: 10.5, weight: .black))
                .foregroundStyle(color)
            Text(vm.brokerArrived ? "탈출 차량 도착! 진입로 봉쇄!" : "탈출 차량 도착 \(secs)초")
                .font(.system(size: 10.5, weight: .black, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(urgent ? .white : color)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(urgent ? NoirTheme.crimson.opacity(0.88) : NoirTheme.abyss.opacity(0.82)))
        .overlay(Capsule().strokeBorder(color.opacity(0.9), lineWidth: 1.0))
    }

    private func radioClashBanner(_ clash: RadioClashBanner) -> some View {
        let accent = clash.isTaunt ? NoirTheme.amber : NoirTheme.sirenBlue
        return HStack(spacing: 9) {
            Image(clash.speaker.portraitAssetName(for: .tense))
                .resizable()
                .scaledToFill()
                .frame(width: 34, height: 34)
                .clipShape(Circle())
                .overlay(Circle().stroke(accent, lineWidth: 2.0))
            VStack(alignment: .leading, spacing: 1) {
                Text(clash.speaker.displayName)
                    .font(.system(size: 9.5, weight: .black))
                    .foregroundStyle(accent)
                Text(clash.line)
                    .font(.system(size: 12, weight: .heavy))
                    .foregroundStyle(.white)
                    .lineLimit(1)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(Capsule().fill(NoirTheme.abyss.opacity(0.92)))
        .overlay(Capsule().strokeBorder(accent.opacity(0.85), lineWidth: 1.4))
        .shadow(color: accent.opacity(0.45), radius: 10)
    }

    // MARK: - Top Slim LED Situation Bar

    private func liveCityEventPill(_ ev: ActiveCityEvent) -> some View {
        let color = NoirTheme.color(hex: ev.kind.colorHex)
        return HStack(spacing: 6) {
            Image(systemName: ev.kind.sfSymbol)
                .font(.system(size: 10.5, weight: .black))
                .foregroundStyle(color)
            Text("\(ev.kind.title) \(Int(ceil(ev.remainingSeconds)))초")
                .font(.system(size: 10.5, weight: .black, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.white)
            Text("· \(ev.kind.detail)")
                .font(.system(size: 9.5, weight: .bold))
                .foregroundStyle(color)
                .lineLimit(1)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(NoirTheme.abyss.opacity(0.92)))
        .overlay(Capsule().strokeBorder(color, lineWidth: 1.4))
        .shadow(color: color.opacity(0.6), radius: 8)
    }

    private func ftueCoachPill(step: Int) -> some View {
        let tip: String = {
            switch step {
            case 0: return "지도의 교차로를 탭하거나 말을 드래그해 이동하세요"
            case 1: return "우하단 4종 이동 수단과 '유턴/역유턴' 버튼을 써 보세요"
            default: return "폭주/질주 버튼과 장비 슬롯으로 추격전을 뒤집으세요"
            }
        }()
        return HStack(spacing: 8) {
            NoirStampBadge(text: "가이드 \(step + 1)/3", color: NoirTheme.gold)
            Text(tip)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.white)
            Button { vm.dismissFTUE() } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 13))
                    .foregroundStyle(NoirTheme.mutedText)
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
        .background(Capsule().fill(NoirTheme.abyss.opacity(0.92)))
        .overlay(Capsule().strokeBorder(NoirTheme.gold.opacity(0.75), lineWidth: 1.1))
    }

    private var matchPauseOverlay: some View {
        ZStack {
            Color.black.opacity(0.68).ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("일시정지")
                            .font(.system(size: 11, weight: .black, design: .monospaced))
                            .foregroundStyle(NoirTheme.gold)
                        Text("\(vm.selectedChapter.districtName) · \(vm.selectedChapter.title)")
                            .font(.system(size: 20, weight: .black))
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    NoirStampBadge(text: vm.selectedDifficulty.displayName, color: NoirTheme.amber)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("3스타 전술 미션")
                        .font(.system(size: 10.5, weight: .black, design: .monospaced))
                        .foregroundStyle(NoirTheme.teal)
                    ForEach(vm.activeMissions) { m in
                        HStack(spacing: 8) {
                            Image(systemName: m.completed ? "star.fill" : "star")
                                .font(.system(size: 12, weight: .black))
                                .foregroundStyle(m.completed ? NoirTheme.gold : NoirTheme.mutedText)
                            Text(m.title)
                                .font(.system(size: 12, weight: m.completed ? .bold : .medium))
                                .foregroundStyle(m.completed ? .white : NoirTheme.paperText.opacity(0.85))
                        }
                    }
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 12).fill(NoirTheme.panel))

                if let ev = vm.activeCityEvent {
                    HStack(spacing: 8) {
                        Image(systemName: ev.kind.sfSymbol).foregroundStyle(NoirTheme.color(hex: ev.kind.colorHex))
                        Text("진행 중 이벤트: \(ev.kind.title) — \(ev.kind.detail)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(.white)
                    }
                }

                HStack(spacing: 10) {
                    Button { vm.resumeMatch() } label: {
                        Label("계속하기", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.gold, foreground: NoirTheme.abyss))

                    Button { vm.rematchCurrentChapter() } label: {
                        Label("다시 시작", systemImage: "arrow.clockwise").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.sirenBlue, foreground: NoirTheme.abyss))
                }

                HStack(spacing: 10) {
                    Button {
                        vm.showSettingsSheet = true
                    } label: {
                        Label("설정", systemImage: "slider.horizontal.3")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(NoirTheme.paperText)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(NoirTheme.panel))
                    }
                    Button {
                        vm.exitMatchToHome()
                    } label: {
                        Label("타이틀로", systemImage: "house.fill")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(NoirTheme.crimson)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 10).fill(NoirTheme.panel))
                    }
                }
            }
            .padding(22)
            .frame(width: 420)
            .noirCard(border: NoirTheme.gold.opacity(0.6), fill: NoirTheme.slate, radius: 18)
        }
    }

    private var topTickerBar: some View {
        HStack(spacing: 9) {
            Button { vm.toggleMatchPause() } label: {
                Image(systemName: "pause.fill")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(NoirTheme.paperText)
                    .frame(width: 30, height: 28)
                    .noirCard(radius: 8)
            }

            HStack(spacing: 5) {
                Circle()
                    .fill(vm.isFeverTime ? NoirTheme.gold : (vm.engine?.mode == .treasureRaid ? NoirTheme.amber : (vm.selectedRole == .police ? NoirTheme.sirenBlue : NoirTheme.amber)))
                    .frame(width: 7, height: 7)
                Text(vm.engine?.mode == .treasureRaid ? "보물 레이드" : "\(vm.selectedChapter.districtName) · \(vm.selectedRole.displayName)")
                    .font(.system(size: 12, weight: .black))
                    .foregroundStyle(.white)
            }

            // 3-Act Badge (or Raid Wanted Stars!)
            if vm.engine?.mode == .treasureRaid {
                HStack(spacing: 2) {
                    ForEach(1...3, id: \.self) { star in
                        Image(systemName: star <= vm.wantedStars ? "star.fill" : "star")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(star <= vm.wantedStars ? NoirTheme.crimson : NoirTheme.mutedText.opacity(0.4))
                    }
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(Capsule().fill(NoirTheme.crimson.opacity(0.18)))
            } else {
                NoirStampBadge(text: "\(vm.currentAct)막", color: vm.currentAct == 3 ? NoirTheme.crimson : (vm.currentAct == 2 ? NoirTheme.amber : NoirTheme.teal))
            }

            timeOfDayBadge(vm.selectedChapter.timeOfDay)

            Divider().frame(height: 14).overlay(NoirTheme.border)

            // Tabular Clock
            HStack(spacing: 4) {
                Image(systemName: vm.raidRemainingSeconds != nil ? "timer" : "clock.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(vm.isFeverTime ? NoirTheme.gold : (vm.raidRemainingSeconds != nil && (vm.raidRemainingSeconds ?? 99) < 45 ? NoirTheme.crimson : NoirTheme.sirenBlue))
                Text(clockString)
                    .font(.system(size: 13, weight: .black, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(vm.isFeverTime ? NoirTheme.gold : .white)
            }

            Divider().frame(height: 14).overlay(NoirTheme.border)

            // Available Cash
            HStack(spacing: 4) {
                Text("\(vm.availableCash)만")
                    .font(.system(size: 12.5, weight: .black, design: .monospaced))
                    .foregroundStyle(NoirTheme.gold)
                if vm.lockedCash > 0 {
                    Text("(묶임 \(vm.lockedCash))")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(NoirTheme.amber)
                }
            }

            // Combo Multiplier Badge with subtle dopamine glow
            if vm.comboMultiplier > 1.0 {
                NoirStampBadge(text: String(format: "🔥 ×%.1f", vm.comboMultiplier), color: NoirTheme.gold)
                    .shadow(color: NoirTheme.gold.opacity(0.75), radius: 8)
            }

            Divider().frame(height: 14).overlay(NoirTheme.border)

            HStack(spacing: 3) {
                Image(systemName: "sparkles").font(.system(size: 10.5)).foregroundStyle(NoirTheme.gold)
                Text("\(vm.treasuresClaimedCount)/\(vm.treasuresTotalCount)")
                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    .foregroundStyle(NoirTheme.paperText)
            }

            Divider().frame(height: 14).overlay(NoirTheme.border)

            HStack(spacing: 3) {
                Image(systemName: "arrow.uturn.backward.circle.fill")
                    .font(.system(size: 11))
                    .foregroundStyle(vm.uTurnTickets > 0 ? NoirTheme.teal : NoirTheme.mutedText)
                Text("유턴 \(vm.uTurnTickets)")
                    .font(.system(size: 11, weight: .black, design: .monospaced))
                    .foregroundStyle(vm.uTurnTickets > 0 ? NoirTheme.paperText : NoirTheme.mutedText)
            }

            Spacer(minLength: 4)

            if vm.empSlowActive {
                NoirStampBadge(text: "EMP 둔화", color: NoirTheme.sirenBlue)
            }
            if vm.chopperSpotActive {
                NoirStampBadge(text: "헬기 추적", color: NoirTheme.crimson)
            }

            if let gimmick = vm.activeGimmickBanner {
                Text(vm.selectedChapter.gimmick == .bridgeLift ? "\(gimmick) · \(vm.bridgeOpen ? "통행" : "도개")" : gimmick)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(vm.selectedChapter.gimmick == .bridgeLift && !vm.bridgeOpen ? NoirTheme.crimson : NoirTheme.teal)
                    .lineLimit(1)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Capsule().fill(NoirTheme.teal.opacity(0.14)))
            }

            Button { vm.cycleSpeed() } label: {
                Text(vm.isSlowMoActive ? "0.15x" : "x\(Int(vm.currentSpeed))")
                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    .foregroundStyle(vm.isSlowMoActive ? NoirTheme.gold : NoirTheme.paperText)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(RoundedRectangle(cornerRadius: 7).fill(vm.isSlowMoActive ? NoirTheme.crimson.opacity(0.35) : NoirTheme.panel))
                    .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(NoirTheme.border.opacity(0.7), lineWidth: 1))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .noirCard(radius: 12)
    }

    private func timeOfDayBadge(_ timeOfDay: TimeOfDay) -> some View {
        let (icon, label, color): (String, String, Color) = {
            switch timeOfDay {
            case .day: return ("sun.max.fill", "한낮", NoirTheme.gold)
            case .dawn: return ("sunrise.fill", "새벽", NoirTheme.amber)
            case .nightRain: return ("cloud.rain.fill", "밤비", NoirTheme.sirenBlue)
            }
        }()
        return HStack(spacing: 3) {
            Image(systemName: icon)
                .font(.system(size: 9.5, weight: .bold))
            Text(label)
                .font(.system(size: 10, weight: .heavy))
        }
        .foregroundStyle(color)
        .padding(.horizontal, 7)
        .padding(.vertical, 3)
        .background(Capsule().fill(color.opacity(0.16)))
        .overlay(Capsule().strokeBorder(color.opacity(0.45), lineWidth: 0.8))
    }

    private var roadLegendPill: some View {
        HStack(spacing: 10) {
            // 고속도로 (slate deck + yellow double median)
            HStack(spacing: 4) {
                ZStack {
                    Capsule().fill(Color(red: 0.20, green: 0.27, blue: 0.36)).frame(width: 22, height: 6.5)
                    VStack(spacing: 1) {
                        Rectangle().fill(Color(red: 0.98, green: 0.80, blue: 0.08)).frame(width: 20, height: 0.9)
                        Rectangle().fill(Color(red: 0.98, green: 0.80, blue: 0.08)).frame(width: 20, height: 0.9)
                    }
                }
                Text("고속도로")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(NoirTheme.paperText.opacity(0.92))
            }

            // 일반도로 (gray road + dashed white centerline)
            HStack(spacing: 4) {
                ZStack {
                    Capsule().fill(Color(red: 0.38, green: 0.46, blue: 0.56)).frame(width: 22, height: 4.5)
                    HStack(spacing: 2.5) {
                        Rectangle().fill(Color.white.opacity(0.85)).frame(width: 4, height: 0.9)
                        Rectangle().fill(Color.white.opacity(0.85)).frame(width: 4, height: 0.9)
                        Rectangle().fill(Color.white.opacity(0.85)).frame(width: 4, height: 0.9)
                    }
                }
                Text("일반도로")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(NoirTheme.paperText.opacity(0.92))
            }

            // 동적 교통망 범례 (지하철 / KTX 철도 / 여객선 항로 / 급행 BRT)
            let tKind = vm.engine?.chapter.transitKind ?? .subway
            let tHex = vm.engine?.chapter.transitLineHex ?? "#8B5CF6"
            let tColor = NoirTheme.color(hex: tHex)
            HStack(spacing: 4) {
                ZStack {
                    if tKind == .ferry {
                        HStack(spacing: 2.5) {
                            Capsule().fill(tColor).frame(width: 5.5, height: 2.4)
                            Capsule().fill(tColor.opacity(0.75)).frame(width: 5.5, height: 2.4)
                            Capsule().fill(tColor).frame(width: 5.5, height: 2.4)
                        }
                    } else if tKind == .brt {
                        Capsule().fill(tColor.opacity(0.85)).frame(width: 22, height: 5.5)
                        Capsule().fill(Color.white.opacity(0.85)).frame(width: 14, height: 1.2)
                    } else {
                        Capsule().fill(tColor.opacity(0.32)).frame(width: 22, height: 6.5)
                        HStack(spacing: 2.8) {
                            ForEach(0..<4, id: \.self) { _ in
                                Rectangle().fill(tColor.opacity(0.85)).frame(width: 1.4, height: 5.8)
                            }
                        }
                        VStack(spacing: 2.1) {
                            Rectangle().fill(Color.white.opacity(0.95)).frame(width: 21, height: 0.9)
                            Rectangle().fill(Color.white.opacity(0.95)).frame(width: 21, height: 0.9)
                        }
                    }
                }
                Text(tKind.displayName)
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(NoirTheme.paperText.opacity(0.92))
            }

            // 비밀통로 (amber-orange dotted path + diamond)
            HStack(spacing: 4) {
                HStack(spacing: 2.2) {
                    Rectangle().fill(Color(red: 0.98, green: 0.62, blue: 0.04)).frame(width: 4.5, height: 4.5).rotationEffect(.degrees(45))
                    Capsule().fill(Color(red: 0.98, green: 0.57, blue: 0.24)).frame(width: 4.0, height: 2.2)
                    Capsule().fill(Color(red: 0.98, green: 0.57, blue: 0.24)).frame(width: 4.0, height: 2.2)
                    Rectangle().fill(Color(red: 0.98, green: 0.62, blue: 0.04)).frame(width: 4.5, height: 4.5).rotationEffect(.degrees(45))
                }
                Text("비밀통로")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(NoirTheme.paperText.opacity(0.92))
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(NoirTheme.abyss.opacity(0.80)))
        .overlay(Capsule().strokeBorder(NoirTheme.border.opacity(0.65), lineWidth: 0.8))
    }

    // MARK: - Persona-5 / Ace-Attorney Full-Width Diagonal Cut-In Slash Strip

    private func cutInOverlay(_ cutIn: MindGameCutInBanner) -> some View {
        let accent = cutIn.isPlayerWin ? NoirTheme.gold : NoirTheme.crimson
        let intensePortrait = cutIn.speaker.portraitAssetName(for: .twist)
        return GeometryReader { geo in
            ZStack {
                // Dark diagonal backing slash spanning full screen width (purely decorative)
                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [NoirTheme.abyss.opacity(0.95), accent.opacity(0.32), NoirTheme.abyss.opacity(0.95)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .frame(width: geo.size.width * 1.25, height: 112)
                    .overlay(
                        VStack(spacing: 0) {
                            Rectangle().fill(accent).frame(height: 3.5)
                            Spacer()
                            Rectangle().fill(accent).frame(height: 3.5)
                        }
                    )
                    .overlay(
                        Canvas { ctx, size in
                            for i in 0..<18 {
                                let y = CGFloat(i) * (size.height / 18.0) + 3
                                var p = Path()
                                p.move(to: CGPoint(x: CGFloat((i * 73) % 140), y: y))
                                p.addLine(to: CGPoint(x: size.width, y: y - 4))
                                ctx.stroke(p, with: .color(accent.opacity(i % 3 == 0 ? 0.35 : 0.14)), lineWidth: i % 4 == 0 ? 2.2 : 1.0)
                            }
                        }
                    )
                    .rotationEffect(.degrees(-3.5))
                    .shadow(color: accent.opacity(0.65), radius: 22)
                    .position(x: geo.size.width * 0.5, y: geo.size.height * 0.41)

                // Large intense character portrait + bold slanted typography strictly bounded to viewport width
                HStack(spacing: 20) {
                    Spacer(minLength: 24)
                    VStack(alignment: .trailing, spacing: 3) {
                        Text(cutIn.isPlayerWin ? "COUNTER!" : "ALERT!")
                            .font(.system(size: 11.5, weight: .black, design: .monospaced))
                            .tracking(2.5)
                            .foregroundStyle(accent)
                        Text(cutIn.headline)
                            .font(.system(size: 30, weight: .black))
                            .foregroundStyle(.white)
                            .shadow(color: accent.opacity(0.85), radius: 10)
                        Text(cutIn.detail)
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundStyle(NoirTheme.paperText)
                    }
                    .rotationEffect(.degrees(-3.5))

                    Image(intensePortrait)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 144, height: 144)
                        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 18, style: .continuous)
                                .strokeBorder(accent, lineWidth: 3.5)
                        )
                        .shadow(color: accent.opacity(0.75), radius: 18)
                }
                .padding(.horizontal, 42)
                .frame(width: geo.size.width)
                .position(x: geo.size.width * 0.5, y: geo.size.height * 0.41)
            }
            .frame(width: geo.size.width, height: geo.size.height)
            .clipped()
        }
    }

    // MARK: - Surround Gauge

    private var surroundGaugeBar: some View {
        let pct = min(100, max(0, vm.surroundPercent))
        let isCapped = pct >= 79 && pct < 81
        return HStack(spacing: 10) {
            Image(systemName: isCapped ? "exclamationmark.triangle.fill" : "scope")
                .foregroundStyle(isCapped ? NoirTheme.amber : NoirTheme.crimson)
                .font(.system(size: 13, weight: .black))
            Text(isCapped ? "포위 80% 정체 — 다른 길목 협공 필요!" : "포위율 \(Int(pct))%")
                .font(.system(size: 11.5, weight: .black))
                .foregroundStyle(.white)
            GeometryReader { barGeo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule()
                        .fill(LinearGradient(colors: [NoirTheme.amber, NoirTheme.crimson], startPoint: .leading, endPoint: .trailing))
                        .frame(width: barGeo.size.width * (pct / 100.0))
                }
            }
            .frame(width: 110, height: 8)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .noirCard(border: NoirTheme.crimson.opacity(0.85), fill: NoirTheme.abyss.opacity(0.92), radius: 99)
    }

    // MARK: - Bottom-Left Collapsible Q Radio + Hot/Cold Radar & Critical Dig

    private var leftQRadioPanel: some View {
        VStack(alignment: .leading, spacing: 6) {
            if vm.radarReading.nearestSpotId != nil {
                HStack(spacing: 8) {
                    Circle()
                        .fill(radarTierColor(vm.radarReading.tier))
                        .frame(width: 9, height: 9)
                        .shadow(color: radarTierColor(vm.radarReading.tier), radius: 6)
                    Text("보물 레이더 · \(vm.radarReading.tier.label)")
                        .font(.system(size: 10.5, weight: .black))
                        .foregroundStyle(radarTierColor(vm.radarReading.tier))
                    Text(vm.radarReading.compassHint)
                        .font(.system(size: 10, weight: .semibold, design: .monospaced))
                        .foregroundStyle(NoirTheme.paperText)
                    Spacer()
                    if vm.isCriticalDigOpen {
                        Button { vm.searchTreasureNow() } label: {
                            Text("지금 탭! 은밀발굴")
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundStyle(NoirTheme.abyss)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(NoirTheme.gold))
                                .shadow(color: NoirTheme.gold.opacity(0.8), radius: 8)
                        }
                    } else if vm.canSearchHere {
                        Button { vm.searchTreasureNow() } label: {
                            Text("탐색")
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundStyle(NoirTheme.abyss)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(NoirTheme.gold))
                        }
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .noirCard(border: vm.isCriticalDigOpen ? NoirTheme.gold : radarTierColor(vm.radarReading.tier).opacity(0.6), radius: 10)
                .frame(maxWidth: 300)
            }

            if vm.selectedRole == .thief, let booking = vm.activeTaxiBooking, !booking.cancelled {
                HStack(spacing: 8) {
                    Image(systemName: "car.side.fill").foregroundStyle(NoirTheme.gold)
                    Text("택시 배차 중 · \(Int(booking.timeRemaining))초")
                        .font(.system(size: 11, weight: .black))
                        .foregroundStyle(NoirTheme.gold)
                    Spacer()
                    Button { vm.cancelActiveTaxi() } label: {
                        Text("취소·우회")
                            .font(.system(size: 10.5, weight: .black))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 9)
                            .padding(.vertical, 4)
                            .background(Capsule().fill(NoirTheme.crimson))
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .noirCard(border: NoirTheme.gold.opacity(0.8), radius: 10)
                .frame(maxWidth: 300)
            }

            // Independent Neutral Mediator Q Button & Drawer (serves neither side exclusively)
            if vm.showMediatorQDrawer {
                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Image("portrait_q")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 24, height: 24)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(NoirTheme.gold, lineWidth: 1.2))
                        Text("중재자 Q · 중립 거래")
                            .font(.system(size: 10.5, weight: .black))
                            .foregroundStyle(NoirTheme.gold)
                        Spacer()
                        Button {
                            withAnimation(.spring(response: 0.22)) { vm.showMediatorQDrawer = false }
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                    }
                    Text("경찰·도둑 어느 편도 아닌 제3자 정보 중재자")
                        .font(.system(size: 9.2, weight: .semibold))
                        .foregroundStyle(Color(red: 0.80, green: 0.72, blue: 0.98))
                    ForEach(MediatorQDeal.allCases, id: \.self) { deal in
                        let usedShift = (deal == .brokerShift && (vm.mediatorQBrokerShiftUsed || vm.brokerArrived))
                        let disabled = vm.mediatorQCooldown > 0 || usedShift || vm.availableCash < deal.cost
                        Button {
                            vm.executeMediatorQDeal(deal)
                        } label: {
                            HStack(spacing: 7) {
                                Image(systemName: deal.sfSymbol)
                                    .font(.system(size: 11.5, weight: .bold))
                                    .foregroundStyle(disabled ? NoirTheme.mutedText : NoirTheme.gold)
                                Text(deal.title(for: vm.selectedRole))
                                    .font(.system(size: 10.5, weight: .bold))
                                    .foregroundStyle(disabled ? NoirTheme.mutedText : .white)
                                Spacer()
                                Text(usedShift ? "사용됨" : "\(deal.cost)만")
                                    .font(.system(size: 9.5, weight: .black, design: .monospaced))
                                    .foregroundStyle(disabled ? NoirTheme.mutedText : Color(red: 0.82, green: 0.68, blue: 1.0))
                            }
                            .padding(.horizontal, 9)
                            .padding(.vertical, 6)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(disabled ? 0.04 : 0.09)))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color(red: 0.66, green: 0.45, blue: 0.98).opacity(disabled ? 0.25 : 0.65), lineWidth: 0.9))
                        }
                        .disabled(disabled)
                    }
                }
                .padding(9)
                .frame(maxWidth: 280)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(red: 0.11, green: 0.07, blue: 0.19).opacity(0.95)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(NoirTheme.gold.opacity(0.72), lineWidth: 1.3))
                .shadow(color: Color(red: 0.56, green: 0.30, blue: 0.96).opacity(0.45), radius: 10)
            }

            Button {
                withAnimation(.spring(response: 0.24)) { vm.showMediatorQDrawer.toggle() }
                vm.audio.play(.uiTap, volumeScale: 0.65)
            } label: {
                HStack(spacing: 7) {
                    Image("portrait_q")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 24, height: 24)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(NoirTheme.gold, lineWidth: 1.4))
                    Text("중재자 Q")
                        .font(.system(size: 10.5, weight: .black))
                        .foregroundStyle(.white)
                    NoirStampBadge(
                        text: vm.mediatorQCooldown > 0 ? "\(Int(ceil(vm.mediatorQCooldown)))초" : "중립 거래",
                        color: Color(red: 0.72, green: 0.50, blue: 1.0)
                    )
                }
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Capsule().fill(Color(red: 0.12, green: 0.07, blue: 0.22).opacity(0.92)))
                .overlay(Capsule().strokeBorder(NoirTheme.gold.opacity(0.68), lineWidth: 1.1))
            }

            // Role-Separated Tactical Radio (112 Dispatch vs Thief Ally / Solo Receiver)
            let isPolice = vm.selectedRole == .police
            let radioAccent = isPolice ? NoirTheme.sirenBlue : NoirTheme.amber
            let radioTitle = isPolice ? "112 수사상황실" : vm.thiefAllyTier.radioTitle
            HStack(spacing: 8) {
                Button {
                    withAnimation(.spring(response: 0.28)) { vm.isQExpanded.toggle() }
                } label: {
                    if !isPolice && vm.thiefAllyTier == .none {
                        Image(systemName: "antenna.radiowaves.left.and.right")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(NoirTheme.amber.opacity(0.85))
                            .frame(width: 38, height: 38)
                            .background(Circle().fill(NoirTheme.panel))
                            .overlay(Circle().stroke(NoirTheme.amber.opacity(0.55), lineWidth: 1.6))
                    } else {
                        Image(isPolice ? "portrait_haejin" : "portrait_okbun")
                            .resizable()
                            .scaledToFill()
                            .frame(width: 38, height: 38)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(radioAccent, lineWidth: 1.8))
                    }
                }

                if vm.isQExpanded {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text(radioTitle)
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundStyle(radioAccent)
                            qRadioWaveform
                            Spacer()
                            if vm.isBlockTargetingMode {
                                Text("길목을 터치하세요").font(.system(size: 9.5, weight: .black)).foregroundStyle(NoirTheme.crimson)
                            } else if vm.isTaxiBookingMode {
                                Text("예약 목적지 터치").font(.system(size: 9.5, weight: .black)).foregroundStyle(NoirTheme.gold)
                            }
                        }
                        Text(vm.qAdvice.message)
                            .font(.system(size: 11.2, weight: .semibold))
                            .foregroundStyle(NoirTheme.paperText)
                            .lineLimit(2)
                    }
                    .frame(maxWidth: 224, alignment: .leading)
                }
            }
            .padding(7)
            .noirCard(border: radioAccent.opacity(0.55), radius: 12)
        }
    }

    // MARK: - Real-Time Interactive Clutch Surge Timing Button

    private var clutchSurgeButton: some View {
        let isPolice = vm.selectedRole == .police
        let accent = isPolice ? NoirTheme.sirenBlue : NoirTheme.gold
        let progress = max(0, min(1, vm.clutchWindowRemaining / ChaseEngine.clutchWindowDuration))
        let label = isPolice ? "⚡ 결정타! 지금 탭!" : "⚡ 역전 돌파! 지금 탭!"
        return TimelineView(.animation(minimumInterval: 0.06)) { tl in
            let pulse = 1.0 + 0.06 * sin(tl.date.timeIntervalSinceReferenceDate * 18.0)
            Button { vm.triggerClutchSurge() } label: {
                HStack(spacing: 10) {
                    ZStack {
                        Circle().stroke(accent.opacity(0.28), lineWidth: 3.5)
                        Circle()
                            .trim(from: 0, to: progress)
                            .stroke(accent, style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                            .rotationEffect(.degrees(-90))
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(accent)
                    }
                    .frame(width: 30, height: 30)

                    VStack(alignment: .leading, spacing: 1) {
                        Text(label)
                            .font(.system(size: 13, weight: .black))
                            .foregroundStyle(.white)
                        Text(String(format: "%.1f초 내 입력 · 콤보 UP", max(0, vm.clutchWindowRemaining)))
                            .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                            .monospacedDigit()
                            .foregroundStyle(accent)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(
                    Capsule().fill(
                        LinearGradient(
                            colors: [NoirTheme.abyss.opacity(0.95), accent.opacity(0.28)],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                )
                .overlay(Capsule().strokeBorder(accent, lineWidth: 2.2))
                .shadow(color: accent.opacity(0.85), radius: 14)
                .scaleEffect(pulse)
            }
            .buttonStyle(TactilePressStyle())
        }
    }

    // MARK: - Bottom-Right Dynamic 2-Slot Loadout Command Dock

    private var rightCommandDock: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(vm.unitsSnapshot) { unit in
                    let isSel = unit.id == vm.selectedUnitId
                    let policeNum = unit.id == 0 ? 1 : (unit.id == 1 ? 2 : 3)
                    Button { vm.selectUnit(unit.id) } label: {
                        VStack(spacing: 2) {
                            ZStack(alignment: .bottomTrailing) {
                                Image(unit.resolvedPortraitAssetName)
                                    .resizable()
                                    .scaledToFill()
                                    .frame(width: 38, height: 38)
                                    .clipShape(Circle())
                                    .overlay(Circle().stroke(
                                        isSel ? NoirTheme.gold : (unit.role == .police ? NoirTheme.sirenBlue : NoirTheme.amber),
                                        lineWidth: isSel ? 2.5 : 1.5
                                    ))
                                HStack(spacing: 1) {
                                    if unit.role == .police {
                                        Image(systemName: "shield.fill")
                                            .font(.system(size: 6.5, weight: .black))
                                    }
                                    Text(unit.role == .police ? "\(policeNum)" : "K")
                                        .font(.system(size: 8.5, weight: .black))
                                }
                                .foregroundStyle(.white)
                                .padding(.horizontal, unit.role == .police ? 4 : 5)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(unit.role == .police ? NoirTheme.policeRoyal : NoirTheme.crimson))
                                .overlay(Capsule().strokeBorder(unit.role == .police ? NoirTheme.gold : .white, lineWidth: 0.9))
                            }
                            Text(unit.label)
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(isSel ? NoirTheme.gold : NoirTheme.paperText.opacity(0.88))
                                .lineLimit(1)
                                .fixedSize(horizontal: true, vertical: false)
                        }
                        .frame(minWidth: 44)
                    }
                    .buttonStyle(.plain)
                }
            }

            // 4-mode transport selector moved to dedicated bar above dock for generous breathing room

            Divider().frame(height: 30).overlay(NoirTheme.border)

            // Dynamic 3-Slot Equipped Deck Buttons
            ForEach(vm.activeLoadout, id: \.self) { kind in
                equipButton(kind, active: (kind == .roadblock && vm.isBlockTargetingMode) || (kind == .waitTaxi && vm.isTaxiBookingMode))
            }

            // 1-Tap Glowing Tactical Field Item Button (picked up from map supply crates!)
            if let fieldItem = vm.heldFieldItem {
                Button { vm.useHeldFieldItem() } label: {
                    VStack(spacing: 2) {
                        Image(systemName: fieldItem.sfSymbol).font(.system(size: 13.5, weight: .black))
                        Text(fieldItem.shortLabel).font(.system(size: 8.8, weight: .black))
                    }
                    .foregroundStyle(NoirTheme.abyss)
                    .frame(width: 52, height: 42)
                    .background(
                        RoundedRectangle(cornerRadius: 9).fill(
                            LinearGradient(
                                colors: vm.selectedRole == .police
                                    ? [Color(red: 0.42, green: 0.92, blue: 1.0), NoirTheme.teal]
                                    : [NoirTheme.gold, Color(red: 1.0, green: 0.56, blue: 0.12)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                    )
                    .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(Color.white, lineWidth: 1.5))
                    .shadow(color: (vm.selectedRole == .police ? Color.cyan : NoirTheme.gold).opacity(0.75), radius: 8)
                }
                .buttonStyle(TactilePressStyle())
            }

            // 1-Tap Urgent Sprint / Boost Button (with ready-pulse glow)
            let sprintCD = vm.sprintCooldown
            let sprintReady = sprintCD <= 0
            Button { vm.triggerUrgentSprint() } label: {
                VStack(spacing: 2) {
                    Image(systemName: "flame.fill").font(.system(size: 13, weight: .black))
                    Text(sprintReady ? (vm.selectedRole == .police ? "폭주" : "질주") : "\(Int(ceil(sprintCD)))초")
                        .font(.system(size: 9.5, weight: .black))
                }
                .foregroundStyle(sprintReady ? NoirTheme.abyss : NoirTheme.mutedText)
                .frame(width: 50, height: 42)
                .background(RoundedRectangle(cornerRadius: 9).fill(sprintReady ? (vm.selectedRole == .police ? NoirTheme.sirenBlue : NoirTheme.gold) : NoirTheme.panel))
                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(sprintReady ? Color.white.opacity(0.85) : NoirTheme.border.opacity(0.4), lineWidth: sprintReady ? 1.4 : 1.0))
                .shadow(color: sprintReady ? (vm.selectedRole == .police ? NoirTheme.sirenBlue : NoirTheme.gold).opacity(0.65) : .clear, radius: 7)
            }
            .buttonStyle(TactilePressStyle())
            .disabled(!sprintReady)

            if vm.selectedRole == .thief {
                Button { vm.triggerDisguise() } label: {
                    VStack(spacing: 2) {
                        Image(systemName: "theatermasks.fill").font(.system(size: 13, weight: .bold))
                        Text("변장 \(vm.disguiseCharges)").font(.system(size: 9.5, weight: .heavy))
                    }
                    .foregroundStyle(vm.canDisguise ? NoirTheme.abyss : NoirTheme.mutedText)
                    .frame(width: 52, height: 42)
                    .background(RoundedRectangle(cornerRadius: 9).fill(vm.canDisguise ? NoirTheme.magentaClue : NoirTheme.panel))
                }
                .buttonStyle(TactilePressStyle())
                .disabled(!vm.canDisguise)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .noirCard(radius: 14)
    }

    // MARK: - Dedicated 4-Mode Transport Strip & Dynamic U-Turn Action

    private var transportAndUTurnBar: some View {
        let modes = vm.selectedRole == .police ? TransportMode.policeSelectable : TransportMode.thiefSelectable
        return HStack(spacing: 5) {
            ForEach(modes, id: \.self) { mode in
                transportModeChip(mode)
            }
            Divider().frame(height: 26).overlay(NoirTheme.border)
            uTurnActionChip
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .noirCard(border: NoirTheme.border.opacity(0.85), fill: NoirTheme.abyss.opacity(0.92), radius: 12)
    }

    private func transportModeChip(_ mode: TransportMode) -> some View {
        let isActive = vm.selectedTransport == mode
        let fare: Int = {
            if vm.selectedRole == .police { return 0 }
            if mode == .allyCar && vm.thiefAllyTier == .syndicate { return 25 }
            return mode.cost
        }()
        let activeColor: Color = {
            switch mode {
            case .car: return NoirTheme.sirenBlue
            case .moto: return Color(red: 0.35, green: 0.88, blue: 1.0)
            case .metro: return Color(red: 0.65, green: 0.45, blue: 0.98)
            case .taxi: return NoirTheme.gold
            case .allyCar: return Color(red: 0.98, green: 0.44, blue: 0.24)
            default: return NoirTheme.teal
            }
        }()
        return Button { vm.setSelectedTransport(mode) } label: {
            HStack(spacing: 4) {
                Image(systemName: mode.sfSymbol)
                    .font(.system(size: 11, weight: .bold))
                VStack(alignment: .leading, spacing: 0) {
                    Text(mode.shortDockLabel)
                        .font(.system(size: 9.5, weight: .black))
                        .lineLimit(1)
                    if fare > 0 {
                        Text("\(fare)만")
                            .font(.system(size: 7.5, weight: .bold, design: .monospaced))
                            .opacity(0.88)
                    }
                }
            }
            .foregroundStyle(isActive ? NoirTheme.abyss : NoirTheme.paperText)
            .padding(.horizontal, 8)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: 8).fill(isActive ? activeColor : NoirTheme.panel.opacity(0.95)))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(isActive ? Color.white.opacity(0.8) : NoirTheme.border.opacity(0.5), lineWidth: 1))
        }
        .buttonStyle(TactilePressStyle())
    }

    private var uTurnActionChip: some View {
        let activeMode = vm.selectedUnitActiveTransport
        let isMetro = (activeMode == .metro)
        let isVehicle = activeMode.isRoadVehicle
        let enabled = vm.canExecuteUTurn
        let (label, sublabel, tint): (String, String?, Color) = {
            if isMetro {
                if vm.isSelectedUnitMetroUTurnPending {
                    return ("예약됨", "다음역", Color(red: 0.18, green: 0.83, blue: 0.75))
                }
                return ("역유턴", "무료", Color(red: 0.18, green: 0.83, blue: 0.75))
            }
            if isVehicle {
                return ("유턴 \(vm.uTurnTickets)", vm.uTurnTickets > 0 ? "유턴권" : "소진", vm.selectedRole == .police ? NoirTheme.sirenBlue : NoirTheme.gold)
            }
            return ("되돌기", "무료", NoirTheme.teal)
        }()
        return Button { vm.triggerUTurn() } label: {
            HStack(spacing: 4) {
                Image(systemName: "arrow.uturn.backward.circle.fill")
                    .font(.system(size: 12, weight: .black))
                VStack(alignment: .leading, spacing: 0) {
                    Text(label)
                        .font(.system(size: 9.5, weight: .black, design: .monospaced))
                        .lineLimit(1)
                    if let sublabel {
                        Text(sublabel)
                            .font(.system(size: 7.5, weight: .bold))
                            .opacity(0.88)
                    }
                }
            }
            .foregroundStyle(enabled ? NoirTheme.abyss : NoirTheme.mutedText)
            .padding(.horizontal, 9)
            .frame(height: 30)
            .background(RoundedRectangle(cornerRadius: 8).fill(enabled ? tint : NoirTheme.panel.opacity(0.75)))
            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(enabled ? Color.white.opacity(0.85) : NoirTheme.border.opacity(0.35), lineWidth: 1))
            .shadow(color: enabled ? tint.opacity(0.6) : .clear, radius: 6)
        }
        .buttonStyle(TactilePressStyle())
        .disabled(!enabled)
    }

    private func equipButton(_ kind: EquipmentKind, active: Bool) -> some View {
        let onCooldown = vm.equipCooldown > 0
        return Button { vm.useEquipment(kind) } label: {
            VStack(spacing: 2) {
                Image(systemName: kind.sfSymbol).font(.system(size: 13, weight: .bold))
                Text(onCooldown ? "\(Int(ceil(vm.equipCooldown)))초" : kind.shortLabel)
                    .font(.system(size: 9.0, weight: .heavy))
            }
            .foregroundStyle(active ? NoirTheme.abyss : (onCooldown ? NoirTheme.mutedText : NoirTheme.paperText))
            .frame(width: 48, height: 42)
            .background(RoundedRectangle(cornerRadius: 9).fill(active ? NoirTheme.amber : NoirTheme.panel.opacity(0.95)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(active ? NoirTheme.gold : NoirTheme.border.opacity(0.55), lineWidth: 1))
        }
        .buttonStyle(TactilePressStyle())
        .disabled(onCooldown)
    }

    private var qRadioWaveform: some View {
        TimelineView(.animation(minimumInterval: 0.08)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            let active = vm.audio.isSpeakingPulse || vm.surroundPercent > 0 || vm.isFeverTime
            HStack(spacing: 2) {
                ForEach(0..<5, id: \.self) { i in
                    let wave = abs(sin(t * (active ? 11.0 : 2.8) + Double(i) * 1.15))
                    let h: CGFloat = active ? CGFloat(4.0 + wave * 9.0) : CGFloat(3.0 + wave * 3.0)
                    Capsule()
                        .fill(active ? NoirTheme.teal : NoirTheme.teal.opacity(0.45))
                        .frame(width: 2.3, height: h)
                }
            }
            .frame(height: 13)
        }
    }

    private func radarTierColor(_ tier: RadarTier) -> Color {
        switch tier {
        case .cold: return NoirTheme.sirenBlue
        case .warm: return NoirTheme.amber
        case .hot: return NoirTheme.crimson
        case .onSpot: return NoirTheme.gold
        }
    }
}
