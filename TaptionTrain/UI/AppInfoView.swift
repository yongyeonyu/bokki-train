import SwiftUI

struct AppInfoView: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var adMob: AdMobService
    @State private var privacyError: String?

    var body: some View {
        NavigationStack {
            List {
                Section("지도 데이터") {
                    Text("전국 시·도·시군구 경계: 통계청(KOSTAT) 2013, southkorea/southkorea-maps")
                    Text("서울 동 경계: 서울시/JUSO 2015, southkorea/seoul-maps (Apache-2.0)")
                    Text("현재 경계는 초기 지도 검증용이며 출시 전 최신 공식 자료로 교체할 예정입니다.")
                        .foregroundStyle(.secondary)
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
