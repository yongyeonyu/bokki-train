import SwiftUI
import BOKKIAudio
import BOKKIPixelRenderer

public struct AudioSettingsSheet: View {
    @Bindable public var vm: GameSessionViewModel
    @Environment(\.dismiss) private var dismiss

    public var body: some View {
        let pal = vm.resolvedPalette
        NavigationStack {
            Form {
                Section(L10n.text("소리와 진동 (SOUND & HAPTICS)", "Sound & Haptics", in: vm.language)) {
                    sliderRow(title: L10n.text("배경 음악 (BGM)", "Music (BGM)", in: vm.language), value: $vm.audioSettings.bgmVolume, accent: Color(hex: pal.taxiHex))
                    sliderRow(title: L10n.text("대구 밤비 소리", "Midnight Rain", in: vm.language), value: $vm.audioSettings.rainVolume, accent: Color(hex: pal.corridorHex))
                    sliderRow(title: L10n.text("효과음 (SFX)", "Sound Effects", in: vm.language), value: $vm.audioSettings.sfxVolume, accent: Color(hex: pal.taxiHex))
                    Toggle(L10n.text("햅틱 피드백", "Haptic Feedback", in: vm.language), isOn: $vm.audioSettings.hapticsEnabled)
                        .tint(Color(hex: pal.taxiHex))
                }

                // U8: 4-Mode LUT Theme & Colorblind-Safe Priority Lock!
                Section(L10n.text("화면 색상 테마 & 색각 접근성 (LUT)", "Visual Palette & Colorblind LUT", in: vm.language)) {
                    Toggle(L10n.text("색각 안전 고대비 고정 (Okabe-Ito)", "Lock Colorblind-Safe Palette", in: vm.language), isOn: $vm.colorblindSafeLocked)
                        .tint(Color(hex: pal.corridorHex))

                    ForEach(PixelNoirPalette.LUTMode.allCases, id: \.rawValue) { mode in
                        let modePal = NoirResolvedPalette.palette(for: mode)
                        let isSelected = (vm.colorblindSafeLocked ? mode == .colorblindSafe : vm.selectedLUT == mode)
                        Button {
                            vm.selectedLUT = mode
                            if mode == .colorblindSafe {
                                vm.colorblindSafeLocked = true
                            } else {
                                vm.colorblindSafeLocked = false
                            }
                            BOKKIAudioEngine.shared.playSFX(.uiClick)
                        } label: {
                            HStack(spacing: 10) {
                                HStack(spacing: 3) {
                                    Circle().fill(Color(hex: modePal.taxiHex)).frame(width: 10, height: 10)
                                    Circle().fill(Color(hex: modePal.busHex)).frame(width: 10, height: 10)
                                    Circle().fill(Color(hex: modePal.subwayHex)).frame(width: 10, height: 10)
                                    Circle().fill(Color(hex: modePal.shadowHex)).frame(width: 10, height: 10)
                                }
                                Text(L10n.lutTitle(mode, in: vm.language))
                                    .font(.system(size: 13, weight: isSelected ? .bold : .regular))
                                    .foregroundStyle(NoirColor.inkPrimary)
                                Spacer()
                                if isSelected {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color(hex: pal.legalHex))
                                }
                            }
                        }
                    }
                }

                Section(L10n.text("언어 (한국어 · English)", "Language (Korean · English)", in: vm.language)) {
                    Button {
                        vm.toggleLanguage()
                    } label: {
                        HStack {
                            Text(L10n.text("현재 언어", "Current Language", in: vm.language))
                                .foregroundStyle(NoirColor.inkPrimary)
                            Spacer()
                            Text(vm.language.displayBadge)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(Color(hex: pal.taxiHex))
                        }
                    }
                }

                Section(L10n.text("오픈 데이터 & 음원 크레딧 (ATTRIBUTIONS)", "Data & Audio Credits (ATTRIBUTIONS)", in: vm.language)) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("• Map & Rail: OpenStreetMap (© OpenStreetMap contributors, ODbL 1.0), KRIC & Public Data Portal (KOGL Type 1), Copernicus DEM GLO-30.")
                        Text("• BGM: Kevin MacLeod (incompetech.com, CC BY 4.0) — Covert Affair, Night on the Docks - Sax, Spy Glass, Cool Vibes; Juhani Junkala (CC0 1.0).")
                        Text("• Ambience & SFX: Kresiek Rain Loop (CC0 1.0), Kenney & Freesound CC0 Pack.")
                    }
                    .font(.system(size: 11))
                    .foregroundStyle(NoirColor.inkSecondary)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(hex: pal.bgTintHex))
            .navigationTitle(L10n.text("사운드 & 설정", "Audio & Settings", in: vm.language))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(L10n.text("완료", "Done", in: vm.language)) {
                        dismiss()
                    }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func sliderRow(title: String, value: Binding<Float>, accent: Color) -> some View {
        let pct = Int((value.wrappedValue * 100).rounded())
        return VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title).font(.system(size: 13, weight: .semibold))
                Spacer()
                Text("\(pct)%")
                    .font(.system(size: 12, weight: .bold, design: .monospaced))
                    .foregroundStyle(accent)
            }
            Slider(
                value: Binding(
                    get: { Double(value.wrappedValue) },
                    set: { value.wrappedValue = Float($0) }
                ),
                in: 0...1
            )
            .tint(accent)
            .accessibilityLabel(title)
            .accessibilityValue("\(pct)%")
        }
    }
}
