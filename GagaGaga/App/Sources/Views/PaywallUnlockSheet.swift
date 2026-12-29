import SwiftUI
import GagaCore

/// Respectful Try-Before-You-Buy One-Time Full Game Unlock modal (Zero Ads, Zero P2W).
struct PaywallUnlockSheet: View {
    @ObservedObject var vm: GameViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            NoirTheme.abyss.ignoresSafeArea()

            HStack(spacing: 20) {
                // LEFT — Key Visual & Brand Promise
                VStack(alignment: .leading, spacing: 12) {
                    Image("cutscene_treasure_found")
                        .resizable()
                        .scaledToFill()
                        .frame(height: 150)
                        .clipped()
                        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(NoirTheme.gold.opacity(0.5), lineWidth: 1.2))

                    HStack(spacing: 8) {
                        NoirStampBadge(text: "ZERO ADS", color: NoirTheme.teal)
                        NoirStampBadge(text: "0% P2W", color: NoirTheme.sirenBlue)
                        NoirStampBadge(text: "일시불 영구 소유", color: NoirTheme.gold)
                    }

                    Text("광고도, 소모성 결제도 없습니다.\n한 번의 구매로 전국 4막 75챕터의 진실을 끝까지.")
                        .font(.system(size: 13.5, weight: .bold))
                        .foregroundStyle(NoirTheme.paperText)
                        .lineSpacing(3)
                }
                .frame(maxWidth: .infinity)

                // RIGHT — Entitlements & Purchase CTA
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        HStack {
                            Text("본편 해금")
                                .font(.system(size: 22, weight: .black))
                                .foregroundStyle(.white)
                            Spacer()
                            Button {
                                dismiss()
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 22))
                                    .foregroundStyle(NoirTheme.mutedText)
                            }
                        }

                        featureRow("전국 4막 · 18개 권역 · 75개 챕터 풀 캠페인", icon: "map.fill", color: NoirTheme.sirenBlue)
                        featureRow("경찰(한태수) · 도둑(백동구) 양면 시점 & 19인 캐스트", icon: "theatermasks.fill", color: NoirTheme.amber)
                        featureRow("전국 유물 23종 · 훈장 27종 · 명물 도장 75종 & 서울 트루 엔딩", icon: "sparkles", color: NoirTheme.teal)
                        featureRow("3분 보물 습격전(레이드) & 금/은/동 메달", icon: "timer", color: NoirTheme.gold)
                        featureRow("30초 진실 복기 리플레이 & 사건 보고서 공유 카드", icon: "camera.fill", color: NoirTheme.magentaClue)

                        if !vm.store.statusMessage.isEmpty {
                            Text(vm.store.statusMessage)
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(NoirTheme.amber)
                        }

                        Button {
                            Task {
                                let ok = await vm.store.purchaseFullGame()
                                if ok { dismiss() }
                            }
                        } label: {
                            HStack {
                                if vm.store.isLoading {
                                    ProgressView().tint(NoirTheme.abyss)
                                }
                                Text("영구 해금하기 · \(vm.store.displayPriceText)")
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.gold, foreground: NoirTheme.abyss))
                        .disabled(vm.store.isLoading)
                        .padding(.top, 4)

                        Button {
                            Task { await vm.store.restorePurchases() }
                        } label: {
                            Text("이전 구매 내역 복원")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundStyle(NoirTheme.mutedText)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 4)
                        }

                        #if DEBUG
                        Button {
                            vm.store.debugForceUnlock(true)
                            dismiss()
                        } label: {
                            Text("개발 테스트용 본편 해금 (DEBUG)")
                                .font(.system(size: 11, weight: .heavy))
                                .foregroundStyle(NoirTheme.teal)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                                .background(RoundedRectangle(cornerRadius: 8).fill(NoirTheme.teal.opacity(0.14)))
                                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(NoirTheme.teal.opacity(0.45), lineWidth: 1))
                        }
                        #endif
                    }
                }
                .frame(width: 280)
            }
            .padding(22)
        }
        .task {
            await vm.store.loadProducts()
        }
    }

    private func featureRow(_ text: String, icon: String, color: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 24, height: 24)
                .background(RoundedRectangle(cornerRadius: 6).fill(color.opacity(0.16)))
            Text(text)
                .font(.system(size: 12.5, weight: .semibold))
                .foregroundStyle(NoirTheme.paperText)
        }
    }
}

struct SettingsModalView: View {
    @ObservedObject var vm: GameViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var musicVol: Double = 0.65
    @State private var sfxVol: Double = 0.85
    @State private var pauseOnCmd: Bool = false
    @State private var debugFullUnlock: Bool = false

    var body: some View {
        ZStack {
            NoirTheme.abyss.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("게임 설정")
                        .font(.system(size: 20, weight: .black))
                        .foregroundStyle(.white)
                    Spacer()
                    Button("완료") {
                        vm.updateSettings(music: musicVol, sfx: sfxVol, pauseOnCommand: pauseOnCmd)
                        dismiss()
                    }
                    .buttonStyle(NoirPrimaryButtonStyle(tint: NoirTheme.amber, foreground: NoirTheme.abyss))
                }

                VStack(alignment: .leading, spacing: 10) {
                    Text("배경음 음량 \(Int(musicVol * 100))%")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(NoirTheme.paperText)
                    Slider(value: $musicVol, in: 0...1).tint(NoirTheme.sirenBlue)

                    Text("효과음 음량 \(Int(sfxVol * 100))%")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundStyle(NoirTheme.paperText)
                    Slider(value: $sfxVol, in: 0...1).tint(NoirTheme.amber)

                    Toggle(isOn: $pauseOnCmd) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("드래그 명령 중 완전 정지")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.white)
                            Text("꺼져 있으면 긴장감 있는 0.15x 전술 슬로우모션 적용")
                                .font(.system(size: 10.5))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                    }
                    .tint(NoirTheme.teal)

                    #if DEBUG
                    Divider().overlay(NoirTheme.border)
                    Toggle(isOn: $debugFullUnlock) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("본편 전체 해금 (개발용)")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(NoirTheme.gold)
                            Text("부산 영도 · 경주 황리단길 · 보물 레이드 즉시 테스트")
                                .font(.system(size: 10.5))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                    }
                    .tint(NoirTheme.gold)
                    .onChange(of: debugFullUnlock) { _, newValue in
                        vm.store.debugForceUnlock(newValue)
                    }
                    #endif
                }
                .padding(14)
                .noirCard(fill: NoirTheme.slate, radius: 14)

                if !vm.progressSnapshot.isFullGameUnlocked {
                    Button {
                        dismiss()
                        vm.showPaywall = true
                        vm.audio.play(.uiTap)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "crown.fill")
                                .foregroundStyle(NoirTheme.gold)
                            Text("본편 일시불 해금 · \(vm.store.displayPriceText)")
                                .font(.system(size: 13.5, weight: .black))
                                .foregroundStyle(NoirTheme.gold)
                            Spacer()
                            Text("광고 없음")
                                .font(.system(size: 10.5, weight: .bold))
                                .foregroundStyle(NoirTheme.mutedText)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .noirCard(border: NoirTheme.gold.opacity(0.65), fill: NoirTheme.panel, radius: 12)
                    }
                }

                Text("지도 출처: © OpenStreetMap contributors · ODbL 1.0  |  배경음: Kevin MacLeod (CC-BY 4.0)")
                    .font(.system(size: 10))
                    .foregroundStyle(NoirTheme.mutedText)

                Spacer()
            }
            .padding(22)
        }
        .onAppear {
            musicVol = vm.progressSnapshot.musicVolume
            sfxVol = vm.progressSnapshot.sfxVolume
            pauseOnCmd = vm.progressSnapshot.pauseOnCommand
            debugFullUnlock = vm.progressSnapshot.isFullGameUnlocked
        }
    }
}
