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
                        // Floating K-Noir city bokeh embers (gold & cyan)
                        for j in 0..<18 {
                            let phase = Double(j) * 2.13
                            let bx = ((Double(j) * 89.0 + sin(t * 0.35 + phase) * 26.0)).truncatingRemainder(dividingBy: max(1, Double(size.width)))
                            let by = ((Double(j) * 61.0 - t * (10.0 + Double(j % 3) * 4.0) + Double(size.height) * 10)).truncatingRemainder(dividingBy: max(1, Double(size.height)))
                            let rad = 3.0 + Double(j % 4) * 2.8
                            let color = (j % 2 == 0) ? NoirTheme.gold : NoirTheme.sirenBlue
                            let rect = CGRect(x: bx - rad, y: by - rad, width: rad * 2, height: rad * 2)
                            ctx.fill(Path(ellipseIn: rect), with: .color(color.opacity(0.08 + 0.06 * abs(sin(t * 1.4 + phase)))))
                        }
                    }
                }
                .allowsHitTesting(false)

                HStack(spacing: 24) {
                    // LEFT COLUMN — Minimalist K-Noir Title
                    VStack(alignment: .leading, spacing: 10) {
                        Text("가가 가가?")
                            .font(.system(size: min(68, geo.size.height * 0.17), weight: .black, design: .rounded))
                            .foregroundStyle(
                                LinearGradient(
                                    colors: [.white, NoirTheme.inkPaper],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .shadow(color: NoirTheme.crimson.opacity(0.55), radius: 18, x: 0, y: 6)

                        Text("실시간 추격 · 택시 블러핑 · 보물찾기")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(NoirTheme.amber.opacity(0.92))
                            .tracking(0.6)

                        // Sleek Studio Career Ribbon (minimal, read-only progression glance)
                        HStack(spacing: 10) {
                            careerPill(icon: "shield.fill", text: vm.progressSnapshot.policeCareerRank.koreanLabel, color: NoirTheme.sirenBlue)
                            careerPill(icon: "map.fill", text: "전국 \(vm.progressSnapshot.clearedPoliceChapterIds.union(vm.progressSnapshot.clearedThiefChapterIds).count)/\(NationalScenarios.allChapters.count)", color: NoirTheme.teal)
                            careerPill(icon: "sparkles", text: "유물 \(vm.progressSnapshot.collectedRelicIds.count)/\(NationalScenarios.allRelics.count)", color: NoirTheme.gold)
                            careerPill(icon: "star.fill", text: "★ \(vm.progressSnapshot.bestStarsByChapter.values.reduce(0, +))", color: NoirTheme.amber)
                        }
                        .padding(.top, 8)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    // RIGHT COLUMN — Ultra-Simple 4-Button Menu
                    VStack(spacing: 12) {
                        Button {
                            vm.audio.play(.uiConfirm)
                            vm.route = .campaign
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "play.fill")
                                    .font(.system(size: 18, weight: .black))
                                    .frame(width: 26)
                                Text("게임 시작")
                                    .font(.system(size: 18, weight: .black))
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 14, weight: .bold))
                            }
                            .foregroundStyle(NoirTheme.abyss)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 15)
                            .background(
                                RoundedRectangle(cornerRadius: 15, style: .continuous)
                                    .fill(LinearGradient(
                                        colors: [Color(red: 0.44, green: 0.84, blue: 1.0), NoirTheme.sirenBlue],
                                        startPoint: .topLeading,
                                        endPoint: .bottomTrailing
                                    ))
                                    .shadow(color: NoirTheme.sirenBlue.opacity(0.45), radius: 14, y: 5)
                            )
                        }

                        menuTile(
                            title: "보물 레이드",
                            icon: "sparkles.rectangle.stack.fill",
                            accent: NoirTheme.gold
                        ) {
                            vm.startTreasureRaid(DaeguScenarios.ch03Suseong)
                        }

                        menuTile(
                            title: "유물 보관함",
                            icon: "archivebox.fill",
                            accent: NoirTheme.teal
                        ) {
                            vm.route = .vault
                            vm.audio.play(.uiTap)
                        }

                        menuTile(
                            title: "설정",
                            icon: "slider.horizontal.3",
                            accent: NoirTheme.paperText
                        ) {
                            vm.showSettingsSheet = true
                            vm.audio.play(.uiTap)
                        }
                    }
                    .frame(width: min(290, geo.size.width * 0.34))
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

    private func careerPill(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: 5) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .black))
                .foregroundStyle(color)
            Text(text)
                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                .foregroundStyle(NoirTheme.paperText)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 5)
        .background(Capsule().fill(NoirTheme.abyss.opacity(0.76)))
        .overlay(Capsule().strokeBorder(color.opacity(0.50), lineWidth: 1.0))
    }

    private func menuTile(title: String, icon: String, accent: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(systemName: icon)
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 30, height: 30)
                    .background(RoundedRectangle(cornerRadius: 8).fill(accent.opacity(0.16)))
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(NoirTheme.paperText)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(NoirTheme.mutedText)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 13)
            .noirCard(border: accent.opacity(0.35), radius: 13)
        }
    }
}
