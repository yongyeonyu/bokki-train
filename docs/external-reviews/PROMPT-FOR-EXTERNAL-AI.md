# 외부 AI 검토 의뢰용 마스터 프롬프트 (복사해서 바로 사용)

아래 프롬프트를 **Claude Code, Codex, Cursor, Gemini CLI 등 워크스페이스 접근 가능한 AI**에 그대로 붙여넣어 주세요.  
(파일 쓰기 기능이 없는 웹 채팅형 Claude / ChatGPT에 맡길 때는 문서 하단의 **[웹 채팅용 2줄 추가 문구]**를 맨 위에 덧붙여 사용하세요.)

---

```markdown
당신은 20년 경력의 수석 게임 디렉터 · Apple iOS/iPadOS/watchOS 수석 아키텍트 · StoreKit 2/App Store 심사 전문가 · 멀티플레이/AI 보안 레드팀(Red-Team) 감사관입니다.

지금부터 현재 워크스페이스(`/Users/u_mo_c/Documents/BOKKI Train`)에 구축된 《BOKKI Train》의 전체 개발 문서, Swift 패키지 코드, UI/UX 와이어프레임을 철저하게 교차 검증(Audit & Review)해 주세요.

=====================================================================
[절대 준수 규칙 — READ-ONLY & 격리 출력]
=====================================================================
1. 기존 파일은 **단 한 글자도 수정·삭제·덮어쓰기·이동하지 마세요.**
   - 수정 금지 대상: `docs/master-plan/*`, `docs/bokki-train-architecture.md`, `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md`, `Packages/*`, `preview/*`, `Assets/*`, `Tools/*` 전부.
2. 당신의 모든 검토·비평·개선안·수정 제안 문서는 **오직 아래 새 폴더 안에만** 작성하세요:
   - 경로: `docs/external-reviews/<본인모델명-YYYY-MM-DD>/`
   - 예: `docs/external-reviews/claude-opus-2026-12-15/` 또는 `docs/external-reviews/gpt5-2026-12-15/`
3. 최종적으로 메인 개발 에이전트(Antigravity)가 당신이 작성한 리뷰 문서를 정독하고, 타당성을 교차 검증한 뒤 원본 문서와 코드를 직접 수정·보완·업데이트할 것입니다. 따라서 **근거 파일 경로·줄 번호·재현 시나리오·구체적 Before→After 수정 스펙**을 빠짐없이 작성하세요.
4. 빈말·칭찬·일반론은 생략하고, 실제 출시 후 매출·재미·리텐션·보안·Apple 심사에 치명타를 줄 **진짜 결함·헛점·문서-코드 괴리·더 재밌게 만들 뾰족한 대안** 위주로 날카롭게 파고드세요.

=====================================================================
[이미 확정된 프로젝트 불변 전제조건 — 뒤집지 말고 이 틀 안에서 최적화/검증할 것]
=====================================================================
- 게임 정체성: 1983년 비대칭 숨바꼭질 추격 보드게임 메커니즘을 100% 원작 충실도로 계승하되, 실제 대구 등 한국 도시철도/지형을 16-Bit 픽셀 느와르로 재탄생시킨 고도의 두뇌 추리 앱.
- IP 클린 100%: 원작 상표명·런던 지도·원작 캐릭터/용어 사용 금지 (`BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log` 사용).
- 지원 언어: **한국어(`ko`) / 영어(`en`) 정확히 2개 언어만** 지원.
- 지원 기기: **iPhone · iPad (가로 Split + 카페 원탁 Pass-and-Play) · Apple Watch Companion**.
- 수익화 철학: **광고 0% (Zero-Ads)**, **랭크/클래식 P2W 0%**, **소모성 전술 아이템 영구 폐지**.
- 무료 vs 유료 핵심 경계:
  - 무료: 결정론적 로컬 알고리즘 AI (`Lv.1 ~ Lv.6 APEX` 전 단계 무료) + 대구 100역 + 60초 튜토리얼.
  - 유료: 멀티 AI API / 외부 AI 에이전트 연동(Gemini·Claude·GPT·Ollama·MCP·Webhook 다중 좌석, AI 팀원 대행, 숙적 메모리 진화, AI 난이도 디렉터, 변칙 룰 생성) + 전국 실제 GIS 도시팩 + 스킨/8-Bit OST + 온라인 패스 구독.
- 확정된 4단계 상용화 출시 순서:
  1) Stage 1 (`v1.0`, Build `1000–1999`): **완전 무료**
  2) Stage 2 (`v1.5→v1.6`, Build `2000–2999`): **무료 + 인앱구매** (`v1.6` Brain Lab 선출시)
  3) Stage 3 (`v2.0`, Build `3000–3999`): **유료 앱 (`₩4,400`)**
  4) Stage 4 (`v3.0`, Build `4000+`): **월정액 구독 (`₩1,100/월 · ₩9,900/년`, 기본 앱 `₩0` 복귀)**

=====================================================================
[필수 전수 검토 순서]
=====================================================================
1단계(전체 지도 파악):
- `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md`
- `docs/master-plan/00-MASTER-PLAN.md`
- `docs/bokki-train-architecture.md`

2단계(16개 상세 개발 문서 전수 점검):
- `docs/master-plan/01-BRAIN-GAME-DESIGN.md` ~ `docs/master-plan/15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md` 전체
  * 특히 문서 간 충돌(예: 구버전 출시 순서, 구버전 용어, 수치 불일치, 모순된 스펙)을 전수 색출하세요.

3단계(문서 vs 실제 구현 코드 대조):
- `Packages/BOKKIKit/Sources/BOKKICore/*`
- `Packages/BOKKIKit/Sources/BOKKIDeduction/*`
- `Packages/BOKKIKit/Sources/BOKKIAI/*`
- `Packages/BOKKIKit/Sources/BOKKIAudio/*`
- `Packages/BOKKIKit/Sources/BOKKIPixelRenderer/*`
- `Packages/BOKKIKit/Tests/BOKKIKitTests/*`
  * 문서에는 있다고 적혀 있는데 코드에 없거나 반대로 구현된 부분, 엣지 케이스 버그, 악용 가능한 익스플로잇, 동시성/성능/메모리 문제를 코드 단위로 검증하세요.

4단계(UI/UX 와이어프레임 & 플레이어블 프로토타입 대조):
- `preview/bokki-ui-ux-wireframe.html`
- `preview/bokki-train-playable.html`
  * iPhone/iPad/Apple Watch 실사용 동선, 터치 영역, 정보 과밀, 초보자 이탈 구간, 원탁 패스앤플레이 엿보기 허점, IP 잔재 용어 유무를 검사하세요.

=====================================================================
[필수 작성 산출물 — `docs/external-reviews/<본인모델명-YYYY-MM-DD>/` 내부에 정확히 6개 파일 생성]
=====================================================================

### 파일 1: `00-EXECUTIVE-AUDIT-SUMMARY.md`
- 전체 완성도 평가표 (7개 영역 각 100점 만점: 게임성·규칙 / 두뇌·AI / 멀티플레이·보안 / 수익화·App Store / iPhone·iPad·Watch UX / 문서-코드 정합성 / 출시 실행 가능성)
- 치명적 결함(`P0`) 및 핵심 보완(`P1`) Top 10 요약
- "지금 당장 Phase 1 Xcode 개발을 시작해도 되는가?"에 대한 냉정한 Go / Conditional Go / No-Go 판정 및 선결 조건

### 파일 2: `01-GAMEPLAY-RULES-AND-FUN-REVIEW.md`
- 1983 원작 규칙 100% 구현 누락/왜곡 여부(2~6인, 보비/순찰대, 티켓 보존, 2x 더블무브, 전원 고립, 암행 패스, 전용 회랑)
- 난이도 6단계(`Lv.1~Lv.6 APEX`) 체감 곡선, 4인 vs 5인 형사 밸런스, 대구 100역 그래프 위상 리스크
- 보드게임 대비 **앱만의 재미 극대화** 및 **멀티 AI 대결·협동·숙적 학습·변칙 룰(`RuleMutationDSL`)**에서 플레이어가 지루해지거나 파훼(치즈 전략)할 지점과 이를 뒤집는 고도화 아이디어

### 파일 3: `02-ARCHITECTURE-CODE-AND-SECURITY-REVIEW.md`
- 문서 스펙 vs `Packages/BOKKIKit` 실제 Swift 코드 불일치 목록 (파일명·심볼·라인 명시)
- 치팅·익스플로잇 레드팀 분석:
  - 클라이언트가 괴도 K 좌표를 훔쳐볼 경로(메모리, 로그, Watch/Bonjour/WebSocket, 튜토리얼, 리플레이)
  - AI 프롬프트 인젝션 / `AIMemoryBank` 오염 / `RuleMutationDSL` 밸런스 붕괴 / 외부 Webhook·MCP SSRF·타임아웃 악용
  - Cloudflare Durable Objects·R2·APNs 비용 폭탄(DDoS/토큰 남용) 및 오프라인↔온라인 상태 동기화 오류
- SpriteKit + Metal 픽셀 렌더링, 오디오 스트리밍, Swift 6 동시성 및 메모리/배터리 리스크

### 파일 4: `03-MONETIZATION-APPSTORE-AND-IP-REVIEW.md`
- **Stage 1(무료) → Stage 2(무료+IAP) → Stage 3(유료 앱 ₩4,400) → Stage 4(월정액 ₩1,100)** 전환 시 발생하는 실제 Apple App Store 운영·심사 함정:
  - `AppTransaction.originalAppVersion`(`CFBundleVersion`) 경계 케이스, 환불/가족공유/재설치/기기변경 시 Grandfathering 오류 가능성
  - Apple App Review Guidelines (2.1, 3.1.1, 3.1.2, 3.1.3, 4.2, 5.1.1 등) 리젝 트리거 정밀 점검 (특히 BYOK API 키 입력 UI, 외부 LLM 과금 고지, 유료→무료 전환 시 기존 구매자 안내, 무료 체험/보너스 패스 지급 방식)
- **IP & 저작권 최종 법적 리스크 감사**: 16개 문서 + Swift 코드 + HTML + 무료 음원/폰트 라이선스(CC-BY 4.0 크레딧 표기 요건, OSM ODbL 귀속 및 상용 지도 파생물 요건!)에 남은 법적 지뢰 전수 체크
- 가격 탄력성·전환율 관점에서 유료 결제 욕구(특히 Stage 2 멀티 AI IAP → Stage 3 유료 앱 → Stage 4 월 ₩1,100 구독)를 더 끌어올릴 보완안

### 파일 5: `04-UI-UX-AND-MULTI-DEVICE-REVIEW.md`
- iPhone(한손 엄지 UX, 100노드 밀집 구간 오탭, Dynamic Island/Live Activity)
- iPad(68/32 Split 정보 과부하 여부, 카페 원탁 180° 패스앤플레이 시 물리적 엿보기/오조작 방지)
- Apple Watch(배터리 소모, 손목 내림 블러·Haptic/Taptic 타이밍, Bonjour TLS 연결 끊김 시 UX 복구, `WCSession` vs 로컬 네트워크 전환UX)
- 60초 사건 0호 튜토리얼 이탈 지점, 색약/저시력/접근성, **한국어/영어 2개 언어 UI 문자열 길이 깨짐** 검사

### 파일 6: `05-ACTIONABLE-PATCH-SPEC.md`  (★ Antigravity 최종 반영용 핵심 문서)
아래 표준 템플릿으로 **모든 발견 사항에 고유 ID를 부여**하여 정리하세요. (모호한 조언 금지 — 바로 실행 가능한 수정안만 기록)

```markdown
### [ISSUE-001] (제목)
- **심각도**: P0 (출시 차단) | P1 (핵심 보완) | P2 (품질/재미 향상) | P3 (선택/마이너)
- **영역**: Gameplay | Code/Security | Monetization/AppStore | IP/Legal | UX/Watch | Doc-Drift
- **대상 파일**: `경로/파일명` (관련 섹션 또는 라인 번호)
- **현재 문제 & 근거**: (구체적 재현 경로 또는 문서 간 충돌 인용)
- **제안 수정안 (Before → After)**: (바꿀 규칙·수치·아키텍처·코드 로직을 구체적으로 명세)
- **검증 방법 (Test / DoD)**: (수정 후 통과해야 할 단위 테스트 또는 체크리스트)
- **Antigravity 판정 (비워둘 것)**: [ ] 채택 / [ ] 부분채택 / [ ] 기각 — 사유:
```

마지막으로, 작업 완료 후 **수정한 기존 파일이 0개임을 검증한 뒤**, 생성한 6개 파일의 경로 목록과 P0/P1 이슈 개수를 간결히 보고해 주세요.
```

---

## (선택) 파일 쓰기 도구가 없는 웹 채팅형 AI(Claude.ai / ChatGPT 웹)용 추가 문구
웹 채팅에 `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md` 등을 첨부해 맡길 때는 위 프롬프트 맨 위에 아래 3줄만 추가하세요:

```markdown
[웹 채팅 환경 안내] 당신은 로컬 파일 쓰기 도구가 없으므로, 위 6개 파일(`00-EXECUTIVE-AUDIT-SUMMARY.md` ~ `05-ACTIONABLE-PATCH-SPEC.md`)의 내용을 파일명 헤더와 함께 마크다운 코드블록으로 빠짐없이 출력해 주세요. 내가 그대로 `docs/external-reviews/<모델명-날짜>/` 폴더에 저장한 뒤 메인 개발 에이전트(Antigravity)에게 전달하겠습니다.
```
