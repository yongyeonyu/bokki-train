# 《BOKKI Train》 16-Bit Pixel Noir 에셋 프롬프트 라이브러리 (`asset-prompts/`)

이 폴더는 《BOKKI Train》의 모든 그래픽 에셋(대구·부산·서울·광주·대전 랜드마크, 캐릭터 말, 12인 보스 초상화, 코스메틱 스킨, 도장·티켓·UI)을 **언제, 어떤 AI 도구(Gemini Image / Midjourney / ComfyUI / Aseprite)나 아티스트가 작업하더라도 100% 동일한 16-Bit Pixel Noir 스타일로 일관되게 생성**하기 위한 공식 프롬프트 정본입니다.

---

## 폴더 구성

| 파일 | 용도 |
|---|---|
| **[palette-lock.json](./palette-lock.json)** | 32색 마스터 팔레트 + 4종 LUT Hex 코드 + 에셋별 정확 픽셀 규격 (스크립트/양자화 공용) |
| **[00-MASTER-STYLE-LOCK.md](./00-MASTER-STYLE-LOCK.md)** | 모든 생성에 **항상 맨 앞에 붙이는 절대 스타일 앵커(Positive + Negative 프롬프트)** |
| **[01-station-badges-and-ui.md](./01-station-badges-and-ui.md)** | 정거장 3분할 배지(`24×24`) · 티켓/스케치패드(`16×16`) · 공식 도장(`64×32`) · 9-Slice 패널 |
| **[02-pawns-and-cosmetics.md](./02-pawns-and-cosmetics.md)** | 형사/보비/괴도 X 보드 말(`24×32`) · 코스메틱 스킨 3종(조선 포도청·1983 레트로·네온 사이버) |
| **[03-portraits-and-12-bosses.md](./03-portraits-and-12-bosses.md)** | 수사국장 김 반장(3표정) · 괴도 X · 전국 12인 개성 보스 초상화(`48×48`) |
| **[04-city-landmarks-and-maps.md](./04-city-landmarks-and-maps.md)** | 전국 5대 도시 랜드마크(`32×32`) & Bayer 4×4 디더링 도시 지형 타일(`512×512`) |

---

## 표준 에셋 생성 워크플로우 (AI 생성 → 게임 번들 반영)

1. **프롬프트 조합**: `[00-MASTER-STYLE-LOCK.md의 MASTER PREFIX]` + `[카테고리별 개별 에셋 프롬프트]` + `[MASTER NEGATIVE]` 순서로 입력합니다.
2. **정수 픽셀화 (Post-Processing)**:
   - 생성된 고해상도 AI 이미지를 목표 셀 크기(`16×16`, `24×24`, `24×32`, `32×32`, `48×48`, `64×32`)로 **Nearest-Neighbor(`Image.Resampling.NEAREST`)** 다운스케일합니다.
   - `palette-lock.json`의 32색 팔레트로 **색상 양자화(Quantize, dithering off 또는 Bayer 4×4)** 후 배경을 완전 투명(`#00000000`) 처리하고 외곽에 **1px `#0B0F1A` 다크 아웃라인**을 보장합니다.
3. **코드 수정 0줄 교체**:
   - `Packages/BOKKIKit/Sources/BOKKIPixelRenderer/Resources/Assets/` 경로의 동일 파일명·셀 규격 PNG를 덮어쓰면 `BOKKIPixelRenderer`와 [pixel-asset-showcase.html](../preview/pixel-asset-showcase.html)에 즉시 반영됩니다.
   - 프로그래매틱 베이스 재생성은 `python3 Tools/build-pixel-assets.py`로 언제든 재현할 수 있습니다.
