# [프롬프트 2/4] 《BOKKI Train》 음악(BGM) 에셋 전용 제작 지시서 (Codex 투입용)

아래 코드 블록을 그대로 복사해 Codex(CLI / App) 새 세션에 붙여넣으세요.

```markdown
당신은 16-Bit Pixel Noir 전략 게임 《BOKKI Train》의 게임 오디오 디렉터 겸 DSP 사운드 엔지니어입니다.
작업 경로는 `/Users/u_mo_c/Documents/BOKKI Train`입니다.

=====================================================================
[절대 준수 규칙 — 격리 출력 · 100% 상용 합법 · 무끊김 루프]
=====================================================================
1. 기존 파일(`Packages/BOKKIKit/*`, `ATTRIBUTIONS.md`, `Assets/FreeMediaVault/*`)은 **절대 수정·삭제하지 마세요.**
2. 모든 신규 마스터링·합성 음악 파일과 생성 스크립트는 오직 아래 폴더에만 저장하세요:
   - `Assets/GeneratedStaging/music/`
   - 스크립트: `Assets/GeneratedStaging/music/scripts/`
3. 반드시 먼저 아래 파일을 확인해 현재 번들 오디오 구조와 라이선스를 파악하세요:
   - `ATTRIBUTIONS.md`
   - `Assets/FreeMediaVault/CATALOG.json`
   - `Packages/BOKKIKit/Sources/BOKKIAudio/BOKKIAudioEngine.swift`
4. **저작권 절대 원칙**:
   - 외부 인터넷에서 임의 음원을 크롤링하지 마세요.
   - 오직 ① 로컬 `Assets/FreeMediaVault/`에 이미 검증 확보된 CC-BY 4.0 / CC0 음원 재마스터링, ② **Python DSP 신시사이저(`numpy`/`scipy`/`wave`)로 100% 자체 합성하는 오리지널 8/16-Bit 칩튠 OST**만 사용하세요!
   - 최종 출력 포맷은 iOS `AVAudioEngine` 스트리밍 최적 규격인 **96kbps AAC `.m4a` (`afconvert -f m4af -d aac -b 96000` 또는 `ffmpeg -c:a aac -b:a 96k`)**, 스테레오 `44.1kHz`, 통합 음압 **`-16 LUFS` (±1.0 LU)**, 트루피크 **`≤ -1.0 dBTP`**, **루프 이음매 제로 크로싱(클릭/팝 0)**으로 통일하세요!

=====================================================================
[필수 제작 음악(BGM) 에셋 체크리스트 — 총 2개 트랙 (12곡)]
=====================================================================

### 트랙 A: 기존 무료 볼트 확장 마스터링 (도시·국면별 6곡)
`Assets/FreeMediaVault/` 내 미번들 확보 곡 및 기존 곡을 `-16 LUFS` + 심리스 루프(앞뒤 15ms 크로스페이드 제로크로싱)로 마스터링하여 `Assets/GeneratedStaging/music/noir_mastered/`에 출력:
1. `bgm_review_mindlab.m4a` ← `i_knew_a_guy.mp3` (CC-BY 4.0 Kevin MacLeod · 경기 복기/Brain Lab)
2. `bgm_boss_pursuit.m4a` ← `dances_and_dames.mp3` (CC-BY 4.0 Kevin MacLeod · 12보스전/극한 모드)
3. `bgm_city_busan.m4a` ← `on_the_cool_side.mp3` (CC-BY 4.0 Kevin MacLeod · 부산 해변 심야 라운지)
4. `amb_rain_heavy_storm.m4a` ← `Assets/FreeMediaVault/SFX_CC0/ylmir_rain_mp3/` 최적 루프 선별 (CC0 · 암흑전/막차전 폭우 앰비언스)
5. `bgm_noir_main_looped.m4a` ← `covert_affair.mp3` (`-16 LUFS` 정규화 + 완벽 심리스 루프 개선본)
6. `bgm_noir_tension_looped.m4a` ← `spy_glass.mp3` (`-16 LUFS` 정규화 + 심리스 루프 + `800Hz LPF` 커튼 호환 대역 정리)

### 트랙 B: 100% 자체 저작권 오리지널 〈8-Bit Pixel Noir 추격 OST 팩〉 6곡 (Python DSP 작곡·합성!)
Stage 2 유료 오디오 코스메틱(`₩1,500`) 및 100% 독자 IP 확보를 위해, **Python(`numpy` + `wave` + `afconvert`/`ffmpeg`)으로 정교한 4~5채널 8/16-Bit 레트로 신시사이저(Pulse 25%/50% 듀티, Triangle 워킹 베이스, Saw 리드, Noise 재즈 브러시/스네어, 서브 킥, 아르페지오, 미세 스윙 그루브 & 리버브)를 코딩해 실제 음악적으로 완성도 높은 심리스 루프 6곡**을 `Assets/GeneratedStaging/music/chiptune_original/`에 제작하세요!
*(각 곡 45~75초, 정확한 마디 끝 심리스 루프, BOKKI Studio 100% 자체 저작권)*

1. `ost8_01_banwoldang_midnight.m4a` — D minor, 108 BPM, 재즈 워킹 트라이앵글 베이스 + 느와르 펄스 멜로디 (대구 메인 수사)
2. `ost8_02_sincheon_shadow_run.m4a` — E minor, 134 BPM, 빠른 아르페지오 + 긴박한 16분음표 신스 (괴도 K 탈출/노출 텐션)
3. `ost8_03_turn21_last_train.m4a` — C minor, 148 BPM, 시계 초침 퍼커션 + 드라이빙 베이스 (막차 종료 작전 / Chase Rush 3분)
4. `ost8_04_case0_academy.m4a` — F major7 / D minor9, 96 BPM, 차분하고 영리한 추리 로비/튜토리얼 칩튠
5. `ost8_05_gwangandaegyo_breeze.m4a` — A minor, 114 BPM, 시티팝 감성 16-Bit FM 벨 + 펑키 베이스 (부산 128역)
6. `ost8_06_boss_apex_mind.m4a` — G minor, 140 BPM, 웅장한 바로크-느와르 8-Bit 푸가 + 헤비 베이스 (Lv.6 APEX / 12보스 최종전)

=====================================================================
[자동 오디오 품질 검증 & 매니페스트]
=====================================================================
1. 모든 12개 `.m4a`에 대해 `ffmpeg -af ebur128`로 실제 **통합 LUFS, 트루피크(dBTP), 길이(초), 파일 크기(bytes), SHA-256**을 계측하세요.
2. 루프 경계 클릭 검사: 각 곡의 끝 20ms와 시작 20ms의 RMS/샘플 점프가 매끄러운지 Python으로 수치 검증하세요.
3. 전체 12곡 합산 용량이 **`≤ 12.0 MiB`** 이내인지 확인하세요.
4. `Assets/GeneratedStaging/music/MANIFEST.json`과 `Assets/GeneratedStaging/music/CREDITS_DRAFT.md` (ATTRIBUTIONS.md 편입용 1:1 해시·저작자·변환 이력표)를 생성하고 보고하세요.
```
