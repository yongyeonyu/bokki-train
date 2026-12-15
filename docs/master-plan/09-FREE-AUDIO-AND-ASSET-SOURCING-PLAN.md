# 09. 무료 사운드(BGM·효과음) & 무료 픽셀 에셋·폰트 소싱 및 적용 마스터 계획

> **상위 문서**: [00-MASTER-PLAN.md](./00-MASTER-PLAN.md) · [05-STRATEGY-AND-ASSET-BIBLE.md](./05-STRATEGY-AND-ASSET-BIBLE.md) · [08-REAL-GIS-PIXEL-MAP-PIPELINE.md](./08-REAL-GIS-PIXEL-MAP-PIPELINE.md)  
> **목적**: Phase 1(`v1.0` 무료 출시)부터 Phase 4(`v3.0` 월 ₩1,100 온라인 패스)까지 **저작권 분쟁 0%·초기 제작비 ₩0**으로 상용 App Store 출시가 가능한 무료 BGM·효과음·16-Bit 픽셀 에셋·한글 픽셀 폰트를 엄선하고, **“에셋 플립(Asset Flip)” 이질감 없이** 《BOKKI Train》의 16-Bit Pixel Noir 정체성으로 통합하는 기술·법무 실행 계획을 확정합니다.

---

## 1. 상용 법무 원칙 & 절대 금지(Blacklist) 기준

상용 iOS 유료 앱·IAP·구독(Phase 2~4)으로 진화할 예정이므로, **Phase 1 무료 버전일 때도 반드시 100% 상용 허가 라이선스**만 채택합니다.

| 라이선스 등급 | 채택 정책 | 필수 의무 사항 | 대표 출처 |
|---|---|---|---|
| **CC0 1.0 / Public Domain** | **최우선 채택 (1순위)** | 출처 표기 법적 의무 없음 *(권장: `ATTRIBUTIONS.md` 기록)* | Kenney.nl, Juhani Junkala, Freesound(CC0 필터), PtDesigns, Jetrel, 둥근모꼴 |
| **SIL OFL 1.1** | **폰트 1순위 채택** | 폰트 파일 단독 재판매 금지, 설정 화면에 저작권 + OFL 원문 표기 | Galmuri(`Galmuri11`/`9`), Neo둥근모(`NeoDunggeunmo`) |
| **CC-BY 3.0 / 4.0** | **2순위 채택 (BGM 핵심)** | 앱 내 `오픈소스/에셋 라이선스` 화면 + `ATTRIBUTIONS.md`에 저작자·곡명·라이선스 링크 명시 | Kevin MacLeod(Incompetech), Patrick de Arteaga |
| **CC-BY-NC / Personal Only** | **❌ 절대 금지** | 비상용 전용 — 유료 앱·IAP·구독 전환 시 저작권 침해 | **BBC Sound Effects Library** (개인·교육·연구 전용, 상용 불가!), 비상용 SoundCloud/itch.io 팩 |
| **출처 불명 재업로드** | **❌ 절대 금지** | YouTube/TikTok/Pixabay 2차 업로드는 원저작자 Content ID 분쟁 위험 | 미검증 무료 음원 사이트, 상업 게임 리핑(Ripping) |

> [!WARNING]
> **BBC Sound Effects Library 주의**: BBC 사운드 라이브러리는 RemArc 라이선스상 **개인·교육·연구 목적 전용**이며 상업용 게임/앱 사용이 명시적으로 금지됩니다. 무료 효과가 풍부해 보이지만 《BOKKI Train》에는 절대 사용하지 않습니다.

---

## 2. 무료 상용 가능 사운드(BGM · 앰비언스 · SFX) 소싱 카탈로그

### 2.1 BGM & 앰비언스 큐레이션 (Midnight Rain Pixel Noir 톤)

| 용도 (Scene / State) | 추천 무료 곡 / 팩 | 제작자 / 출처 | 라이선스 | 선정 이유 및 《BOKKI Train》 연출 |
|---|---|---|---|---|
| **메인 추격 BGM (일반 턴)** | ***Covert Affair*** | Kevin MacLeod (`incompetech.com`) | **CC-BY 3.0/4.0** | 절제된 업라이트 베이스 + 브러시 심벌즈. 1983 보드게임의 치밀한 두뇌 추리 집중력을 해치지 않는 정통 첩보·탐정 재즈 |
| **타이틀 / 복기 / 마인드 랩** | ***Night on the Docks (Piano / Sax)*** | Kevin MacLeod (`incompetech.com`) | **CC-BY 3.0/4.0** | 심야 부두·안개 감성의 느와르 피아노·색소폰. *Midnight Rain* 32색 팔레트와 완벽히 일치 |
| **긴장감 / 노출 턴 레이어** | ***Spy Glass*** 또는 다크 스텔스 루프 | Kevin MacLeod / OpenGameArt (`CC0`) | **CC-BY / CC0** | 노출 턴(`3·8·13·18·24`) 및 최종 5턴(`Slot 20~24`) 진입 시 크로스페이드되는 서스펜스 레이어 |
| **데일리 퍼즐 / Chase Rush / 8-Bit 테마** | ***4 Chiptune Loops*** (SubspaceAudio) | Juhani Junkala (`opengameart.org`) | **CC0 1.0** | 경쾌하고 날카로운 8/16-Bit 칩튠 루프. 3분 타임어택 `Chase Rush` 및 레트로 모드에 최적 |
| **상시 배경 앰비언스 (Stem A)** | *City Night Rain Loop* (`Seamless`) | Freesound.org (**CC0 필터** 필수) | **CC0 1.0** | 빗방울 파티클 셰이더(`SKShader`)와 동기화되는 -18 dBFS 심야 빗소리 침대 |
| **보조 긴장/추리 트랙** | *Detective / Suspense Free Tracks* | Patrick de Arteaga (`patrickdearteaga.com`) | **상용 무료 (출처 표기)** | 도시별(부산 해안·서울 야경) 분위기에 맞춰 로테이션 가능한 무료 스텔스 BGM 풀 |

> **저작권 표기 표준 문구 (Kevin MacLeod 사용 시 `ATTRIBUTIONS.md` & 앱 내 설정 필수 기재)**:
> `"Covert Affair", "Night on the Docks - Piano" by Kevin MacLeod (incompetech.com) — Licensed under Creative Commons: By Attribution 4.0 License (http://creativecommons.org/licenses/by/4.0/)`

---

### 2.2 18대 핵심 게임 이벤트 SFX 매핑표 + `CoreHaptics` 페어링

모든 효과음은 **100% CC0** 출처(**Kenney.nl 4대 오디오 팩** + **Juhani Junkala 512 SFX** + **Freesound CC0**)만으로 완벽 구성해, Phase 1~4 내내 저작권 부담을 0으로 유지합니다.

| # | 게임 이벤트 | 사운드 성격 (Noir + Tactile Boardgame) | 무료 CC0 추천 출처 / 팩 | `CoreHaptics` 페어링 |
|---:|---|---|---|---|
| 1 | **택시 이동 (`🚕`)** | 짧은 타이어 마찰 + 보드 폰 착지 톡 소리 | Kenney `Impact Sounds` (`footstep_wood` / `impactGeneric`) | 가벼운 단발 탭 (`0.35`) |
| 2 | **버스 이동 (`🚌`)** | 묵직한 에어 브레이크 쉬익 + 카드 슬라이드 | Kenney `RPG Audio` (`bookFlip`) + Freesound CC0 (`air brake short`) | 중간 둔탁 펄스 (`0.55`) |
| 3 | **지하철 이동 (`🚇`)** | 대구/한국 도시철도 풍 짧은 차임 2음 + 레일 통과음 | Freesound CC0 (`metro chime` / `train pass short`) | 연속 2단 리듬 진동 |
| 4 | **블랙 티켓 사용 (`🖤`)** | 정적 끊김 + 낮은 서브베이스 우웅(미스터리 은신) | Juhani Junkala `512 SFX` (`sfx_sounds_negative` 저피치) | 깊은 저주파 럼블 (`0.75`) |
| 5 | **더블 무브 (`2x`) 발동** | 시계 태엽 2연타 + 심장 조임 스팅어 | Kenney `Digital Audio` (`twoTone2`) + `Impact` | 빠른 2연타 강진동 (`0.85`) |
| 6 | **노출 턴 (`3·8·13·18·24`) 목격** | 16-Bit 레이다 핑 + 셔터음 + 짧은 느와르 브라스 | Freesound CC0 (`camera shutter`) + Junkala (`sfx_alarm`) | 붉은 핑 동기화 3회 펄스 |
| 7 | **1-Hop 초근접 / 심박수** | 낮고 느린 심장 박동(`두근... 두근...`) | Freesound CC0 (`heartbeat slow loop`) | 미세 심박 햅틱 동기화 |
| 8 | **아슬아슬 스쳐감 (`Near-Miss`)** | 바람 스치는 `Whoosh` + 긴장 현악 피치카토 | Kenney `Impact` / Freesound CC0 (`whoosh subtle`) | 부드러운 스윕 햅틱 |
| 9 | **검거 성공 (`ARRESTED`)** | 묵직한 고무도장 쾅! + 승리의 느와르 코드 | Freesound CC0 (`rubber stamp slam`) + Junkala (`fanfare`) | 강한 도장 임팩트 (`1.0`) |
| 10 | **괴도 X 탈출 (`ESCAPED`)** | 빗속 발소리 멀어짐 + 어두운 재즈 단조 종지 | Freesound CC0 (`footsteps rain fade`) + `stamp` | 길게 사그라드는 진동 |
| 11 | **티켓 괴도 X 귀속** | 종이 티켓 찰싹 넘김 소리 (보존 법칙 체감) | Kenney `RPG Audio` (`handleSmallLeather` / `cloth`) | 미세 클릭 (`0.25`) |
| 12 | **형사 스케치패드(후보 마킹)** | 연필 사각거림 / 핀 꽂기 | Kenney `Interface Sounds` (`tick_001` / `drop_002`) | 정밀 틱 (`0.20`) |
| 13 | **마인드 랩 F1 채점 (높음)** | 타자기 딩! + 맑은 차임 | Kenney `Interface Sounds` (`confirmation_002`) | 경쾌한 더블 탭 |
| 14 | **복기 명수 (`!!`) 스팅어** | 16-Bit 크리스탈 상승 화음 | Juhani Junkala `512 SFX` (`sfx_coin_cluster`) | 상승 햅틱 패턴 |
| 15 | **복기 블런더 (`??`) 스팅어** | 낮은 목관/둔탁한 미스음 | Kenney `Interface Sounds` (`error_006`) | 짧은 경고 버즈 |
| 16 | **UI 버튼 / 역 선택 / 줌 스냅** | 맑고 절제된 기계식 클릭 | Kenney `Interface Sounds` (`click_002`, `select_004`) | 초경량 선택 피드백 |
| 17 | **Travel Log 드로어 / 커튼 전환** | 묵직한 종이 파일/가죽 수첩 여닫힘 | Kenney `RPG Audio` (`bookOpen`, `bookClose`) | 미세 슬라이드 진동 |
| 18 | **Chase Rush 콤보 / 10초 카운트** | 피치가 1반음씩 올라가는 타자기 틱 | Kenney `Digital Audio` (`pepSound` 피치 시프트) | 1초 단위 리듬 탭 |

---

### 2.3 iOS 적응형 3-Stem 오디오 아키텍처 (`BOKKIAudioEngine`)

단순 `AVAudioPlayer` 단곡 반복 대신 Apple 네이티브 **`AVAudioEngine` + `AVAudioPlayerNode` 3-Stem 믹싱**으로 별도 서드파티 SDK(FMOD/Wwise, +10~20MB) 없이 **0 MB 추가 바이너리**로 콘솔급 추리 긴장감을 구현합니다.

```mermaid
flowchart LR
    subgraph Stems["AVAudioEngine 3-Stem 동적 믹서 (0 MB 서드파티)"]
        A["Stem A: 심야 빗소리 루프<br/>(-18 dBFS 상시)"]
        B["Stem B: Noir 재즈 베이스/피아노<br/>(기본 -10 dBFS)"]
        C["Stem C: 텐션/심박 레이어<br/>(평시 -∞ → 노출/위협 시 600ms 페이드인)"]
        S["SFX Pool (8채널 동시 재생)<br/>IMA4 .caf 즉시 디코딩"]
    end
    A --> MIX["MainMixerNode"]
    B --> MIX
    C --> MIX
    S --> MIX
    MIX --> EQ["AVAudioUnitEQ<br/>(커튼 전환·일시정지 시 LPF 800Hz 머플링)"]
    EQ --> OUT["iOS Audio Output<br/>(AVAudioSession.Category.ambient)"]
```

#### 핵심 구현 규칙 5가지
1. **지하철 출퇴근 친화 오디오 세션 (`AVAudioSession.Category.ambient`)**:
   - 유저가 지하철에서 **Spotify / Apple Music을 들으며** 데일리 퍼즐이나 1판을 플레이할 때, 외부 음악을 강제로 끊지 않습니다.
   - 앱 설정에서 `BGM / 빗소리 / SFX / 햅틱`을 **4개 독립 슬라이더**로 분리하여, *"내 음악 + 게임 SFX만 켜기"* 조합을 원탭 지원하며 iPhone 측면 무음 스위치를 100% 존중합니다.
2. **상태 기반 동적 오디오 전환 (Zero-CPU Cost)**:
   - **일반 비공개 턴**: `Stem A(비)` + `Stem B(Covert Affair)`
   - **노출 턴 (`3·8·13·18·24`) / 괴도 X 1-Hop 근접 / 최종 5턴 (`Slot 20~24`)**: `Stem C(텐션/심박)` 600ms 크로스페이드 인 + `LUT Crimson/Final` 셰이더와 동기화
   - **패스앤플레이 바이저 커튼 / 설정 모달**: `AVAudioUnitEQ` 로우패스 필터(`800Hz`)를 250ms로 걸어 수첩 덮는 먹먹한 공간감 연출
3. **앱 용량 예산 (`< 4.5 MB` 엄수 — 전체 앱 `< 35 MB` 목표 보호)**:

| 오디오 분류 | 인코딩 포맷 | 비트레이트 / 샘플레이트 | 파일 수량 | 예상 용량 |
|---|---|---|---:|---:|
| BGM 루프 (`Stem B/C`) | **AAC-LC `.m4a`** (Seamless Loop) | 96~112 kbps, 44.1kHz Stereo | 4곡 (각 60~90초) | **2.6 MB** |
| 심야 빗소리 (`Stem A`) | **AAC-LC `.m4a`** | 64 kbps, 44.1kHz Mono/Stereo | 1루프 (30초) | **0.25 MB** |
| 핵심 SFX 18종 + 변형 | **IMA4 `.caf`** (`afconvert -f caff -d ima4`) | 22.05 / 44.1kHz Mono | 24개 (0.1~1.5초) | **1.1 MB** |
| APNs 푸시 전용 알림음 | **IMA4 `.caf`** (30초 이하 제한 준수) | 22.05kHz Mono | 2개 (턴 알림/목격) | **0.15 MB** |
| **총계** | **Apple 네이티브 하드웨어 디코딩** | — | **31파일** | **≈ 4.1 MB** |

4. **macOS 기본 도구(`afconvert`) 자동 변환 파이프라인**:
   ```bash
   # SFX 원본(.wav) → iOS 초경량 무지연 IMA4 .caf 변환 + -1 dB 노멀라이즈
   afconvert -f caff -d ima4 -c 1 raw_sfx/stamp_slam.wav Resources/Audio/sfx_stamp_slam.caf
   # BGM 원본(.wav/.flac) → AAC-LC .m4a (112kbps) 변환
   afconvert -f m4af -d aac -b 112000 raw_bgm/covert_affair.wav Resources/Audio/bgm_noir_chase.m4a
   ```
5. **Phase 3 (`v2.0` IAP) 오디오 수익화 연계**:
   - Phase 1(`v1.0` 무료)에는 위 무료 CC0/CC-BY **Midnight Rain Noir 풀 사운드 패키지**를 완전 무료 탑재합니다.
   - Phase 3(`v2.0` IAP)에서 **`8-Bit 칩튠 추격 OST 팩 (₩1,500)`**을 코스메틱 상품으로 출시하여, Juhani Junkala CC0 베이스 + 오리지널/외주 8-Bit 레트로 신스 트랙 및 전용 레트로 효과음 세트로 확장합니다.

---

## 3. 무료 상용 가능 픽셀 에셋 & 한글 픽셀 폰트 소싱 전략

### 3.1 한글 픽셀 폰트 (iOS 번들 임베딩 100% 상용 합법 — 최우선 적용!)

16-Bit Pixel Noir 게임에서 **한글 도트 폰트**는 그래픽 전체 완성도의 40%를 결정합니다. 시스템 폰트(Apple SD 산돌고딕)를 도트 맵 위에 얹으면 즉시 이질감이 생기므로, 검증된 **SIL OFL 1.1** 무료 한글 픽셀 폰트 2종을 번들에 포함합니다.

| 폰트명 | 배포처 (공식) | 라이선스 | 권장 사용처 (`BOKKIApp` & `SpriteKit`) | 용량 (`WOFF2`/`TTF`) |
|---|---|---|---|---|
| **`Galmuri11` / `Galmuri9`** | `github.com/quiple/galmuri` | **SIL OFL 1.1** (상용 앱 임베딩 완전 무료) | **지도 역 이름표(11px)**, HUD 수치, 24슬롯 Travel Log 번호/약어, 툴팁 *(닌텐도 DS 감성의 극강 가독성)* | 약 450 KB (서브셋 시 220 KB) |
| **`Neo둥근모` (`NeoDunggeunmo`)** | `github.com/neodgm/neodgm` | **SIL OFL 1.1** (상용 앱 임베딩 완전 무료) | **메인 타이틀, 챕터 헤더, 김 반장/보스 대사창, 도장(`검거 완료`/`탈출 성공`)** *(16px 정통 도트)* | 약 520 KB |
| **`둥근모꼴` (`DungGeunMo`)** | 공개 도메인 배포본 | **Public Domain** | 라이선스 제약 0인 폴백 폰트 | 약 480 KB |

- **SpriteKit 정수 렌더링 팁**: `SKLabelNode`에 폰트 크기를 반드시 **폰트 설계 기준의 정수배(`Galmuri11` → `11pt / 22pt`, `Neo둥근모` → `16pt / 32pt`)**로 고정하고, 지도 역 라벨은 `SKTexture(image:)` 기반 비트맵 캐시(`.filteringMode = .nearest`)로 구워 Retina 번짐을 원천 차단합니다.
- **한/영 2개 언어 전용 폰트 일관성 (`ko` / `en` ONLY)**: 앱 지원 언어가 **한국어(`ko`)와 영어(`en`) 2개뿐**이므로 CJK 번체·간체·일본어·아랍어 확장 글리프가 전혀 필요 없습니다. `Galmuri11`과 `Neo둥근모` 모두 **한글(KS X 1001) + 영문 ASCII/Latin 픽셀 글리프**가 동일 픽셀 그리드로 내장되어 있어, `KO ↔ EN` 언어 전환 시에도 별도 영문 폰트를 섞을 필요 없이 100% 통일된 16-Bit 도트 미감을 유지합니다.

---

### 3.2 무료 16-Bit 픽셀 그래픽 에셋 팩 (CC0 엄선)

| 에셋 팩 | 제작자 / 플랫폼 | 라이선스 | 가져다 쓸 핵심 요소 | 《BOKKI Train》 적용 위치 |
|---|---|---|---|---|
| **1-Bit Pack** & **Pixel UI Pack** | **Kenney.nl** (`kenney.nl/assets`) | **CC0 1.0** | 9-Slice 버튼, 프레임, 체크박스, 스크롤바, 아이콘 1,000+종 | HUD 버튼, 설정 창, Travel Log 카드 프레임, 상태 아이콘 |
| **Boardgame Pack** | **Kenney.nl** (`kenney.nl/assets`) | **CC0 1.0** | 카드·토큰·주사위·배지 실루엣 베이스 | 티켓 카드 테두리, 솔로/캐주얼 전술 카드 아이콘 베이스 |
| **Free Pixel UI Pack** | **ArslanEren-Dev** (`itch.io`) | **CC0 1.0** | 픽셀 인벤토리 패널, 다이얼로그 박스, 배너 리본 | 김 반장 대사창, 사건 브리핑 카드, 마인드 랩 성적표 패널 |
| **Town Environments (196 Tiles)** | **PtDesigns** (`itch.io`) | **CC0 1.0** | 가로등, 벤치, 나무, 소형 건물, 도로 프롭 16×16 타일 | 대구/전국 실측 GIS 픽셀 지도의 도심 디테일 장식 프롭 |
| **16×16 Item Icons** | **Jetrel** (`opengameart.org`) | **CC0 1.0** | 돋보기, 열쇠, 시계, 서류봉투, 나침반, 램프 아이콘 | 데일리 퍼즐/업적 뱃지, 캐주얼 전술 아이템 4종 베이스 |

---

### 3.3 "에셋 플립(Asset Flip)" 방지 — 하이브리드 조달 경계표

무료 에셋을 무분별하게 섞어 쓰면 **화풍·픽셀 밀도(Mixels)·색감이 제각각**이 되어 저급한 인상을 줍니다. 따라서 아래처럼 **무료 채택 영역**과 **자체 파이프라인 제작 영역**을 명확히 분리합니다.

| 구분 | 전략 | 대상 에셋 | 이유 |
|---|---|---|---|
| **A. 무료 CC0/OFL 채택** | **가져와서 팔레트 통일** | 한글 픽셀 폰트(`Galmuri`, `Neo둥근모`), UI 9-Slice 크롬·버튼(`Kenney`, `ArslanEren`), 보조 아이콘(`Jetrel`), 기본 SFX/BGM(`Kenney`, `Junkala`, `Kevin MacLeod`, `Freesound CC0`) | 범용 UI·폰트·폴리 사운드에 시간 낭비하지 않고 검증된 품질 확보 |
| **B. 자체 파이프라인 제작 유지** | **우리 코드 & 프롬프트로 생성** | 실측 GIS 기반 한국 도시 픽셀 맵(`Tools/gis/bake-real-daegu-map.py`), 한국 고유 랜드마크(`83타워`, `반월당`, `광안대교`, `N서울타워`), 색각 안전 3분할 정거장 배지, 형사/괴도 X 폰, 김 반장 & 12인 보스 초상화(`asset-prompts/` + `Tools/build-pixel-assets.py`) | 무료 팩에는 한국 도시 지형·1983 보드게임 전용 3분할 배지·누아르 보스 화풍이 없으며, 이것이 앱의 핵심 시각 차별점 |

---

### 3.4 무료 픽셀 에셋 스타일 통일 자동화 파이프라인 (`Tools/quantize-free-assets.py` 규격)

외부에서 가져온 모든 CC0 무료 픽셀 이미지는 **절대 원본 PNG 그대로 앱에 넣지 않고**, 아래 4단계 Python 배치 스크립트(Pillow 기반)를 통과시켜 **`asset-prompts/palette-lock.json`의 32색 Midnight Rain 규격**으로 강제 통일합니다.

```mermaid
flowchart LR
    RAW["외부 CC0 원본 PNG<br/>(Kenney / Jetrel / PtDesigns)"] --> S1["1. Nearest-Neighbor 정규화<br/>(16×16 / 24×24 / 32×32 정수 그리드)"]
    S1 --> S2["2. 32색 팔레트 양자화<br/>(palette-lock.json CIELAB 최근접 매핑)"]
    S2 --> S3["3. 1px Noir 외곽선 보강<br/>(알파 경계 #0B0F1A 통일)"]
    S3 --> S4["4. SpriteKit .atlas 패킹<br/>+ 라이선스 출처 manifest 기록"]
```

- **규격 체크리스트 (CI 자동 실패 조건)**:
  1. 이미지 내 고유 색상 중 `palette-lock.json` 32색(+ 투명) 외 색상이 1픽셀이라도 남아 있으면 빌드 실패.
  2. 반투명 안티앨리어싱 픽셀(`0 < alpha < 255`)이 스프라이트 본체에 존재하면 경고/제거(그림자 전용 레이어만 허용).
  3. 텍스처 크기가 16px(또는 8px) 그리드 정수배가 아니면 자동 패딩 정규화.

---

## 4. 4단계 출시 로드맵(`v1.0` → `v3.0`)별 오디오·에셋 투입 계획

[06-FAN-VOICE-AND-PHASED-RELEASE.md](./06-FAN-VOICE-AND-PHASED-RELEASE.md)의 4단계 상용화 일정에 정확히 맞춰 비용 ₩0부터 점진적으로 업그레이드합니다.

| 출시 단계 | 오디오 적용 범위 | 무료 에셋 / 폰트 / 자체 에셋 적용 범위 | 예상 제작비 |
|---|---|---|---:|
| **Phase 1 (`v1.0` 무료)** | `BOKKIAudioEngine` 기초(BGM 2곡 *Covert Affair*/*Night on the Docks* + 빗소리 루프 + 핵심 18 SFX CC0 + `AVAudioSession.ambient` + `CoreHaptics`) | **`Galmuri11` + `Neo둥근모`** 한글 폰트 적용 + Kenney CC0 UI 9-Slice(32색 양자화) + 대구 실측 GIS 픽셀 맵(`daegu_real_gis`) + 자체 3분할 배지·폰·김 반장 초상화 | **₩0** |
| **Phase 2 (`v1.5` 유료 앱)** | **적응형 3-Stem 텐션 믹싱** 완전 가동(노출 턴/1-Hop 심박/Slot 20~24 크로스페이드) + 복기 `!!`/`??` 스팅어 + LPF 커튼 머플링 | 대구 100노드 풀 랜드마크(83타워·반월당·수성못·동대구역) + PtDesigns CC0 도시 장식 프롭(양자화) + 12인 보스 초상화 풀세트 | **₩0** |
| **Phase 3 (`v2.0` IAP)** | 무료 Noir OST 유지 + **유료 코스메틱 `8-Bit 칩튠 추격 OST 팩 (₩1,500)`** 출시(Junkala CC0 기반 + 추가 칩튠) + 도시별 앰비언스(부산 파도/갈매기, 서울 한강 야경 CC0) | 부산(128)·서울(72/199) 실측 GIS 맵 팩 + Jetrel CC0 기반 전술 아이템 아이콘(32색 양자화) + 조선 포도청/네온 사이버 LUT 스킨 | **₩0** *(또는 외주 칩튠 소액 옵션)* |
| **Phase 4 (`v3.0` 월 ₩1,100 구독)** | **APNs 커스텀 푸시 알림음(`.caf` 2종)** + **Chase Rush 콤보 피치 업 오디오** + 온라인 매치 찾음/상대방 턴 종료 알림음 | 시즌별 월간 사건 파일 테마 UI 배너 + 주간 리그 티어 픽셀 트로피 아이콘(Kenney 베이스 + 자체 커스텀) | **₩0** |

---

## 5. App Store 심사 전 라이선스 컴플라이언스 실행 체크리스트

출시 직전(Phase 1 포함) 아래 5개 항목을 저장소 내에 반드시 증빙 보관합니다.

1. **`Resources/Licenses/` 증빙 보관함 생성**:
   - 다운로드한 모든 CC0 / CC-BY / SIL OFL 1.1 원본 페이지 PDF(또는 URL·다운로드 일자·라이선스 파일 `LICENSE.txt`)를 파일명과 1:1 매핑하여 보관.
2. **`ATTRIBUTIONS.md` 동기화**:
   - 지도 데이터(OSM ODbL 1.0, KRIC, Copernicus DEM, KOSTAT/공공누리 1유형) + 오디오(Kevin MacLeod CC-BY, Kenney CC0, Juhani Junkala CC0, Freesound CC0 트랙별 ID) + 폰트(Galmuri SIL OFL 1.1, Neo둥근모 SIL OFL 1.1) + 픽셀 에셋 출처를 최신화.
3. **앱 내 `설정 > 라이선스 및 출처 (Credits)` 화면 자동 바인딩**:
   - `ATTRIBUTIONS.md`와 동일한 데이터를 SwiftUI `CreditsView`에 노출하여 CC-BY 및 SIL OFL 1.1의 앱 내 고지 의무를 100% 충족.
4. **Freesound.org 필터 재검증**:
   - Freesound에서 다운로드한 모든 개별 파일 URL을 열어 라이선스가 **`Creative Commons 0`**(또는 표기 완료된 `Attribution 4.0`)인지 최종 재확인 (`Attribution NonCommercial` 파일 혼입 시 즉시 교체).
5. **앱 바이너리 용량 확인**:
   - 최종 `.ipa` 내 `Audio/` `< 4.5 MB`, `Fonts/` `< 1.2 MB`, `Maps/Daegu/` `< 3.2 MB`, 전체 앱 `< 35 MB` 통과 확인.
