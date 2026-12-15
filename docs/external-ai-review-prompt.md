# 《BOKKI Train》 타 AI 교차 검증용 프롬프트 패키지 (External AI Review Prompt)

> **사용 방법**:
> 1. **[preview/bokki-train-playable.html](../preview/bokki-train-playable.html)** (100% 독립형 단일 HTML 파일, 외부 의존성 0개)을 Claude(Artifacts/파일 첨부), ChatGPT(Canvas/코드 인터프리터), 또는 다른 AI에게 첨부하세요.
> 2. 아래 **한국어 검증 프롬프트**(또는 **영문 정밀 검증 프롬프트**)를 그대로 복사해 붙여넣으세요.
> 3. 타 AI의 피드백 중 타당한 항목을 다시 가져오시면 바로 패치에 반영해 완성도를 극한까지 끌어올릴 수 있습니다.

---

## 📋 복사해서 바로 쓰는 한국어 교차 검증 프롬프트 (추천 정본)

```markdown
첨부한 `bokki-train-playable.html`은 1983년 원작 보드게임 《Scotland Yard》 규칙을 100% 충실히 유지하면서, 한국 대구 도시철도 100노드(1·2·3호선·대경선·신천대로 블랙티켓 전용 급행 회랑) 위에 16-Bit Pixel Noir 정통 두뇌 전략게임으로 재구축 중인 iOS/iPadOS 앱 **《BOKKI Train》**의 독립형 웹 프리뷰입니다.

비즈니스 모델은 **완전 무광고(Zero-Ads) + 0% P2W**이며, 출시를 4단계로 분리할 예정입니다:
- **Phase 1 (v1.0)**: 완전 무료 출시 (대구 100노드 · 1983 원작 · Lv.1~3 AI · 로컬 2인 바이저 대전)
- **Phase 2 (v1.5)**: 유료 앱 전환 (부산 128노드 + Lv.4~5 그랜드마스터 AI + 3턴 양자 필승 퍼즐 + 김 반장 복기)
- **Phase 3 (v2.0)**: 앱 내 구매(IAP) 확장 (서울 72 / 수도권 199 / 광주 / 대전 DLC + 16-Bit 코스메틱, 기존 Phase 1~2 파운더 영구 보호)
- **Phase 4 (v3.0)**: 초저가 월 정액 온라인 패스 (월 ₩1,100 / 연 ₩9,900 · 치팅 0% 온라인 1v1 · Duplicate Mirror 2레그 랭크 · 비동기 24h · 주간 리그 · 전 도시 온라인)

이 HTML 파일의 코드·로직·UI·플레이 경험을 **직접 분석하고 시뮬레이션/플레이해 본 뒤**, 칭찬은 최소화하고 **냉정하고 날카로운 프로 게임 디렉터 & 수익화 전문가 시각**으로 아래 6개 항목을 검증해 주세요.

### 검증 요청 항목 (6대 축)
1. **부족한 부분 · 버그 · UX 마찰**:
   - 첫 실행 후 3분 안에 초보자가 막히거나 헷갈릴 지점은?
   - 100노드 밀집 구간(반월당·청라언덕·명덕 등) 터치/클릭 조작성, 시인성, 모바일(iPhone) 화면 대응에서 보완할 점은?
   - 코드상 숨어 있는 1983 원작 규칙 오류나 엣지 케이스 버그가 있는가?
2. **5단계 난이도 (`Lv.1 순경` → `Lv.5 그랜드마스터`) 적정성**:
   - 각 티어의 AI 로직(`chooseAIDetectiveMove`, `chooseAIMrXMove`)과 인지 어시스트 해제 단계가 실제로 체감 격차를 만드는가?
   - 너무 쉽거나, 불합리하게 어렵거나, 지루해지는 난이도 절벽 구간이 있다면 구체적으로 어떤 수치를 어떻게 조정해야 하는가?
3. **진짜 재미(도파민·긴장감)가 터지는 부분 vs 김 빠지는 부분**:
   - 형사 플레이 / 괴도 X 플레이 / 로컬 2인 바이저 대전 / 3턴 양자 퍼즐 각각에서 가장 짜릿한 순간과 반대로 루즈해지는 턴 구간은 어디인가?
   - 원작 1983의 순수성을 훼손하지 않으면서 긴장감을 2배로 끌어올릴 연출·피드백 아이디어 3가지는?
4. **고도의 두뇌 활용(전략성) 검증**:
   - 플레이어가 오토파일럿(생각 없이 클릭)에 빠지지 않고 진짜 머리를 쓰게 만드는 요소(티켓 보존 귀속, 신천대로 회랑, Mind Lab F1 채점, 작전 입안, 3턴 양자 퍼즐)가 제대로 작동하는가?
   - Chess.com / Into the Breach / Mind MGMT 수준으로 두뇌 스포츠의 깊이를 더 끌어올리려면 무엇을 추가·수정해야 하는가?
5. **자연스러운 유료 전환(결제 유도) 검증**:
   - `🗺️ 전국 작전 지도 & 패스` 모달, 라이브 스킨 체험(조선 포도청/네온 사이버), 경기 종료 후 김 반장 `Retry My Blunder`, 파운더 도장, 월 ₩1,100 온라인 패스 티저가 **반감 없이 진짜 결제 욕구를 자극하는가?**
   - *"이 정도면 유료 앱 ₩2,200~3,300 / 서울 맵 ₩3,300 / 월 ₩1,100 구독을 기꺼이 낸다"*로 바꾸기 위해 부족한 결정적 한 방은?
6. **최종 점수표 & 우선순위 Top 5 실행 패치**:
   - 각 항목 10점 만점 채점 + **출시 전 반드시 고쳐야 할 Top 5 액션 아이템**(코드/규칙/UX/수익화 구체안)을 정리해 주세요.
```

---

## 📋 English Cross-AI Audit Prompt (For Global Benchmark Critique)

```markdown
Attached is `bokki-train-playable.html`, a 100% standalone playable HTML preview of **《BOKKI Train》**, a 16-Bit Pixel Noir iOS/iPadOS deduction strategy game faithfully preserving the 1983 Ravensburger *Scotland Yard* rules on a 100-node Daegu Metro map (Lines 1–3, Daegyeong Line, and a 6-edge exclusive Sincheon Expressway Black-Ticket corridor).

Our Zero-Ads, 0% P2W monetization rolls out in 4 strict stages:
- Phase 1 (v1.0): Completely Free (Daegu 100-node, 1983 Pure, Lv.1–3 AI, Local 2P Visor Pass-and-Play)
- Phase 2 (v1.5): Paid Upfront App (~$1.99–$2.49: Busan 128-node, Lv.4–5 Grandmaster AI, Daily 3-Turn Quantum Puzzles, Kim Banjang Review)
- Phase 3 (v2.0): IAP Expansion (Seoul 72 / Metro 199 / Cosmetics; Phase 1–2 Founders permanently grandfathered via StoreKit 2 `AppTransaction`)
- Phase 4 (v3.0): Ultra-low Monthly Online Pass ($0.99/mo / $7.99/yr: Server-Authoritative Zero-Knowledge Online 1v1, Duplicate Mirror 2-Leg Ranked, 24h Async + Live Activity, Weekly Leagues, All Cities Online)

Please inspect the code and playtest all modes (Detective, Mr. X, Local 2P, 3-Turn Quantum Puzzles, Mind Lab F1 Sketchpad, Squad Staging, National Ops Map & Live Skin Try-On), then give a **brutally honest, concrete critique** across:
1. **Missing Pieces, Bugs & Mobile UX Friction** (first-3-minute onboarding, 100-node legibility, 1983 rule edge cases)
2. **5-Tier Difficulty Calibration** (actual AI skill separation, unfair/dull cliffs, exact tuning adjustments)
3. **Fun & Emotional Tension Peaks** (Detective vs Mr. X suspense, Reveal & Near-Miss payoff, Replay impact)
4. **High-Level Cerebral Depth** (anti-autopilot mechanics, Ticket Economy, Quantum Forced-Capture, Mind Lab F1, comparison vs *Into the Breach* / *Mind MGMT* / *Chess.com*)
5. **Natural Monetization & Subscription Conversion** (would players gladly pay $0.99/mo or buy Seoul 199? What feels pushy vs genuinely irresistible?)
6. **Scorecard (/10 per pillar) + Ranked Top 5 Highest-ROI Fixes before iOS Phase 1 launch.**
```
