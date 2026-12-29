import SwiftUI
import SpriteKit
import GagaCore

/// 30s Truth Reveal Replay with Auto 3-Second Peak Dramatic Highlight + S/A/B/C Rank Stamp + Share Card.
struct TruthReplayView: View {
    @ObservedObject var vm: GameViewModel
    @State private var renderedShareImage: UIImage?
    @State private var showShareSheet = false

    private var summary: ReplaySummary? { vm.lastReplaySummary }

    var body: some View {
        ZStack {
            NoirTheme.abyss.ignoresSafeArea()

            HStack(spacing: 14) {
                VStack(spacing: 8) {
                    ZStack(alignment: .topLeading) {
                        SpriteView(scene: vm.scene)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .strokeBorder(vm.replayShowTruth ? NoirTheme.gold.opacity(0.75) : NoirTheme.sirenBlue.opacity(0.6), lineWidth: 1.5)
                            )

                        HStack(spacing: 6) {
                            NoirStampBadge(
                                text: vm.isAutoHighlighting ? "자동 하이라이트 재생 중" : (vm.replayShowTruth ? "진실 시야 (전체 공개)" : "당시 안개 시야"),
                                color: vm.isAutoHighlighting ? NoirTheme.crimson : (vm.replayShowTruth ? NoirTheme.gold : NoirTheme.sirenBlue)
                            )
                            Button {
                                vm.replayShowTruth.toggle()
                                vm.updateReplayFrame()
                                vm.audio.play(.uiTap)
                            } label: {
                                Text(vm.replayShowTruth ? "안개로 보기" : "진실 보기")
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundStyle(NoirTheme.abyss)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 4)
                                    .background(Capsule().fill(vm.replayShowTruth ? NoirTheme.sirenBlue : NoirTheme.gold))
                            }
                        }
                        .padding(10)
                    }

                    HStack(spacing: 10) {
                        Text("00:00").font(.system(size: 10, weight: .bold, design: .monospaced)).foregroundStyle(NoirTheme.mutedText)
                        Slider(value: $vm.replayCursor, in: 0...Double(max(1, vm.replaySnapshots.count - 1))) { _ in
                            vm.updateReplayFrame()
                        }
                        .tint(NoirTheme.gold)
                        Text(formatTime(summary?.outcome.elapsedSeconds ?? 0))
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(NoirTheme.gold)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .noirCard(radius: 10)
                }
                .frame(maxWidth: .infinity)

                VStack(alignment: .leading, spacing: 10) {
                    if let summary {
                        evidenceReportCard(summary)
                    }

                    Spacer(minLength: 0)

                    HStack(spacing: 8) {
                        if vm.nextChapterInCampaign != nil {
                            Button { vm.startNextChapter() } label: {
                                Label("다음 사건", systemImage: "arrow.right.circle.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.gold, foreground: NoirTheme.abyss))
                        } else {
                            Button {
                                vm.route = .campaign
                                vm.audio.play(.uiTap)
                            } label: {
                                Label("사건 지도로", systemImage: "map.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.gold, foreground: NoirTheme.abyss))
                        }
                    }

                    HStack(spacing: 6) {
                        Button { vm.rematchCurrentChapter() } label: {
                            Label("다시 도전", systemImage: "arrow.clockwise")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 9).fill(NoirTheme.panel))
                                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(NoirTheme.border, lineWidth: 1))
                        }
                        Button { vm.playOppositeRoleRematch() } label: {
                            Label("반대 시점", systemImage: "arrow.left.arrow.right")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(NoirTheme.amber)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 9).fill(NoirTheme.panel))
                                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(NoirTheme.amber.opacity(0.6), lineWidth: 1))
                        }
                        Button {
                            if let summary { renderShareCard(summary) }
                        } label: {
                            Label("카드", systemImage: "camera.fill")
                                .font(.system(size: 11, weight: .black))
                                .foregroundStyle(NoirTheme.teal)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 9).fill(NoirTheme.panel))
                                .overlay(RoundedRectangle(cornerRadius: 9).strokeBorder(NoirTheme.teal.opacity(0.6), lineWidth: 1))
                        }
                    }

                    HStack(spacing: 16) {
                        Button {
                            vm.route = .campaign
                            vm.audio.play(.uiTap)
                        } label: {
                            Text("사건 지도로")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                        Button { vm.exitMatchToHome() } label: {
                            Text("타이틀로 돌아가기")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 2)
                }
                .frame(width: 292)
            }
            .padding(16)
            .sheet(isPresented: $showShareSheet) {
                if let img = renderedShareImage {
                    ZStack {
                        NoirTheme.abyss.ignoresSafeArea()
                        VStack(spacing: 14) {
                            HStack {
                                Text("수사 보고서 카드").font(.system(size: 18, weight: .black)).foregroundStyle(.white)
                                Spacer()
                                Button("닫기") { showShareSheet = false }.font(.system(size: 13, weight: .bold)).foregroundStyle(NoirTheme.mutedText)
                            }
                            Image(uiImage: img).resizable().scaledToFit().clipShape(RoundedRectangle(cornerRadius: 14)).shadow(color: .black.opacity(0.6), radius: 14)
                            ShareLink(item: Image(uiImage: img), preview: SharePreview(summary?.shareHeadline ?? "가가 가가? 수사 보고서", image: Image(uiImage: img))) {
                                Label("이미지 저장 · 공유하기", systemImage: "square.and.arrow.up").frame(maxWidth: 260)
                            }
                            .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.gold, foreground: NoirTheme.abyss))
                        }
                        .padding(20)
                    }
                }
            }
        }
    }

    private func evidenceReportCard(_ summary: ReplaySummary) -> some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                NoirStampBadge(text: summary.outcome.won ? "사건 해결 · WIN" : "사건 미제 · LOSS", color: summary.outcome.won ? NoirTheme.teal : NoirTheme.crimson)
                Spacer()
                // S/A/B/C Rank Stamp!
                Text(summary.rank.shortLabel)
                    .font(.system(size: 18, weight: .black, design: .rounded))
                    .foregroundStyle(NoirTheme.color(hex: summary.rank.colorHex))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 2)
                    .background(RoundedRectangle(cornerRadius: 6).fill(NoirTheme.color(hex: summary.rank.colorHex).opacity(0.16)))
                    .overlay(RoundedRectangle(cornerRadius: 6).strokeBorder(NoirTheme.color(hex: summary.rank.colorHex), lineWidth: 1.8))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("\(summary.districtName) · \(summary.chapterTitle)").font(.system(size: 14.5, weight: .black)).foregroundStyle(.white)
                Text(summary.outcome.reason).font(.system(size: 11, weight: .semibold)).foregroundStyle(NoirTheme.amber)
                HStack(spacing: 6) {
                    NoirStampBadge(
                        text: vm.selectedRole == .police
                            ? "계급 · \(vm.progressSnapshot.policeCareerRank.koreanLabel)"
                            : "수배 · \(vm.progressSnapshot.thiefBountyTier.bountyText)",
                        color: vm.selectedRole == .police ? NoirTheme.sirenBlue : NoirTheme.gold
                    )
                }
                .padding(.top, 2)
            }

            HStack(spacing: 6) {
                statBox(label: "시간", value: formatTime(summary.outcome.elapsedSeconds), color: NoirTheme.sirenBlue)
                statBox(label: "콤보", value: String(format: "x%.1f", summary.comboPeak), color: NoirTheme.gold)
                statBox(label: "보물", value: "\(summary.totalTreasuresFound)", color: NoirTheme.teal)
                statBox(label: "니어미스", value: "\(summary.nearMissCount)", color: NoirTheme.crimson)
            }

            // 3-Star Tactical Missions Summary
            HStack(spacing: 6) {
                ForEach(0..<3, id: \.self) { idx in
                    let lit = idx < summary.earnedStars
                    Image(systemName: lit ? "star.fill" : "star")
                        .font(.system(size: 13, weight: .black))
                        .foregroundStyle(lit ? NoirTheme.gold : NoirTheme.mutedText.opacity(0.45))
                        .shadow(color: lit ? NoirTheme.gold.opacity(0.6) : .clear, radius: 5)
                }
                Text("미션 \(summary.earnedStars)/3 달성")
                    .font(.system(size: 10.5, weight: .black))
                    .foregroundStyle(summary.earnedStars == 3 ? NoirTheme.gold : NoirTheme.paperText)
                Spacer()
            }
            if !summary.missions.isEmpty {
                VStack(alignment: .leading, spacing: 3) {
                    ForEach(summary.missions) { m in
                        HStack(spacing: 6) {
                            Image(systemName: m.completed ? "checkmark.circle.fill" : "circle")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(m.completed ? NoirTheme.teal : NoirTheme.mutedText.opacity(0.6))
                            Text(m.title)
                                .font(.system(size: 10, weight: m.completed ? .bold : .medium))
                                .foregroundStyle(m.completed ? .white : NoirTheme.mutedText)
                        }
                    }
                }
                .padding(7)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 8).fill(NoirTheme.panel.opacity(0.8)))
            }

            if let stampId = summary.earnedStampId, let stamp = NationalScenarios.allStamps.first(where: { $0.id == stampId }) {
                HStack(spacing: 6) {
                    Image(systemName: stamp.iconSymbol).foregroundStyle(NoirTheme.gold)
                    Text("명물 도장 획득: \(stamp.title)")
                        .font(.system(size: 10.5, weight: .black))
                        .foregroundStyle(NoirTheme.gold)
                }
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(RoundedRectangle(cornerRadius: 7).fill(NoirTheme.gold.opacity(0.14)))
            }

            Divider().overlay(NoirTheme.border)

            Text("결정적 진실 순간 TOP 3")
                .font(.system(size: 10, weight: .heavy, design: .monospaced))
                .foregroundStyle(NoirTheme.mutedText)

            if summary.topHighlights.isEmpty {
                Text(summary.peakDramaticCaption).font(.system(size: 11)).foregroundStyle(NoirTheme.paperText)
            } else {
                ForEach(summary.topHighlights) { hl in
                    HStack(alignment: .top, spacing: 8) {
                        Text(formatTime(hl.timestamp)).font(.system(size: 10, weight: .black, design: .monospaced)).foregroundStyle(NoirTheme.gold)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(hl.title).font(.system(size: 11, weight: .bold)).foregroundStyle(.white)
                            Text(hl.detail).font(.system(size: 9.8)).foregroundStyle(NoirTheme.mutedText).lineLimit(2)
                        }
                    }
                }
            }
        }
        .padding(13)
        .noirCard(border: NoirTheme.amber.opacity(0.45), fill: NoirTheme.slate, radius: 14)
    }

    private func statBox(label: String, value: String, color: Color) -> some View {
        VStack(spacing: 1) {
            Text(value).font(.system(size: 12.5, weight: .black, design: .monospaced)).foregroundStyle(color)
            Text(label).font(.system(size: 9, weight: .bold)).foregroundStyle(NoirTheme.mutedText)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 5)
        .background(RoundedRectangle(cornerRadius: 7).fill(NoirTheme.panel))
    }

    private func renderShareCard(_ summary: ReplaySummary) {
        let renderer = ImageRenderer(content: evidenceReportCard(summary).frame(width: 340).padding(16).background(NoirTheme.abyss))
        renderer.scale = 2.0
        renderedShareImage = renderer.uiImage
        vm.audio.play(.cameraShutter, haptic: .medium)
        showShareSheet = renderedShareImage != nil
    }

    private func formatTime(_ secs: Double) -> String {
        let s = max(0, Int(secs))
        return String(format: "%02d:%02d", s / 60, s % 60)
    }
}
