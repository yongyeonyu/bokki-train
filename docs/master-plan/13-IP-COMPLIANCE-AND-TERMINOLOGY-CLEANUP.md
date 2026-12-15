# 13. 지식재산권(IP) 컴플라이언스 & 독자 브랜드·용어 일괄 클린업 기준서

> **상위 문서**: [11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md) · [00-MASTER-PLAN.md](./00-MASTER-PLAN.md)  
> **목적**: Phase 1(`v1.0`) App Store 심사 제출 전 **저작권·상표권·트레이드 드레스(부정경쟁)·Apple Guideline 5.2.1 리젝 리스크를 0%로 차단**하기 위한 금지 목록, 한/영(`ko`/`en`) 독자 용어 치환 표준표, 그리고 출시 전 CI 자동 검사 게이트를 확정합니다.  
> *(※ 본 문서는 개발·제품 설계 차원의 IP 위생 기준이며, 상용 출시 전 필요 시 지식재산 전문 변리사/변호사의 최종 검토를 거칩니다.)*

---

## 1. 법적 경계 원칙 (보호 대상 vs 합법 영역)

| 구분 | 판정 | 적용 원칙 |
|---|---|---|
| **❌ 원작 런던 199노드 지도 / 아트워크 / 보드 외형** | **절대 금지** | 런던 지도·역 배치·연결망 복제 및 플라스틱 로그판·바이저 모자 외형 모방 원천 금지 |
| **❌ 타사 등록 상표 (`Scotland Yard`, `Ravensburger`, `Yard` 연상 부제)** | **절대 금지** | 앱 제목, 부제목, App Store 검색 키워드, 설명문, 스크린샷, 인앱 UI, 릴리즈 노트에 **단 1회도 노출 금지** |
| **❌ 타사 룰북 문장·도표 복사** | **절대 금지** | 튜토리얼·도움말·코치 대사 전량 100% 자체 집필 (한/영 2개 언어) |
| **✅ 게임 메커니즘 자체 (숨바꼭질 추리·티켓 보존·주기적 노출·2연속 이동)** | **합법 (코어 유지)** | 한국·미국(17 U.S.C. §102(b))·EU 공통 **아이디어·표현 이분법**상 게임 규칙·시스템 자체는 저작권 보호 대상 아님. 100% 유지 |
| **✅ 한국 실측 GIS 지도 & 16-Bit Pixel Noir 독자 비주얼** | **합법 (100% 독자)** | OSM(ODbL 1.0)·Copernicus DEM·KRIC(공공누리 1유형) 기반 한국 5대 도시 + 독자 32색 도트 화풍·김 반장·12인 한국 보스 |

---

## 2. 한/영(`ko` / `en`) 독자 용어 일괄 치환 표준표 (Mandatory IP Cleanup Table)

Phase 0 기획·검증 문서 및 프로토타입에서 원작 규칙 대조 편의를 위해 사용했던 임시 표현은 **Phase 1(`v1.0`) 본 앱 `BOKKIApp` 구현 및 스토어 등록 시 아래 우측 독자 용어로 100% 치환**합니다. *(규칙·수학적 동작은 단 1%도 변경하지 않음)*

| 구분 | 기존 임시 표기 (출시 금지) | ✅ 확정 한국어 (`ko`) | ✅ 확정 영어 (`en`) | 규칙 변경 여부 |
|---|---|---|---|---|
| **앱 타이틀** | `DAEGU YARD 1983` / `Scotland Yard` | **`BOKKI Train`** *(임시 정본 · 상표 조회 후 최종 확정)* | **`BOKKI Train`** *(Provisional)* | — |
| **앱 부제목** | `대구 야드 1983` | **`대구 막차 추격전`** *(후보: `광역수사대: 대구 막차 사건`)* | **`Daegu Midnight Chase`** | — |
| **도망자 캐릭터** | `Mr. X` / `괴도 X` | **`괴도 K`** *(또는 `유령 승객`)* | **`Phantom K`** *(또는 `The Phantom`)* | **없음 (동일)** |
| **2~3인 보조 경찰** | `Bobby` / `보비` *(런던 경찰 속어)* | **`순찰대`** (`P1 · P2`) | **`Patrol`** (`P1 · P2`) | **없음 (티켓 ∞·비귀속·검거)** |
| **수단 은폐 티켓** | `Black Ticket` / `블랙 티켓` | **`암행 패스`** | **`Shadow Pass`** | **없음 (전 수단+전용 회랑)** |
| **2칸 연속 이동** | `Double Move (2x)` / `더블 무브` | **`급행 2연속 (2X)`** | **`Express 2X`** | **없음 (2스텝 사전 검증)** |
| **24턴 기록판** | `Travel Log` / `트래블 로그` | **`운행 기록표`** | **`Transit Log`** | **없음 (24슬롯·3/8/13/18/24)** |
| **정통 모드명** | `PURE 1983` / `1983 고정 순` | **`클래식 순수전`** · **`표준 교대 순`** | **`Classic Pure`** · **`Standard Rotation`** | **없음 (동일)** |
| **파운더 칭호** | `DAEGU 1983 FOUNDER` | **`대구 1기 파운더`** | **`Daegu Launch Founder`** | — |
| **도시 전용 회랑** | *(기존 유지 — 100% 한국 독자)* | **`신천대로` / `광안대교 페리` / `한강 수상택시`** | **`Sincheon Corridor` / `Gwangan Ferry` / `Han River Taxi`** | — |

> [!IMPORTANT]
> **코드 심볼 vs 유저 노출 문자열 분리 원칙**:
> - **필수(Phase 1 출시 차단 게이트)**: 유저에게 노출되는 **모든 UI 문자열(`Localizable.xcstrings`), 튜토리얼 대사, 이미지 내 텍스트, App Store 메타데이터, 스크린샷, 개인정보처리방침, 웹사이트**에서 금지어 0건 달성. 최종 앱 타이틀·부제는 KIPRIS/USPTO 선행상표 조회 후 확정하며, 변경 즉시 본 표와 `Tools/check-ip-compliance.py` 규칙을 일괄 동기화합니다.
> - **권장(Phase 1 본 앱 연동 전 리팩터링)**: `BOKKIKit` 내부 Swift 심볼(`Classic1983RuleSet` → `MetroPursuitRuleSet`, `SecretMrXState` → `SecretPhantomState`, `.bobby` → `.patrol`, `.black` → `.shadow`)도 Phase 1 `BOKKIApp` 통합 시점에 일괄 리네이밍하여 오픈소스·바이너리 문자열 검사까지 완전 클린화.

---

## 3. 비주얼 · 구조적 차별화 방어선 (Trade Dress 0% 중첩)

1. **맵 & 지형**: 런던(템스강) 대신 **한국 5대 도시 실측 GIS 지형**(팔공산·신천·금호강·광안대교·한강·영산강·갑천) + 16-Bit Pixel Noir 미학.
2. **UI & 오브젝트**: 실물 플라스틱 로그판 모방 대신 **한국 지하철 노선도·수사 수첩·붉은 고무도장(`검거 완료` / `ARRESTED`)·픽셀 레이다** 기반 독자 인터페이스.
3. **고유 게임 모드 (원작에 없는 독자 발명)**:
   - 〈사건 0호〉 12역 반월당 1분 인터랙티브 튜토리얼
   - Quantum Oracle 3턴 수학적 필승 퍼즐
   - Bayesian Brain Lab(형사 스케치패드 + F1/Brier 채점 + 6축 두뇌 프로파일)
   - 김 반장 `Retry My Blunder` + `Near-Miss` 1.35초 슬로모션 동기화 리플레이
   - Duplicate Mirror 2레그 랭크전 + 〈AI vs 인간 아레나 (속마음 공개 리플레이)〉

---

## 4. Phase 1 출시 전 자동 IP 위생 CI 게이트 (`Tools/check-ip-compliance.py` — `ISSUE-010` 구현 완료!)

App Store Connect 제출 및 매 PR마다 **한·영 양방향 자동 IP 린터**를 실행해, **사용자 노출 문자열에서 1건이라도 검출되거나 검사 대상 파일이 누락되면 빌드를 즉시 실패**시킵니다.

```bash
# Swift 사용자 노출 리터럴(BOKKILanguage, TutorialScenario, RuleMutationDSL, AIStrategyMemory) +
# HTML 프로토타입(bokki-ui-ux-wireframe.html, bokki-train-playable.html) 한/영 금지어 전수 스캔!
python3 Tools/check-ip-compliance.py
# 종료 코드 0 ("0 violations (KO/EN)") 이어야만 통과! (Phase 1 앱 타깃 생성 시 Localizable.xcstrings, Info.plist, 스토어 메타데이터 추가)
```

### App Store Connect 메타데이터 체크리스트 (Guideline 5.2.1 대응)
- [ ] **앱 이름 / 부제목 / 키워드(100자)**: `Scotland Yard`, `Ravensburger`, `Mr. X`, `London` 등 타사 상표·연상어 0건.
- [ ] **추천 안전한 키워드 (KO)**: `추리,보드게임,지하철,대구,두뇌게임,전략,숨바꼭질,탐정,퍼즐,픽셀,도트,오프라인`
- [ ] **추천 안전한 키워드 (EN)**: `deduction,board game,metro,subway,strategy,brain,detective,puzzle,pixel,noir,hidden movement`
- [ ] **스크린샷 & 프리뷰 영상**: 독자 16-Bit Pixel Noir 대구 지도 + `괴도 K / Phantom K` · `순찰대 / Patrol` · `암행 패스 / Shadow Pass` 표기 확인.
- [ ] **외부 데이터/오디오/폰트 출처 (`ATTRIBUTIONS.md` ↔ 앱 내 `CreditsView`)**: OSM ODbL 1.0 · Copernicus DEM · KRIC · Kevin MacLeod CC-BY · Kenney/Junkala/Freesound CC0 · Galmuri/Neo둥근모 SIL OFL 1.1 전원 표기 완료.
