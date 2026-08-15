import SwiftUI

struct AppInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var adMob: AdMobService
    @State private var realtimeKey = ""
    @State private var hasRealtimeKey = false
    @State private var realtimeKeyMessage: String?
    @State private var privacyError: String?

    var body: some View {
        NavigationStack {
            List {
                Section("지도 데이터") {
                    Text("전국 시·도·시군구 경계: 통계청(KOSTAT) 2013, southkorea/southkorea-maps")
                    Text("서울 동 경계: 서울시/JUSO 2015, southkorea/seoul-maps (Apache-2.0)")
                    Text("지도 맥락(도로·하천·수면·공원): © OpenStreetMap contributors, ODbL (2026-08-15~16 수집)")
                    Text("현재 경계는 초기 지도 검증용이며 출시 전 최신 공식 자료로 교체할 예정입니다.")
                        .foregroundStyle(.secondary)
                }

                Section("서울시 실시간 지하철") {
                    SecureField("승인키 입력", text: $realtimeKey)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .accessibilityIdentifier("settings.realtimeKey")

                    Button("기기에 안전하게 저장") {
                        do {
                            try RailRealtimeKeyStore.shared.save(realtimeKey)
                            realtimeKey = ""
                            hasRealtimeKey = true
                            realtimeKeyMessage = "승인키를 기기 키체인에 저장했습니다. 실시간 확인을 시작합니다."
                        } catch {
                            realtimeKeyMessage = "승인키를 저장하지 못했습니다. 형식과 권한을 확인해 주세요."
                        }
                    }
                    .disabled(realtimeKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                    if hasRealtimeKey {
                        Button("저장된 승인키 삭제", role: .destructive) {
                            do {
                                try RailRealtimeKeyStore.shared.delete()
                                hasRealtimeKey = false
                                realtimeKeyMessage = "저장된 승인키를 삭제했습니다."
                            } catch {
                                realtimeKeyMessage = "승인키를 삭제하지 못했습니다."
                            }
                        }
                    }

                    Text("승인키는 앱 로그·설정에 표시하지 않고 이 기기의 키체인에 저장하며 API 요청에만 사용합니다. 일반 키는 서울시 정책상 하루 1,000회 제한이 있어 전체 노선은 30분 간격으로 확인합니다.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    if let realtimeKeyMessage {
                        Text(realtimeKeyMessage)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                }

                if adMob.isPrivacyOptionsRequired {
                    Section("광고 개인정보") {
                        Button("개인정보 선택 변경") {
                            Task {
                                do {
                                    try await adMob.presentPrivacyOptions()
                                } catch {
                                    privacyError = "개인정보 선택 화면을 열지 못했습니다."
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("앱 정보")
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("완료") { dismiss() }
                }
            }
            .onAppear {
                hasRealtimeKey = RailRealtimeKeyStore.shared.read() != nil
            }
            .alert(
                "확인해 주세요",
                isPresented: Binding(
                    get: { privacyError != nil },
                    set: { if !$0 { privacyError = nil } }
                )
            ) {
                Button("확인", role: .cancel) {}
            } message: {
                Text(privacyError ?? "")
            }
        }
    }
}
