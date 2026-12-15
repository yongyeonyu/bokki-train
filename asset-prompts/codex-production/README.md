# 《BOKKI Train》 Codex 병렬 에셋 제작 프롬프트 킷 (이미지 · 음악 · 효과음 · 영상)

## 1. OpenAI Codex(CLI / App) 미디어 생성 가능 범위 요약

| 에셋 종류 | Codex 단독 가능? | 실제 동작 방식 & 권장 전략 |
|---|:---:|---|
| **🖼️ 이미지** | **✅ 가능** | ① **내장 `imagegen` 스킬** (ChatGPT 로그인 세션 또는 `OPENAI_API_KEY`로 앱 아이콘·키아트·배경 원화 생성)<br/>② **Python(`Pillow`/`numpy`) + `palette-lock.json` 32색 양자화**: 인게임 도트 시트·랜드마크·UI는 `imagegen` 원화를 양자화하거나 픽셀 스크립트로 1px 무오차 생성! |
| **🎵 음악 (BGM)** | **⚠️ 조건부 가능** | Codex에 Suno/Udio 같은 신경망 작곡 도구는 없으나:<br/>① 이미 확보된 `Assets/FreeMediaVault/` (941파일, CC-BY 4.0 / CC0)를 **`ffmpeg` + `afconvert`로 심리스 루프·`-16 LUFS` 마스터링**<br/>② **Python 4채널 8/16-Bit 칩튠 신스(`numpy`/`wave`)**로 자체 저작권 100% 8-Bit OST 팩 직접 합성! |
| **🔊 효과음 (SFX)** | **✅ 강력 가능** | `Assets/FreeMediaVault/` CC0 원음 레이어링 + **Python 프로시저럴 DSP 신스** → macOS `afconvert -f caff -d ima4` 변환까지 Codex 단독 100% 자동화! |
| **🎬 영상 (Video)** | **✅(코드) / ⚠️(AI)** | ① **Sora AI 영상**: Codex 기본 내장 무료 도구는 아님(별도 Sora 웹/유료 API 또는 Dreamina MCP 필요).<br/>② **코드 기반 60fps 정수 픽셀 영상 (✅ Codex 단독 ₩0 · 최강 추천!)**: `Pillow + ffmpeg` 또는 HTML5 Canvas/Playwright로 **App Store 규격 프리뷰 영상(`886×1920`, `1600×1200`)·타이틀 루프·SNS 티저**를 도트 무손실 60fps로 완벽 제작! *(App Store 심사도 실제 게임 화면 비중을 요구하므로 코드 합성 영상이 훨씬 유리)* |

---

## 2. 공통 격리 & 품질 규칙 (4개 프롬프트 공통)
1. **원본 절대 보호**: 기존 `Packages/BOKKIKit/*`, `docs/*`, `ATTRIBUTIONS.md`를 직접 덮어쓰지 않고, 모든 신규 산출물은 **`Assets/GeneratedStaging/{images|music|sfx|video}/`** 아래에만 저장합니다.
2. **자동 매니페스트 출력**: 각 작업 완료 시 해당 폴더에 `MANIFEST.json`(파일명, 규격, 바이트, SHA-256, 출처/라이선스, 제작 방식)을 함께 생성합니다.
3. **IP 클린 & 2개 언어 전용**: `BOKKI Train`, `괴도 K / Phantom K`, `순찰대 / Patrol`, `암행 패스 / Shadow Pass`, `급행 2연속 / Express 2X`, `운행 기록표 / Transit Log`만 사용 (`Scotland Yard`, `Ravensburger`, `Mr. X`, `괴도 X`, `블랙티켓`, `더블무브`, `트래블 로그`, `보비` 전면 금지). 텍스트 포함 에셋은 **한국어(`ko`) · 영어(`en`) 2종**만 제작.
4. **32색 팔레트 잠금**: 모든 인게임 픽셀 이미지는 `asset-prompts/palette-lock.json` 32색(`#0B0F1A` 아웃라인, Nearest-Neighbor) 준수.

---

## 3. 분야별 독립 실행 프롬프트 (하나씩 별도 Codex 세션에 투입 가능!)
1. **[01-PROMPT-IMAGE-ASSETS.md](./01-PROMPT-IMAGE-ASSETS.md)** — 앱 아이콘 · 스토어 키아트 · 부산/서울/광주/대전 랜드마크 · 테마 스킨 · 고해상도 보스 초상화 · 느와르 신문 프레임
2. **[02-PROMPT-MUSIC-BGM-ASSETS.md](./02-PROMPT-MUSIC-BGM-ASSETS.md)** — Noir Jazz 심리스 마스터링 + 100% 자체 저작권 8/16-Bit 칩튠 추격 OST 팩 6곡 합성
3. **[03-PROMPT-SFX-ASSETS.md](./03-PROMPT-SFX-ASSETS.md)** — Apple Watch 심박/Crown · 1.35초 스쳐지나감 · 400ms 커튼 · 막차/이중괴도 · 멀티 AI 무전 등 확장 SFX 24종 제작
4. **[04-PROMPT-VIDEO-ASSETS.md](./04-PROMPT-VIDEO-ASSETS.md)** — App Store iPhone/iPad 프리뷰(KO/EN) · 타이틀 심야 빗방울 루프 · 사건 0호 인트로 · 15초 SNS 바이럴 티저 + 선택형 Sora/Dreamina 시네마틱 프롬프트
