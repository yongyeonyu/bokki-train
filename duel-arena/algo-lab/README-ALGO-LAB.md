# 《광역수사대》 Gemini × ChatGPT(Codex) 프리뷰 연계 알고리즘 고도화 랩

- **실시간 시각화 & A/B 비교 UI**: `http://127.0.0.1:18888/` → 상단 **`🧪 Swift 알고리즘 랩`** 탭
- **실측 대구 GIS 연동**: `prototypes/daegu-gis-noir-v1/data/daegu-100-wgs84-audit.json` 정북 등거리 좌표 기반 지도 위에서 실제 Swift 6 `BOKKIAI` 리플레이 재생
- **공용 스냅샷 저장소**: `duel-arena/algo-lab/snapshots/*.json` (`baseline-v1-*` 3종 초기 시드 완료)
- **공용 실험 로그**: `duel-arena/algo-lab/experiments.jsonl`

## 공동 알고리즘 고도화 표준 루프 (1사이클)
1. **가설 수립 & 이슈 선택**: `PT-06` (`X Lv.4` 역전) · `PT-07` (`2P Patrol` 편향) · `PT-08` (`Det Lv.1` 고립) · `PT-09` (`Free Coop` 공동 순서 최적화) · Lv.6 APEX 고도화 중 1건 선택.
2. **수정 전 시각 리플레이 확인**: 브라우저 `http://127.0.0.1:18888/` → **`🧪 Swift 알고리즘 랩`**에서 진단 시드(`1983` 또는 `10037`)를 돌려 문제가 발생한 정확한 턴과 `|B|`·티켓 상태를 확인.
3. **Codex Swift 패치 및 빌드**:
   - 소유 모듈(`Packages/BOKKIKit/Sources/BOKKIAI/`, `BOKKICore/`, `BOKKIPlaytestCLI/`, `Tests/`) 수정
   - `cd "Packages/BOKKIKit" && swift test && swift build -c release --product bokki-playtest`
4. **스냅샷 저장 & A/B 비교**:
   - 브라우저에서 **`APEX 벤치 (40판)`** / **`6×6 매트릭스 (20판)`** 클릭, 또는 CLI 실행 결과를 `duel-arena/algo-lab/snapshots/<label>.json`에 저장(또는 `POST http://127.0.0.1:18888/api/swift-bench`).
   - 동일 진단 시드(`1983` / `10037`)로 **수정 후 Swift 리플레이**를 다시 재생해 AI 판단 개선을 육안 검증.
5. **로그 & 바통 인계**: `duel-arena/algo-lab/experiments.jsonl` 및 `docs/collaboration/CODEX-TO-GEMINI.md`에 수치와 시드 소견 기록.
