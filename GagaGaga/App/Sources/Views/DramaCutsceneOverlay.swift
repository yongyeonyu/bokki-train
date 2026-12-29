import SwiftUI
import GagaCore

/// K-Noir Graphic Novel dialogue & signature "Freeze → Monochrome + Crimson Slash" reveal overlay.
/// Upgraded with large expressive character busts, speaker rim glow, halftone vignette, and voice-synced typewriter reveal.
struct DramaCutsceneOverlay: View {
    @ObservedObject var vm: GameViewModel

    @State private var revealedCount: Int = 0
    @State private var typingTask: Task<Void, Never>?

    private var currentBeat: CutsceneBeat? {
        guard vm.cutsceneIndex < vm.cutsceneQueue.count else { return nil }
        return vm.cutsceneQueue[vm.cutsceneIndex]
    }

    private var isLineComplete: Bool {
        guard let beat = currentBeat else { return true }
        return revealedCount >= beat.text.count
    }

    var body: some View {
        if let beat = currentBeat {
            let isTwist = beat.triggerBlackAndWhiteSlash || beat.mood == .twist
            let speakerColor = NoirTheme.color(hex: beat.speaker.badgeColorHex)
            let bustAsset = beat.portraitOverride ?? beat.speaker.portraitAssetName(for: beat.mood)
            let visibleText = String(beat.text.prefix(max(0, revealedCount)))

            GeometryReader { geo in
                let isCompact = geo.size.height < 520
                let bustSize: CGFloat = isCompact ? 168 : min(228, geo.size.height * 0.34)

                ZStack {
                    // Full-bleed atmospheric backdrop
                    if let artName = beat.cutsceneImageName {
                        Image(artName)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .saturation(isTwist ? 0.16 : 0.90)
                            .contrast(isTwist ? 1.12 : 1.02)
                            .overlay(
                                LinearGradient(
                                    colors: [.black.opacity(isTwist ? 0.22 : 0.28), .black.opacity(0.74)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                    } else if isTwist {
                        Image("cutscene_ch1_reveal")
                            .resizable()
                            .scaledToFill()
                            .frame(width: geo.size.width, height: geo.size.height)
                            .clipped()
                            .saturation(0.14)
                            .contrast(1.18)
                            .overlay(Color.black.opacity(0.34))
                    } else {
                        NoirTheme.abyss.opacity(0.92)
                            .frame(width: geo.size.width, height: geo.size.height)
                    }

                    // Subtle comic halftone & noir vignette framing
                    RadialGradient(
                        colors: [.clear, Color.black.opacity(0.55)],
                        center: .center,
                        startRadius: geo.size.width * 0.28,
                        endRadius: geo.size.width * 0.72
                    )
                    .allowsHitTesting(false)

                    // Signature Crimson Diagonal Slash on Reveal Beats
                    if isTwist {
                        Rectangle()
                            .fill(NoirTheme.crimson.opacity(0.88))
                            .frame(width: geo.size.width * 1.4, height: 11)
                            .rotationEffect(.degrees(-7))
                            .position(x: geo.size.width * 0.5, y: geo.size.height * 0.39)
                            .shadow(color: NoirTheme.crimson, radius: 18)
                            .allowsHitTesting(false)
                    }

                    // Expressive Large Character Bust anchored above the dialogue bar
                    if beat.speaker != .narrator {
                        HStack {
                            Image(bustAsset)
                                .resizable()
                                .scaledToFill()
                                .frame(width: bustSize, height: bustSize)
                                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                                        .strokeBorder(
                                            LinearGradient(
                                                colors: [speakerColor.opacity(0.95), isTwist ? NoirTheme.crimson : speakerColor.opacity(0.35)],
                                                startPoint: .topLeading,
                                                endPoint: .bottomTrailing
                                            ),
                                            lineWidth: 3.0
                                        )
                                )
                                .shadow(color: (isTwist ? NoirTheme.crimson : speakerColor).opacity(0.65), radius: 22, x: 0, y: 6)
                                .shadow(color: .black.opacity(0.85), radius: 14, y: 8)
                                .padding(.leading, 30)
                                .padding(.bottom, isCompact ? 112 : 128)
                                .transition(.move(edge: .leading).combined(with: .opacity))
                            Spacer()
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .allowsHitTesting(false)
                    }

                    VStack {
                        HStack {
                            if isTwist {
                                NoirStampBadge(text: "반전 · REVEAL", color: NoirTheme.crimson)
                            } else {
                                NoirStampBadge(text: "\(vm.cutsceneIndex + 1) / \(vm.cutsceneQueue.count)", color: NoirTheme.amber)
                            }
                            Spacer()
                            Button {
                                typingTask?.cancel()
                                vm.skipCutscene()
                            } label: {
                                Text("건너뛰기")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundStyle(NoirTheme.paperText)
                                    .padding(.horizontal, 14)
                                    .padding(.vertical, 7)
                                    .background(Capsule().fill(.black.opacity(0.76)))
                                    .overlay(Capsule().strokeBorder(NoirTheme.border.opacity(0.6), lineWidth: 1))
                            }
                        }
                        .padding(.horizontal, 26)
                        .padding(.top, 18)

                        Spacer()

                        // Graphic Novel Dialogue Bar
                        Button {
                            handleTap(beat: beat)
                        } label: {
                            HStack(spacing: 16) {
                                // Compact badge thumb on narrator or small reinforcement indicator
                                if beat.speaker == .narrator {
                                    Image("portrait_q")
                                        .resizable()
                                        .scaledToFill()
                                        .frame(width: 58, height: 58)
                                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                                .strokeBorder(speakerColor, lineWidth: 2)
                                        )
                                }

                                VStack(alignment: .leading, spacing: 6) {
                                    HStack(spacing: 8) {
                                        Text(beat.speaker.displayName)
                                            .font(.system(size: 15, weight: .black))
                                            .foregroundStyle(isTwist ? NoirTheme.crimson : speakerColor)
                                            .padding(.horizontal, 8)
                                            .padding(.vertical, 2)
                                            .background(Capsule().fill((isTwist ? NoirTheme.crimson : speakerColor).opacity(0.18)))

                                        if beat.mood == .warm {
                                            NoirStampBadge(text: "기억", color: NoirTheme.amber)
                                        } else if beat.mood == .tense {
                                            NoirStampBadge(text: "긴장", color: NoirTheme.sirenBlue)
                                        }

                                        if vm.audio.isSpeakingPulse && !isLineComplete {
                                            HStack(spacing: 2) {
                                                ForEach(0..<3, id: \.self) { i in
                                                    Capsule()
                                                        .fill(speakerColor)
                                                        .frame(width: 2.5, height: CGFloat(6 + (i == 1 ? 6 : 2)))
                                                }
                                            }
                                            .transition(.opacity)
                                        }
                                    }

                                    Text(visibleText.isEmpty ? " " : visibleText)
                                        .font(.system(size: isCompact ? 15.5 : 17.5, weight: .semibold))
                                        .foregroundStyle(.white)
                                        .multilineTextAlignment(.leading)
                                        .lineSpacing(4)
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                }

                                Image(systemName: isLineComplete ? "arrow.right.circle.fill" : "text.cursor")
                                    .font(.system(size: isLineComplete ? 26 : 18))
                                    .foregroundStyle(isTwist ? NoirTheme.crimson : NoirTheme.amber)
                            }
                            .padding(.horizontal, 20)
                            .padding(.vertical, 16)
                            .frame(maxWidth: min(geo.size.width - 52, 940))
                            .fixedSize(horizontal: false, vertical: true)
                            .background(
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(NoirTheme.abyss.opacity(0.95))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .strokeBorder(isTwist ? NoirTheme.crimson : speakerColor.opacity(0.85), lineWidth: 2.2)
                                    )
                                    .shadow(color: .black.opacity(0.7), radius: 16, y: 6)
                            )
                        }
                        .buttonStyle(.plain)
                        .padding(.horizontal, 26)
                        .padding(.bottom, 20)
                    }
                    .frame(width: geo.size.width, height: geo.size.height)
                }
                .frame(width: geo.size.width, height: geo.size.height)
                .clipped()
            }
            .ignoresSafeArea()
            .contentShape(Rectangle())
            .onTapGesture { handleTap(beat: beat) }
            .onAppear { startTyping(beat: beat) }
            .onChange(of: beat.id) { _ in startTyping(beat: beat) }
            .onDisappear { typingTask?.cancel() }
            .animation(.spring(response: 0.28, dampingFraction: 0.85), value: beat.id)
        }
    }

    private func handleTap(beat: CutsceneBeat) {
        if !isLineComplete {
            typingTask?.cancel()
            revealedCount = beat.text.count
            vm.audio.playUITap(volumeScale: 0.45)
        } else {
            typingTask?.cancel()
            vm.advanceCutscene()
        }
    }

    private func startTyping(beat: CutsceneBeat) {
        typingTask?.cancel()
        revealedCount = 0
        let total = beat.text.count
        guard total > 0 else { return }

        // In automated QA screenshots where static frames capture right away, still animate fast & crisp (22ms/char ≈ 0.8s max)
        let perCharNs: UInt64 = 24_000_000
        typingTask = Task { @MainActor in
            for idx in 1...total {
                if Task.isCancelled { return }
                revealedCount = idx
                let charIndex = beat.text.index(beat.text.startIndex, offsetBy: idx - 1)
                let ch = beat.text[charIndex]
                if !ch.isWhitespace && !ch.isPunctuation {
                    vm.audio.playVoiceBlip(for: beat.speaker, volumeScale: 0.52)
                }
                try? await Task.sleep(nanoseconds: perCharNs)
            }
        }
    }
}
