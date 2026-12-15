# 03. 수사국장 · 주역 · 전국 12인 보스 초상화 프롬프트 (`48×48` px)

> 규격: `48×48` px 정사각형 초상화 카드, 배경 `#1A2234` + 대각선 빗줄기 2~3개(`#232E45`), 외곽 1px 프레임(`#3E4F70` + 내부 `#0B0F1A`), 흉상(어깨+트렌치코트+얼굴) 구도 통일.

---

## A. 핵심 6종 초상화 시트 (`portraits_sheet.png` · 6열 × 1행 = `288×48` px)

```text
[MASTER POSITIVE PREFIX]
48x48 pixel art character portrait sheet, 6 portraits side by side in dark noir rainy backdrop (#1A2234 with subtle diagonal rain lines #232E45), Papers Please / Into the Breach dialogue portrait framing (head and trench-coat shoulders, 1px dark inner border):
1) Veteran Korean Police Chief Coach "Kim Banjang" (Neutral): silver-streaked short hair, thick gray mustache, tired sharp eyes, charcoal coat, red tie.
2) Chief Coach (Impressed "!!"): same character with sparkling gold eyes (#FACC15), raised brow, tiny cyan "!!" pixel icon in top-right corner.
3) Chief Coach (Shocked "??"): same character with wide white startled eyes, open mouth, tiny crimson "??" pixel icon in top-right corner.
4) Mr. X (Master Phantom): face totally obscured in pitch-black shadow (#0B0F1A) under a dark fedora with violet ribbon (#C084FC), stark white rectangular gleaming glasses.
5) Detective Commander (Player Avatar): focused investigator in cyan fedora (#06B6D4) and navy trench coat, stoic expression.
6) Daegu Boss "Sincheon Ghost": hooded shadow fugitive in deep river-navy fedora with electric cyan band (#38BDF8) and glowing cyan eyes.
```

---

## B. 전국 12인 개성 보스 AI 도감 개별 프롬프트 (`48×48` px)

모든 보스는 아래 공통 프레임에 **개별 캐릭터 묘사**만 교체해 생성합니다.

```text
[MASTER POSITIVE PREFIX]
Single 48x48 pixel art noir villain dossier mugshot portrait, rainy dark slate background (#1A2234), 1px steel frame (#3E4F70), bust shot with mysterious shadowed lighting:
<아래 보스 1~12 묘사 중 1개 삽입>
```

| # | 도시 | 보스명 (ELO) | 개별 캐릭터 묘사 (영문 프롬프트 삽입부) |
|---:|---|---|---|
| 1 | 대구 | **동성로 소매치기 민수** (850) | `Young cocky street pickpocket in backwards amber baseball cap (#F59E0B), zipped dark tracksuit collar, mischievous smirk.` |
| 2 | 대구 | **서문시장 그림자 상인** (1100) | `Mysterious night-market broker in worn olive-teal flat cap (#14B8A6), scarf pulled up over mouth, squinting shrewd eyes.` |
| 3 | 대구 | **수성못 안개 여인** (1350) | `Elegant femme fatale silhouette in wide-brimmed midnight hat with cyan veil (#38BDF8), high fur collar, enigmatic half-smile.` |
| 4 | 대구 | **신천대로의 유령** (1550) | `Shadowy riverfront fugitive in deep water-navy fedora with electric cyan ribbon (#38BDF8), twin glowing cyan lenses, rain-soaked trench coat.` |
| 5 | 부산 | **자갈치 야간 선장** (1450) | `Weathered harbor smuggler in dark rain slicker and sea captain cap, thick beard silhouette, amber pipe ember glow (#F59E0B).` |
| 6 | 부산 | **광안대교 해무 유령** (1700) | `Sleek nocturnal phantom in dark maritime trench coat, reflective teal goggles (#5EEAD4) mirroring bridge lights, windblown collar.` |
| 7 | 부산 | **서면 환승 설계자** (1850) | `Cold tactical mastermind with sharp rimless glasses, crisp charcoal suit and crimson pocket square (#EF4444), holding tiny transit map corner.` |
| 8 | 서울 | **을지로 인쇄공 X** (1600) | `1983 retro underground forger in dark newsboy cap, ink-smudged chin, brass monocle (#FACC15), dark apron over collared shirt.` |
| 9 | 서울 | **한강 수상 유령** (1950) | `Stealthy river courier in matte-black waterproof hood, twin glowing ice-blue night optics (#38BDF8), high tactical collar.` |
| 10 | 서울 | **2호선 루프 교수** (2100) | `Aristocratic Moriarty-inspired strategist with silver slicked hair, emerald scarf (#22C55E), calculating narrowed eyes behind dark spectacles.` |
| 11 | 광주/대전 | **순환 트램의 시계공** (2200) | `Enigmatic timekeeper in dark bowler hat, glowing golden pocket-watch reflection (#FACC15) across shadowed face, dark velvet coat.` |
| 12 | 전국 | **괴도 X : 제로 (Grandmaster)** (2350) | `Ultimate iconic Mr. X phantom, pure pitch-black face under classic noir fedora with violet-gold band (#C084FC #FACC15), piercing stark white eyes, dramatic crimson collar rim light (#DC2626).` |
