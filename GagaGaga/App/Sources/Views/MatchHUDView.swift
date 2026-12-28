import SwiftUI
import SpriteKit
import GagaCore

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

            // Floating HUD overlays (keeps center map >90% clear!)
            VStack(spacing: 0) {
                topTickerBar
                    .padding(.horizontal, 12)
                    .padding(.top, 8)

                HStack {
                    Spacer()
                    roadLegendPill
                }
                .padding(.trailing, 14)
                .padding(.top, 5)
                .allowsHitTesting(false)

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
                    rightCommandDock
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 10)
            }
        }
        .animation(.spring(response: 0.28), value: vm.activeCutIn?.id)
        .animation(.easeOut(duration: 0.2), value: vm.nearMissBanner)
        .animation(.easeOut(duration: 0.2), value: vm.surroundPercent > 0)
        .animation(.easeOut(duration: 0.2), value: vm.toastMessage)
    }

    // MARK: - Top Slim LED Situation Bar

    private var topTickerBar: some View {
        HStack(spacing: 9) {
            Button { vm.exitMatchToHome() } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .black))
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

            // Combo Multiplier Badge
            if vm.comboMultiplier > 1.0 {
                NoirStampBadge(text: String(format: "x%.1f", vm.comboMultiplier), color: NoirTheme.gold)
            }

            Divider().frame(height: 14).overlay(NoirTheme.border)

            HStack(spacing: 3) {
                Image(systemName: "sparkles").font(.system(size: 10.5)).foregroundStyle(NoirTheme.gold)
                Text("\(vm.treasuresClaimedCount)/\(vm.treasuresTotalCount)")
                    .font(.system(size: 11.5, weight: .black, design: .monospaced))
                    .foregroundStyle(NoirTheme.paperText)
            }

            Spacer(minLength: 4)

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

            HStack(spacing: 8) {
                Button {
                    withAnimation(.spring(response: 0.28)) { vm.isQExpanded.toggle() }
                } label: {
                    Image("portrait_q")
                        .resizable()
                        .scaledToFill()
                        .frame(width: 38, height: 38)
                        .clipShape(Circle())
                        .overlay(Circle().stroke(NoirTheme.teal, lineWidth: 1.8))
                }

                if vm.isQExpanded {
                    VStack(alignment: .leading, spacing: 2) {
                        HStack(spacing: 6) {
                            Text("Q 무전기")
                                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                                .foregroundStyle(NoirTheme.teal)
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
            .noirCard(border: NoirTheme.teal.opacity(0.5), radius: 12)
        }
    }

    // MARK: - Bottom-Right Dynamic 2-Slot Loadout Command Dock

    private var rightCommandDock: some View {
        HStack(spacing: 8) {
            HStack(spacing: 6) {
                ForEach(vm.unitsSnapshot) { unit in
                    let isSel = unit.id == vm.selectedUnitId
                    Button { vm.selectUnit(unit.id) } label: {
                        ZStack(alignment: .bottomTrailing) {
                            Image(unit.speaker.portraitAssetName)
                                .resizable()
                                .scaledToFill()
                                .frame(width: 40, height: 40)
                                .clipShape(Circle())
                                .overlay(Circle().stroke(isSel ? NoirTheme.sirenBlue : NoirTheme.border, lineWidth: isSel ? 2.5 : 1.2))
                            Text(unit.role == .police ? "\(unit.id + 1)" : "K")
                                .font(.system(size: 9, weight: .black))
                                .foregroundStyle(.white)
                                .frame(width: 16, height: 16)
                                .background(Circle().fill(unit.role == .police ? NoirTheme.policeRoyal : NoirTheme.crimson))
                        }
                    }
                }
            }

            Divider().frame(height: 30).overlay(NoirTheme.border)

            transportTogglePill

            Divider().frame(height: 30).overlay(NoirTheme.border)

            // Dynamic 2-Slot Equipped Deck Buttons
            ForEach(vm.activeLoadout, id: \.self) { kind in
                equipButton(kind, active: (kind == .roadblock && vm.isBlockTargetingMode) || (kind == .waitTaxi && vm.isTaxiBookingMode))
            }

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
                .disabled(!vm.canDisguise)
            }
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .noirCard(radius: 14)
    }

    private var transportTogglePill: some View {
        HStack(spacing: 4) {
            if vm.selectedRole == .police {
                transportChip(mode: .car, icon: "car.fill", label: "순찰차", activeColor: NoirTheme.sirenBlue)
                transportChip(mode: .walk, icon: "figure.walk", label: "도보", activeColor: NoirTheme.teal)
            } else {
                transportChip(mode: .walk, icon: "figure.walk", label: "도보", activeColor: NoirTheme.teal)
                transportChip(mode: .taxi, icon: "car.side.fill", label: "택시 35만", activeColor: NoirTheme.gold)
            }
        }
    }

    private func transportChip(mode: TransportMode, icon: String, label: String, activeColor: Color) -> some View {
        let isActive: Bool = (vm.selectedRole == .police && mode == .car)
            ? (vm.selectedTransport != .walk)
            : (vm.selectedTransport == mode)
        return Button { vm.setSelectedTransport(mode) } label: {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 12, weight: .bold))
                Text(label).font(.system(size: 8.5, weight: .heavy)).lineLimit(1)
            }
            .foregroundStyle(isActive ? NoirTheme.abyss : NoirTheme.paperText)
            .frame(minWidth: 46, minHeight: 42)
            .padding(.horizontal, 4)
            .background(RoundedRectangle(cornerRadius: 9).fill(isActive ? activeColor : NoirTheme.panel.opacity(0.95)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(isActive ? activeColor : NoirTheme.border.opacity(0.55), lineWidth: 1))
        }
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
            .frame(width: 56, height: 42)
            .background(RoundedRectangle(cornerRadius: 9).fill(active ? NoirTheme.amber : NoirTheme.panel.opacity(0.95)))
            .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(active ? NoirTheme.gold : NoirTheme.border.opacity(0.55), lineWidth: 1))
        }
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
