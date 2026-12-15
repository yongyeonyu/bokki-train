# [프롬프트 3/4] 《BOKKI Train》 효과음(SFX) 에셋 전용 제작 지시서 (Codex 투입용)

아래 코드 블록을 그대로 복사해 Codex(CLI / App) 새 세션에 붙여넣으세요.

```markdown
당신은 16-Bit Pixel Noir 전략 게임 《BOKKI Train》의 시니어 사운드 디자이너입니다.
작업 경로는 `/Users/u_mo_c/Documents/BOKKI Train`입니다.

=====================================================================
[절대 준수 규칙 — 격리 출력 · IMA4 `.caf` · 초경량 무지연]
=====================================================================
1. 기존 `Packages/BOKKIKit/Sources/BOKKIAudio/Resources/SFX/` 및 `ATTRIBUTIONS.md`는 **절대 덮어쓰지 마세요.**
2. 모든 신규/고도화 SFX와 제작 스크립트는 아래 폴더에만 저장하세요:
   - `Assets/GeneratedStaging/sfx/`
   - 스크립트: `Assets/GeneratedStaging/sfx/scripts/`
3. 먼저 아래 파일을 확인해 기존 20종 SFX 명명 규칙과 톤을 일치시키세요:
   - `Packages/BOKKIKit/Sources/BOKKIAudio/BOKKIAudioEngine.swift`
   - `ATTRIBUTIONS.md`
4. **포맷 및 품질 규격**:
   - 출력 포맷: Apple `AVAudioEngine` 제로-레이턴시 규격 **`.caf` (IMA4 ADPCM, 모노 44.1kHz: `afconvert -f caff -d ima4 -c 1`)**.
   - **앞단 무음 제거(Trim < 5ms)**: 터치 즉시 울리도록 선두 무음 0~5ms 이내 엄격 트리밍.
   - **피크 정규화**: `-1.5 dBFS` 기준 일관 음량, 끝단 5ms 페이드아웃(디지털 클릭 0).
   - **100% 상용 합법**: `Assets/FreeMediaVault/SFX_CC0/` (CC0 929파일) 원음 가공·레이어링 또는 **Python 프로시저럴 DSP 신스(`numpy`/`scipy`/`wave`)** 100% 자체 합성만 사용. (BBC SFX 등 비영리 음원 절대 금지!)

=====================================================================
[필수 제작 확장 효과음 24종 체크리스트 (`Assets/GeneratedStaging/sfx/`)]
=====================================================================

### A. Apple Watch & 햅틱 페어링 전용 (5종 — 극초단파·명료한 어택)
1. `sfx_watch_crown_tick.caf` (0.04s) — 미세하고 정밀한 기계식 시계 용두 클릭음
2. `sfx_watch_ack_confirmed.caf` (0.28s) — iPhone 비밀 판정기 ACK 수신 확인 2음 차임
3. `sfx_watch_shield_lock.caf` (0.18s) — 손목 내림 프라이버시 쉴드 잠금 기계 셔터음
4. `sfx_watch_heartbeat_double.caf` (0.85s) — 1홉 초근접 전용 `두근-두근` 저역 60~90Hz 2연타(Taptic 동기화)
5. `sfx_watch_quiz_streak.caf` (0.45s) — 15초 손목 플래시 추리 정답·스트릭 상승 레트로 차임

### B. iPhone / iPad UX & 400ms Hold-to-Peek 원탁 (5종)
6. `sfx_loupe_open.caf` (0.14s) — 밀집 역 `2× Hub Loupe` 돋보기 팝업 경쾌한 줌 스냅
7. `sfx_curtain_hold_charge.caf` (0.40s) — 400ms Hold-to-Peek 길게 누르는 동안 서서히 올라가는 잠금 해제 텐션음
8. `sfx_curtain_shutter_close.caf` (0.16s) — 손을 떼는 순간 0ms 즉각 닫히는 묵직한 카메라/바이저 셔터음
9. `sfx_staging_lock_unit.caf` (0.12s) — 작전 입안(`SquadStagingPlan`) 형사 1명 경로 고정 탁! 스냅
10. `sfx_staging_commit_go.caf` (0.38s) — 수사대 일괄 작전 개시 무전 비프 + 스탬프

### C. 1.35초 스쳐지나감(Near-Miss) & 느와르 신문 리플레이 (4종)
11. `sfx_nearmiss_slowmo_enter.caf` (1.35s) — 1칸 스쳐지나감 슬로모션 타임스트레치(저역 드롭 + 숨죽이는 리버스 우쉬)
12. `sfx_newspaper_press.caf` (0.65s) — 경기 종료 1983 느와르 신문 1면 출력·종이 펼쳐짐 + 잉크 스탬프
13. `sfx_timeslip_rewind.caf` (0.55s) — `Retry My Blunder` 실수 턴 테이프 되감기 효과음
14. `sfx_chalk_draw.caf` (0.15s) — 3색 아날로그 분필판 마킹 시 칠판/종이 분필 마찰음

### D. 극한 모드 & AI 변칙 사건전 (5종)
15. `sfx_last_train_alarm.caf` (0.90s) — 20슬롯 막차 예고 지하철 승강장 종료 벨 + 안내 차임
16. `sfx_ticket_convert_taxi.caf` (0.35s) — 21슬롯 잔여 지하철→택시 1:1 자동 환전 기계 카운터음
17. `sfx_twin_coat_swap.caf` (0.42s) — 이중 괴도전 1회 한정 정체 교환(옷깃 스침 + 미스터리 2음)
18. `sfx_burner_phone_ring.caf` (0.75s) — 공범 검거 시 버너폰 드롭 8-Bit 무전/호출기 진동음
19. `sfx_rule_mutation_stamp.caf` (0.48s) — AI 변칙 룰(`RuleMutationDSL`) 사건 파일 봉인 도장

### E. 멀티 AI 좌석 아레나 & 무전 토론 (5종)
20. `sfx_radio_squelch_in.caf` (0.12s) — AI 동료(`Gemini`/`Claude`/`GPT`) 경찰 무전 송신 시작 치직! 노이즈
21. `sfx_radio_squelch_out.caf` (0.10s) — 무전 종료 삐! 톤
22. `sfx_captain_endorse.caf` (0.30s) — 반장 3초 결정(동료 AI 작전 채택) 긍정 확정음
23. `sfx_captain_override.caf` (0.28s) — 반장 거부권(직접 지휘) 단호한 저역 스위치음
24. `sfx_ai_monologue_unlock.caf` (0.60s) — 경기 종료 후 AI 비밀 속마음(`secretThought`) 봉인 해제 느와르 하프/신스

=====================================================================
[자동 품질 검증 & 매니페스트]
=====================================================================
1. 24개 `.caf` 모두에 대해 **길이(초), 피크 dBFS, 선두 무음(ms), 용량(bytes), SHA-256**을 Python으로 검증하고, 24종 합산 용량이 **`≤ 0.85 MiB`** 이내인지 확인하세요.
2. 각 파일이 `FreeMediaVault` CC0 원음 가공인지 Python DSP 자체 합성인지 명확히 구분하여 `Assets/GeneratedStaging/sfx/MANIFEST.json`과 `CREDITS_DRAFT.md`를 생성하고 보고하세요.
```
