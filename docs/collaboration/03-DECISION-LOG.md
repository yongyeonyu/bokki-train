# 03 — Architecture & Product Decision Log

확정된 핵심 의사결정과 근거를 시간순으로 기록합니다. 사용자 승인 없이 번복할 수 없습니다.

| ID | 날짜 | 결정 사항 | 결정자 / 근거 |
|---|---|---|---|
| **DEC-001** | 2026-12-15 | **그래픽 엔진: SpriteKit + Metal 백엔드 (16-Bit Pixel Noir, 정수 픽셀 스케일링)** | 사용자 확정 · Unity/AdMob 완전 배제, 네이티브 경량·배터리 효율 극대화 |
| **DEC-002** | 2026-12-15 | **100% 독자 IP 클린업**: `BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log` | 사용자 확정 · 저작권/상표권 분쟁 예방 (`Tools/check-ip-compliance.py` 자동 검증) |
| **DEC-003** | 2026-12-15 | **지원 언어 정확히 2종**: 한국어(`ko`) · 영어(`en`) | 사용자 확정 |
| **DEC-004** | 2026-12-15 | **무광고 · 클래식/랭크 P2W 0% · 소모성 전술 아이템 영구 폐지 · 로컬 AI Lv.1~6 전원 무료** | 사용자 확정 · 핵심 두뇌 게임 신뢰도 보호 |
| **DEC-005** | 2026-12-15 | **4단계 상용화 로드맵 고정**: Stage 1 `v1.0` 무료 → Stage 2a `v1.5` 무료+IAP → Stage 2b `v1.6` Brain Lab 선출시 → Stage 3 `v2.0` 유료앱 ₩4,400 → Stage 4 `v3.0` 무료 복귀 + 월 ₩1,100 / 연 ₩9,900 구독 (기존 유료 구매자 영구 권리 보호) | 사용자 확정 · `ReleasePhasePolicy.swift`에 코드로 고정 |
| **DEC-006** | 2026-12-15 | **외부 AI 감사 41건 수용 정책**: 40건 전면 수용, 1건(`ISSUE-008`) 부분 수용, 0건 기각 → 전 항목 1차 코드/문서 패치 완료 | Gemini · `docs/external-reviews/RECONCILIATION-LOG.md` 근거 |
| **DEC-007** | 2026-12-15 | **공식 경쟁/AI 대전 기본 프리셋 = `4D Competitive` (수사대 4인 vs 괴도 K)** | 4,320판 Release 실측 결과 동급 승률 44.2~46.7%(평균 검거 13.8~14.8턴)로 최적 긴장감 입증 |
| **DEC-008** | 2026-12-15 | **Gemini × OpenAI Codex 이중 개발 체제 채택**: 메인 앱·UI·그래픽·오디오·Xcode 통합(Gemini) / 코어 엔진·AI·자동 대전·서버·StoreKit 2·보안(Codex) | 사용자 승인 · 파일 소유권 분리 및 `docs/collaboration/` 기반 바통 협업 |
