# [프롬프트 4/4] 《BOKKI Train》 영상(Video) 에셋 전용 제작 지시서 (Codex 투입용)

아래 코드 블록을 그대로 복사해 Codex(CLI / App) 새 세션에 붙여넣으세요.

```markdown
당신은 16-Bit Pixel Noir 전략 게임 《BOKKI Train》의 모션 디렉터 겸 자동화 영상 파이프라인 엔지니어입니다.
작업 경로는 `/Users/u_mo_c/Documents/BOKKI Train`입니다.

=====================================================================
[절대 준수 규칙 — 코드 기반 60fps 무손실 픽셀 영상 + 격리 출력]
=====================================================================
1. 기존 프로젝트 파일(`Packages/*`, `docs/*`, `preview/*`)은 **절대 수정하지 마세요.**
2. 모든 영상 산출물·렌더 스크립트·시네마틱 프롬프트는 오직 아래 폴더에만 저장하세요:
   - `Assets/GeneratedStaging/video/`
   - 스크립트: `Assets/GeneratedStaging/video/scripts/`
3. **핵심 제작 전략 (Codex 단독 100% 가능 · 비용 ₩0 · Apple App Store 최적화)**:
   - Apple App Store 앱 프리뷰 심사 규정은 **"실제 앱 UI/게임플레이 영상 중심"**을 요구하며, 16-Bit Pixel Noir 게임은 흐린 AI 생성 영상보다 **실제 픽셀 시트(`Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets/*.png`) · 실제 대구 100역 좌표(`daegu-v2.json`) · 한글 픽셀 폰트(`Assets/Fonts/Galmuri11-Bold.ttf`, `neodgm.ttf`) · 실제 오디오(`BOKKIAudio/Resources/`)를 Python(`Pillow` Nearest-Neighbor 정수 스케일) + `ffmpeg`로 직접 렌더링한 60fps 칼같은 픽셀 영상**이 압도적으로 고품질입니다!
   - 출력 코덱: **H.264 (`libx264`, `-pix_fmt yuv420p`, `-profile:v high`), AAC 48kHz 스테레오 (`192kbps`), `-movflags +faststart`** (App Store Connect 바로 업로드 가능 규격!).
4. **IP 클린 & 2개 언어 전용**:
   - 영상 자막·UI는 **한국어(`_ko`) / 영어(`_en`) 2종**만 제작.
   - 허용 공식 용어: `BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log`. (금지어 0건!)
   - **허위 과장 금지**: "완전 무료"가 아닌 유료 기능(멀티 AI)이 등장할 때는 `Optional Expansion` / `선택 확장` 명확 표기, Stage 1 영상은 Stage 1 무료 기능만 노출.

=====================================================================
[필수 제작 영상 에셋 체크리스트 — 총 5개 산출물]
=====================================================================

### 영상 1: App Store iPhone 세로 앱 프리뷰 2종 (`886×1920`, 30fps, 28초)
- 파일: `appstore_preview_iphone_ko.mp4`, `appstore_preview_iphone_en.mp4`
- **스토리보드 (0~28초 — 심장 쫄깃한 5막 구성)**:
  - `0~4s` **[훅]**: 심야 대구 100역 16-Bit 픽셀 지도 + 떨어지는 빗방울 + `bgm_noir_main.m4a` + 자막 *"대구 100개 역, 사라진 괴도 K를 추적하라"* / *"100 Stations. One Phantom. Zero Luck."*
  - `4~10s` **[추리 & 후보 소거]**: 반월당에서 `🚕 택시` → 후보 3곳 점등 → `🚇 지하철` → 후보 2곳으로 좁혀지는 애니메이션 + `sfx_move_subway.caf` + `2× Hub Loupe` 확대 선택.
  - `10~16s` **[3턴/8턴 목격 & 심박]**: 화면이 `Crimson Reveal LUT`로 전환되며 서치라이트 핑 + `sfx_reveal_siren.caf` + 신천대로 `🖤 암행 패스` 회랑 파동 경고 + 형사 3방위 삼각 포위!
  - `16~22s` **[1.35초 스쳐지나감 & 검거 도장]**: 1칸 스쳐지나감 붉은 링 슬로모션(`sfx_near_miss.caf`) → `ARRESTED` 붉은 도장 쾅!(`sfx_stamp_arrest.caf`) + 느와르 신문 1면!
  - `22~28s` **[엔딩 카드]**: *"무료 Lv.1~6 APEX · 광고 0% · iPhone · iPad · Apple Watch"* / *"Free Lv.1–6 APEX · Zero Ads · iPhone · iPad · Watch"* + `BOKKI TRAIN` 로고.

### 영상 2: App Store iPad 가로 앱 프리뷰 2종 (`1600×1200`, 30fps, 25초)
- 파일: `appstore_preview_ipad_ko.mp4`, `appstore_preview_ipad_en.mp4`
- **핵심 연출**: 좌측 68% 대구 100역 광활한 픽셀 맵 + 우측 32% 24슬롯 운행 기록표 실시간 도장 + **카페 원탁 180° Pass-and-Play & Apple Watch 비밀 손목 바이저** 전환 컷!

### 영상 3: 인게임 타이틀 화면 심리스 루프 배경 (`1080×1920`, 30fps, 8초 무음 루프)
- 파일: `title_bg_midnight_rain_loop.mp4`
- **핵심 연출**: 대구 실측 픽셀 지도 위를 달리는 1·2·3호선 미니 픽셀 열차 불빛 + 대각선 픽셀 빗방울 + 간헐적 반월당 서치라이트 스캔 (0초와 8초 프레임 완벽 심리스 연결).

### 영상 4: 사건 0호 튜토리얼 5초 오프닝 인트로 (`1080×1920`, 30fps, 5초)
- 파일: `case0_intro_ko.mp4`, `case0_intro_en.mp4`
- **핵심 연출**: 1983 타자기 사운드와 함께 *"CASE 00 · 반월당 심야 사건 / 60초 만에 첫 검거를 완수하라"* 느와르 사건 파일 도장 오픈 연출.

### 영상 5: SNS 쇼츠/릴스용 15초 바이럴 티저 (`1080×1920`, 60fps, 15초 — Stage 2 멀티 AI 홍보용)
- 파일: `shorts_multiai_debate_ko.mp4`, `shorts_multiai_debate_en.mp4`
- **핵심 연출**: *"내 팀원 Gemini와 Claude가 서로 싸운다?!"* — 3초 반장 무전 토론 카드 → Claude 채택 → 경기 후 **Gemini의 비밀 속마음("아, 인간이 진짜 칠성교를 끊었다...")** 공개 펀치라인!

### 보너스 문서: 외부 AI 시네마틱 영상 툴(Sora / Dreamina / Veo)용 프롬프트 시트
- 파일: `Assets/GeneratedStaging/video/EXTERNAL-AI-VIDEO-PROMPTS.md`
- 별도로 Sora 웹/API나 Dreamina에서 5초 느와르 배경 컷신(비 내리는 대구 심야 지하철 플랫폼·트렌치코트 실루엣)을 뽑고 싶을 때 바로 복붙할 수 있는 영문 프롬프트 4종 + `ffmpeg` 32색 도트화 후처리 커맨드 포함.

=====================================================================
[자동 검증 & 완료 보고]
=====================================================================
1. `ffprobe`로 모든 `.mp4`의 **해상도, fps, 길이(초), 비디오/오디오 코덱, 용량(MB), SHA-256**을 검증하고, App Store 규격(`886×1920` / `1600×1200`, `15~30초`, `≤ 500MB`) 통과 여부를 확인하세요.
2. 각 영상에서 대표 키프레임 3장(`0.2`, `0.5`, `0.8` 지점)을 `Assets/GeneratedStaging/video/thumbnails/`에 PNG로 추출해 시각 검수가 바로 가능하게 하세요.
3. `Assets/GeneratedStaging/video/MANIFEST.json`을 생성하고 기존 파일 무수정 확인 후 간결히 보고하세요.
```
