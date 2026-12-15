# 07 — Stage-by-Stage App Store Release Checklist

확정된 4단계 상용화 로드맵(`DEC-005`) 기준 출시 게이트입니다.

---

## Stage 1 — `v1.0` 완전 무료 출시 (Phase 1 목표)

### 코어·AI·데이터 (Codex 검증)
- [x] `BOKKICore` 1983 Classic 100% 규칙 + 5종 티켓 보존법 + SHA-256 시드 커밋
- [x] 대구 100노드·340간선·18시작풀 무결성 린트 통과 (`daegu-v2.json`)
- [x] `swift test` 32/32 통과 (경고 0)
- [ ] Codex 독립 교차 감사로 외부 감사 41건(`ISSUE-001`~`041`) 최종 Close
- [ ] `PT-06`~`PT-09` 난이도/밸런스 튜닝 및 1,440판 Release 회귀 통과

### 앱·UI·그래픽·오디오·기기 (Gemini 구현)
- [ ] `BOKKIApp` iPhone + iPad 네이티브 Xcode 타깃 생성 및 `BOKKIKit` 통합
- [ ] SpriteKit 16-Bit Pixel Noir 대구 타일맵 + 카메라 + 밀집 역 확대 선택기
- [ ] `PT-01`(괴도 K 암행/2X 토글)·`PT-02`(수사대 지하철 `⚠️ S≤1` 경보)·`PT-05`(택시 기본/버스 귀속 배지) UI 반영
- [ ] 60초 인터랙티브 튜토리얼(오프스크립트 안내 포함) 실플레이 통과
- [ ] `BOKKIAudioEngine` 실기기 인터럽트(전화·블루투스) & 2세그먼트 루프 무음 끊김 검증
- [ ] `BOKKIWatch` `WatchConnectivity` 실기기 페어링 및 손목 내림 비밀 마스킹 검증

### 법무·IP·스토어 (공동 검증)
- [x] `Tools/check-ip-compliance.py` 위반 0건 (KO/EN)
- [x] `ATTRIBUTIONS.md` 음원 26개 SHA-256 해시 + 폰트 OFL 라이선스 + GIS 출처 명기
- [ ] `Localizable.xcstrings` KO/EN 누락 0건 및 긴 영문 문자열 잘림 검증
- [ ] Privacy Manifest (`PrivacyInfo.xcprivacy`), App Privacy 항목, App Review Notes 작성
- [ ] TestFlight 내부 QA 3일 이상 무크래시 통과

---

## Stage 2a (`v1.5` 무료+IAP) · Stage 2b (`v1.6` Brain Lab) · Stage 3 (`v2.0` 유료앱 ₩4,400) · Stage 4 (`v3.0` 무료 복귀 + 구독)
- [ ] `BOKKIStore` StoreKit 2 + `AppTransaction` 검증 + 기존 구매자 영구 권리 보호(`ISSUE-007/008/009`)
- [ ] `BOKKIAgentBridge` (Gemini / OpenAI / Claude / Ollama / MCP / 1-Tap Relay)
- [ ] `Server/` (Cloudflare Workers + Durable Objects + APNs + Duplicate Mirror 랭크전)
- [ ] 전국 추가 도시팩 (부산 → 서울 → 광주 → 대전) GIS 파이프라인 및 각 도시 1,000판 밸런스 검증
