# 《BOKKI Train》 외부 AI 교차 검증(External Review) 전용 폴더

이 폴더는 **기존 개발 문서(`docs/master-plan/*`, `docs/AI-HANDOFF-MASTER-SPEC-FOR-EXTERNAL-REVIEW.md`), Swift 코드(`Packages/BOKKIKit/*`), HTML 와이어프레임(`preview/*`)을 일절 건드리지 않고**, 외부 AI(Claude, ChatGPT/Codex, Gemini 등)의 독립 검토·감사 리포트만 안전하게 수집하기 위한 격리 공간입니다.

## 폴더 규칙
1. **원본 절대 보호 (Read-Only)**: 외부 AI는 이 `docs/external-reviews/` 폴더 바깥의 어떤 파일도 수정·삭제·이동·생성하지 않습니다.
2. **리뷰어별 하위 폴더 생성**: 각 외부 AI는 아래 형식으로 자기 폴더를 만들어 6개 문서를 작성합니다.
   - 예: `docs/external-reviews/claude-opus-2026-12-15/`
   - 예: `docs/external-reviews/codex-gpt5-2026-12-15/`
3. **표준 산출물 6종**:
   - `00-EXECUTIVE-AUDIT-SUMMARY.md` — 전체 총평 · 출시 준비도 점수 · Top 10 결함/개선안
   - `01-GAMEPLAY-RULES-AND-FUN-REVIEW.md` — 1983 원작 충실도 · 밸런스 · 난이도 6단계 · 두뇌/변칙 재미 심층 검토
   - `02-ARCHITECTURE-CODE-AND-SECURITY-REVIEW.md` — 문서 vs 실제 Swift 코드(`Packages/BOKKIKit`) 대조 · 보안/치팅/AI 인젝션/성능 검토
   - `03-MONETIZATION-APPSTORE-AND-IP-REVIEW.md` — 4단계 상용화(`무료→무료+IAP→유료 앱→월정액`) · StoreKit 2 · Apple 심사 리젝 · IP 법적 리스크 검토
   - `04-UI-UX-AND-MULTI-DEVICE-REVIEW.md` — iPhone · iPad · Apple Watch UX · 튜토리얼 · KO/EN · 와이어프레임(`preview/*.html`) 대조 검토
   - `05-ACTIONABLE-PATCH-SPEC.md` — Antigravity가 즉시 채택/판정/패치할 수 있는 `ISSUE-ID` 기반 수정 명세표
4. **최종 통합 (Reconciliation)**:
   - 외부 AI 리뷰가 이 폴더에 저장되면, Antigravity가 모든 `ISSUE-ID`를 검증하여 **`[채택 / 부분채택 / 기각(근거)]` 판정표(`RECONCILIATION-LOG.md`)**를 작성하고, 채택된 항목만 원본 문서·Swift 코드·와이어프레임에 반영한 뒤 `swift test` 및 Chrome 검증으로 마감합니다.

## 바로 복사해 쓸 프롬프트
- [PROMPT-FOR-EXTERNAL-AI.md](file:///Users/u_mo_c/Documents/BOKKI%20Train/docs/external-reviews/PROMPT-FOR-EXTERNAL-AI.md)
