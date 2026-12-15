# 《BOKKI Train》 유료결제(StoreKit 2) & Zero-Ads 수익화 고도화 설계서

> **확정 4단계(5밴드) 상용화 롤아웃 연동 ([11-PHASE-BY-PHASE-COMPLETE-SPEC.md](./11-PHASE-BY-PHASE-COMPLETE-SPEC.md) · [15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md](./15-APPLE-WATCH-AND-EXPERT-AUDIT-FIXES.md) 단일 기준)**:
> - **Stage 1 (`v1.0`, Build `1000–1999`)**: 완전 무료 출시 (Zero-Ads · IAP 0개 · 결제 UI 비노출 · Lv.1~6 APEX 로컬 AI 무료)
> - **Stage 2a (`v1.5`, Build `2000–2499`)**: 무료 + 인앱구매 (전국 5대 도시 · 스킨/8-Bit OST · 멀티 AI BYOK `₩3,300` & 크레딧 `₩1,500/₩5,500`, **소모성 전술 아이템 영구 폐지**)
> - **Stage 2b (`v1.6`, Build `2500–2999`)**: 무료 + Brain Lab 선출시 (`pack.brainlab ₩3,300` / 부산 보유자 업그레이드 `₩2,200`)
> - **Stage 3 (`v2.0`, Build `3000–3999`)**: **유료 앱 전환 (`₩4,400`)** — 대구+부산+Brain Lab+12보스 영구 포함 (Stage 1~2 적격 서포터 자동 무료 보호 · 가격 전환 경계 구제 원장 병행)
> - **Stage 4 (`v3.0`, Build `4000+`)**: 기본 앱 무료 복귀 + **월 ₩1,100 / 연 ₩9,900 온라인 패스** 구독 (Stage 3 유료 구매자 오프라인 영구 유지 + 서버 검증 90일 무료 패스; 적격 서포터 30일)

> **설계 원칙**:
> 1. **Zero-Ads (완전 무광고)**: 배너·전면·보상형 광고 SDK 0개.
> 2. **FairPlaySeal (0% Pay-to-Win · 소모성 전술 아이템 영구 폐지 `ISSUE-012`)**: 솔로·클래식·랭크 모든 모드에서 승률 영향 유료 소모품 0개!
> 3. **은행급 결제 무결성 & Apple 프라이버시 준수 (`ISSUE-009`, `ISSUE-028`)**: 영구 상품·관리형 AI 크레딧·구독 권한을 분리 원장으로 관리하며, `CONSUMPTION_REQUEST`는 **ATT와 분리된 목적별 명시적 사용자 동의가 있을 때만** 응답합니다.

---

## 1. 수익화 아키텍처 & FairPlaySeal 가드레일

### 1.1 무료 vs 월 ₩1,100 온라인 패스 권한 매트릭스 (`FairPlaySeal` — 소모성 전술 아이템 0%)
| 게임 모드 / 기능 | 무료 유저 (Zero-Ads) | **BOKKI 온라인 패스 (월 ₩1,100 / 연 ₩9,900)** | P2W 전술 아이템 |
|---|---|---|:---:|
| **솔로 로컬 AI (`Lv.1~Lv.6 APEX`)** | 대구 100역 영구 무료 · 타 도시는 단품 영구 구매 가능 | **구독 중 전국 모든 출시 도시 맵 올-언락** *(영구 소유와 분리 관리)* | ❌ **영구 폐지** |
| **Brain Lab & 12보스 & 복기** | `pack.brainlab` 단품 영구 소유 또는 Stage 3 유료 포함 | **구독 중 Brain Lab·무제한 복기·월간 사건 파일 이용** | ❌ **영구 폐지** |
| **온라인 멀티플레이 (실시간·비동기·Mirror 랭크)** | ❌ 잠금 *(구독자 친선방 게스트 초대 월 3회 체험)* | **✅ 무제한 (1v1 랭크 · 독립시드 Mirror · 비동기 24h · 주간 30인 리그 · 데일리 아레나)** | ❌ **0% P2W** |
| **멀티 AI 아레나 (BYOK / 관리형 크레딧)** | 최초 4크레딧 무료 체험(Pro 1석 가능) + 심사/체험용 무키 데모 | **BYOK 커넥터 무제한 + 월 Flash 전용 10크레딧** *(유상 크레딧은 무기한 이월)* | ❌ **랭크 차단** |
| **16-Bit 코스메틱 스킨/OST** | 별도 구매 시 영구 소장 (전 모드 적용) | 별도 구매 시 영구 소장 (전 모드 적용) | — |

---

## 2. StoreKit 2 초저가 상품 카탈로그 & 가격 계층 설계

> **초저가 박리다매 + 바이럴 전략**: Apple App Store 최저 정규 가격 티어(**₩1,100 / \$0.99**)를 구독 앵커로 채택해 *"광고 0개 · 전국 도시 온라인 + 체스급 두뇌 복기가 한 달 천 백 원"*이라는 압도적 가성비를 구축합니다. 이를 통해 **구독 전환율 3~5배 상승**과 **초기 온라인 매칭 풀(유동성) 확보**를 동시에 달성합니다.

모든 SKU는 `com.bokkitrain.*` 네임스페이스를 사용하며, App Store Connect 최저 가격 티어(KRW 기준, 글로벌 USD 자동 환산)를 따릅니다.

### 2.1 핵심 주력: BOKKI 온라인 패스 (`Auto-Renewable Subscription` — 온라인 전용 + 올인원)
| Product ID | 상품명 | 가격 (KRW / USD) | 무료 체험 | 실수령 (Apple 15% 기준) |
|---|---|---:|---:|---:|
| `com.bokkitrain.sub.online.monthly` | **BOKKI 온라인 패스 (월간)** | **₩1,100 / 월** (\$0.99) | **신규 7일 무료 체험** | **₩935 / 월** |
| `com.bokkitrain.sub.online.yearly` | **BOKKI 온라인 패스 (연간)** | **₩9,900 / 년** (\$7.99 · 25% 할인) | **신규 7일 무료 체험** | **₩8,415 / 년** |

- **포함 혜택 전체**:
  1. **온라인 멀티플레이 전 모드 무제한**: 실시간 1v1 지휘관 듀얼, Duplicate Mirror 2레그 랭크, 비동기 24시간 대전(APNs + Live Activity), 매일 21시 데일리 아레나, 친선방 생성(비구독 친구 월 3회 초대 가능).
  2. **전국 모든 출시 도시 맵 올-언락 (구독 기간 중)**: 대구·부산·서울72·수도권199·광주·대전 추가 결제 없이 즉시 플레이 → 이중 과금 피로감 0%.
  3. **고급 두뇌 분석 & 월간 콘텐츠 무제한**: 전 턴 엔트로피 그래프 & `!!`/`??` 복기, **`Retry My Blunder`** 무제한, **`Chase Rush` 무제한 + 1v1 실시간 `Chase Rush Battle`**, **주간 30인 디비전 리그**, **월간 사건 파일 캠페인(매월 1일 신규 4챕터)**, 12인 보스 AI 도감 전체, 데일리 퍼즐 아카이브, 리플레이 클라우드 무제한 보관.
- **단위 경제학 (왜 월 ₩1,100으로도 고수익인가)**:
  - Cloudflare Workers + DO + D1 + R2 서버 원가는 활성 유저 1인당 월 **약 ₩5~₩15** 수준.
  - 월 ₩1,100 구독자 1인당 순공헌이익은 **약 ₩920/월 (98.4% 마진)** → 구독자 1,000명 = 월 약 92만 원, 10,000명 = 월 약 920만 원의 안정적 MRR 확보.

### 2.2 오프라인 영구 소장용 도시 맵 팩 (`Non-Consumable` · 비구독 솔로 유저 선택지)
구독을 원치 않고 오프라인 AI 대전만 평생 소장하고 싶은 유저를 위한 초저가 일시불 옵션입니다.

| Product ID | 상품명 | 가격 (KRW / USD) | 구성 |
|---|---|---:|---|
| *(기본 무료)* | **대구 메트로 팩** | **무료** | 40노드 입문 + 100노드 정규 + 신천대로 회랑 (영구 무료) |
| `com.bokkitrain.city.busan` | **부산 메트로 팩** | **₩2,200** (\$1.49) | 128노드 · 1~4호선/동해선 · 광안대교 & 수영강 페리 |
| `com.bokkitrain.city.seoul72` | **서울 클래식 팩** | **₩2,200** (\$1.49) | 72노드 도심/강남/2호선 핵심 · 한강 수상택시 |
| `com.bokkitrain.city.seoul199` | **수도권 마스터 199** | **₩3,300** (\$2.49) | 199노드 원작 풀스케일 · 1~9호선+GTX-A+올림픽대로 |
| `com.bokkitrain.city.gwangju` | **광주 순환 팩** *(시즌 2)* | **₩1,500** (\$0.99) | 64노드 · 1호선+2호선 대순환 · 영산강 회랑 |
| `com.bokkitrain.city.daejeon` | **대전 트램 팩** *(시즌 2)* | **₩1,500** (\$0.99) | 64노드 · 1호선+2호선 수소트램 · 갑천 회랑 |
| `com.bokkitrain.pass.allkorea` | **올-코리아 영구 소장 패스** | **₩7,700** (\$5.99) | 오프라인 솔로용 모든 현재·미래 한국 도시 맵 영구 해금 *(단품 1개 이상 보유 시 업그레이드 SKU ₩5,500 노출)* |

### 2.3 16-Bit 픽셀 코스메틱 (`Non-Consumable` · 전 모드 사용 가능)
| Product ID | 테마 / 구성 | 가격 |
|---|---|---:|
| `com.bokkitrain.skin.joseon` | **조선 포도청 수사대** (포졸 형사 + 홍길동 괴도 + 한지 LUT) | ₩2,200 |
| `com.bokkitrain.skin.noir1983` | **1983 레트로 형사** (트렌치코트 + CRT 스캔라인) | ₩1,500 |
| `com.bokkitrain.skin.cyber` | **네온 사이버 메트로** (사이버펑크 도트 + 신스웨이브 LUT) | ₩2,200 |
| `com.bokkitrain.audio.chiptune` | **8-Bit 칩튠 추격 OST 팩** (도시별 5트랙 + 다이내믹 긴장감 레이어) | ₩1,500 |
| `com.bokkitrain.bundle.collectors` | **컬렉터즈 에디션 번들** (위 4종 통합 + 황금 수사관 도장) | ₩5,500 |

### 2.4 비경쟁 전술 아이템 (`Consumable` · 솔로/퍼즐/친선 전용, 랭크 원천 차단)
- **4종 전술 아이템**: `CCTV 스캐너`(현재 턴 후보역 절반 축소), `전파 탐지기`(괴도 X와 최단 홉 거리 1회 측정), `긴급 KTX 패스`(형사 1명 추가 1칸 급파), `시간 되감기`(솔로/퍼즐 직전 1턴 무르기).
- **SKU**: `tactical.starter12` (계정당 1회 한정 12개, **₩1,100**, 서버 구매 이력 체크), `tactical.pack10` (**₩1,500**), `tactical.crate30` (**₩3,300**).

---

## 3. 은행급 StoreKit 2 + 서버 결제 아키텍처

### 3.1 핵심 보안 원칙: **`finish()` 보류 & 서버 멱등 검증 패턴**
소모품(`Consumable`)은 클라이언트에서 `transaction.finish()`를 먼저 호출해버리면, 서버 통신 도중 네트워크가 끊겼을 때 **돈은 결제됐는데 아이템은 영원히 증발**하는 치명적 장애가 발생합니다. 이를 원천 차단하는 7단계 시퀀스입니다.

```mermaid
sequenceDiagram
    autonumber
    participant App as BOKKIApp (StoreKit 2)
    participant Apple as Apple App Store
    participant API as CF Worker (/v1/iap/verify)
    participant D1 as D1 SQLite Ledger

    App->>Apple: product.purchase(options: [.appAccountToken(userUUID)])
    Apple-->>App: VerificationResult<Transaction> (jwsRepresentation)
    App->>App: 로컬 StoreKit 서명 1차 확인 (⚠️ 아직 finish() 호출 금지!)
    App->>API: POST /v1/iap/verify { jwsRepresentation, environment, deviceAttest }
    API->>API: 1) JWS x5c 인증서 체인 → Apple Root CA-G3 서명 검증
    API->>API: 2) bundleId, appAccountToken == auth.userId 일치 확인
    API->>D1: BEGIN IMMEDIATE TRANSACTION
    Note over D1: 3) INSERT OR IGNORE INTO iap_transactions(transaction_id UNIQUE)<br/>4) 이미 처리된 ID면 멱등 200 OK 반환 (이중 지급 0%)<br/>5) 신규면 entitlements 갱신 OR wallet_ledger 복식부기 CREDIT 적립
    D1-->>API: COMMIT OK + 최신 Entitlements / Wallet 스냅샷
    API-->>App: 200 OK { verified: true, entitlements, walletBalance }
    App->>Apple: await transaction.finish()  <-- 서버 커밋 확인 후에만 호출!
```

### 3.2 장애 복구 (Interrupted Purchase & Crash Recovery)
- 앱이 단계 4~7 사이에 강제 종료되거나 터널에서 네트워크가 끊기면:
  - `transaction.finish()`가 호출되지 않았으므로, 앱 재실행 시 StoreKit 2의 `Transaction.unfinished` 및 `Transaction.updates` AsyncSequence가 **미완료 트랜잭션을 자동 재전달**.
  - `BOKKIStore`는 앱 기동 즉시 `Transaction.unfinished`를 순회해 `/v1/iap/verify`로 재전송 → 서버가 이미 적립했으면 멱등 `200 OK`, 아직 안 했으면 즉시 적립 후 `200 OK` → 클라이언트 안전하게 `finish()`.
- **결과**: 어떤 네트워크 단절·앱 크래시 상황에서도 **미지급 0건, 중복 지급 0건**.

### 3.3 서버 측 JWS 검증 구현 요건 (Cloudflare Worker / WebCrypto)
외부 라이브러리 의존을 최소화하고 Cloudflare Workers WebCrypto(`crypto.subtle`)로 순수 검증:
1. JWS 헤더의 `x5c` 배열(`[leaf, intermediate, root]`) 추출.
2. `root` 인증서가 내장된 **Apple Root CA - G3** 지문(SHA-256)과 100% 일치하는지 확인.
3. 인증서 체인 서명 검증 (`root → intermediate → leaf`) + 인증서 유효기간 검증.
4. `leaf` 공개키(ES256 / P-256)로 JWS 페이로드 서명 검증.
5. 페이로드 클레임 검증:
   - `bundleId === "com.bokkitrain.ios"`
   - `environment`가 프로덕션 서버에서 `"Production"`인지 확인 (App Store 심사 시 프로덕션 바이너리가 Sandbox 영수증을 보낼 수 있으므로, **Sandbox 영수증은 명시적 `env_mode` 플래그로 구분**해 프로덕션 매출 집계/랭킹과 분리하되 심사 통과는 정상 허용!).
   - `appAccountToken`이 로그인 유저의 `user_id`와 일치하는지 확인(Family Sharing / Restore 시 예외 처리 규칙 적용).

---

## 4. D1 복식부기 원장 & Entitlement 데이터베이스 스키마

단순 `UPDATE users SET coins = coins + 5` 방식은 레이스 컨디션·감사 추적 불가·환불 정산 오류를 부릅니다. **불변 원장(Append-Only Ledger)** 패턴을 적용합니다.

```sql
-- 1. 애플 거래 영구 기록 (멱등성 & 감사 핵심 테이블)
CREATE TABLE iap_transactions (
  transaction_id           TEXT PRIMARY KEY,       -- Apple transactionId (UNIQUE 멱등키)
  original_transaction_id  TEXT NOT NULL,          -- 구독 체인 / 환불 추적 키
  user_id                  TEXT NOT NULL REFERENCES users(user_id),
  product_id               TEXT NOT NULL,
  product_type             TEXT NOT NULL,          -- non_consumable | consumable | auto_renewable
  environment              TEXT NOT NULL,          -- Production | Sandbox
  ownership_type           TEXT NOT NULL,          -- PURCHASED | FAMILY_SHARED
  status                   TEXT NOT NULL,          -- active | refunded | revoked | expired
  purchase_date            INTEGER NOT NULL,
  expires_date             INTEGER,                -- 구독 전용
  revocation_date          INTEGER,
  revocation_reason        INTEGER,
  price_micros             INTEGER,
  currency                 TEXT,
  raw_jws_sha256           TEXT NOT NULL,
  created_at               INTEGER NOT NULL
);
CREATE INDEX idx_iap_orig_tx ON iap_transactions(original_transaction_id);
CREATE INDEX idx_iap_user ON iap_transactions(user_id, product_id);

-- 2. 현재 활성 권한 캐시 (Non-Consumable & Subscription)
CREATE TABLE user_entitlements (
  user_id                  TEXT NOT NULL REFERENCES users(user_id),
  entitlement_key          TEXT NOT NULL,          -- 'online.pass' | 'city.kr-busan' | 'pass.all-korea' | 'skin.joseon'
  source_orig_tx_id        TEXT NOT NULL,
  status                   TEXT NOT NULL,          -- active | grace_period | billing_retry | expired | revoked
  expires_at               INTEGER,                -- NULL이면 영구 소장
  auto_renew_enabled       INTEGER NOT NULL DEFAULT 0,
  updated_at               INTEGER NOT NULL,
  PRIMARY KEY (user_id, entitlement_key)
);

-- 3. 소모품 복식부기 원장 (Append-Only · 잔액 조작 불가)
CREATE TABLE tactical_wallet_ledger (
  ledger_id                TEXT PRIMARY KEY,       -- UUIDv7
  user_id                  TEXT NOT NULL REFERENCES users(user_id),
  item_code                TEXT NOT NULL,          -- 'cctv' | 'radar' | 'ktx' | 'rewind'
  delta                    INTEGER NOT NULL,       -- +N (구매/보상) | -1 (매치 사용) | -N (환불 회수)
  balance_after            INTEGER NOT NULL,       -- 음수 허용(환불 회수 시 부채 기록 → 신규 구매 시 우선 상계)
  reason                   TEXT NOT NULL,          -- 'iap_purchase' | 'match_consume' | 'apple_refund' | 'starter_grant'
  ref_id                   TEXT NOT NULL,          -- transaction_id 또는 match_id:seq (멱등성)
  created_at               INTEGER NOT NULL,
  UNIQUE (reason, ref_id, item_code)
);

-- 4. ASSN v2 웹훅 수신 로그 (중복 배달 방지)
CREATE TABLE apple_assn_events (
  notification_uuid        TEXT PRIMARY KEY,
  notification_type        TEXT NOT NULL,
  subtype                  TEXT,
  original_transaction_id  TEXT,
  processed_at             INTEGER NOT NULL
);
```

---

## 5. App Store Server Notifications V2 (ASSN v2) 전 생명주기 상태 머신

클라이언트가 앱을 열지 않아도 Apple 서버가 보내는 실시간 웹훅(`POST /v1/webhooks/apple-assn`)을 처리해 구독·환불·가족 공유를 100% 실시간 동기화합니다.

```mermaid
stateDiagram-v2
    [*] --> Active: SUBSCRIBED / OFFER_REDEEMED
    Active --> Active: DID_RENEW (expires_at 연장)
    Active --> GracePeriod: DID_FAIL_TO_RENEW (GRACE_PERIOD)
    GracePeriod --> Active: DID_RENEW (결제 복구)
    GracePeriod --> BillingRetry: GRACE_PERIOD_EXPIRED
    BillingRetry --> Active: DID_RENEW
    BillingRetry --> Expired: EXPIRED
    Active --> Expired: EXPIRED (자동갱신 OFF 만료)
    Active --> Revoked: REFUND / REVOKE (가족공유 해제 포함)
    Expired --> Active: SUBSCRIBED (재구독)
    Revoked --> [*]
```

### 5.1 주요 이벤트별 서버 자동 액션
| ASSN v2 `notificationType` (+ `subtype`) | 서버 처리 로직 | 유저 UX 처리 |
|---|---|---|
| `SUBSCRIBED` / `DID_RENEW` | `user_entitlements` `status='active'`, `expires_at` 갱신 | 즉시 추리 클럽 권한 유지 |
| `DID_CHANGE_RENEWAL_STATUS` | `auto_renew_enabled` 토글 (만료일까지는 `active` 유지) | 설정 화면에 "YYYY.MM.DD 만료 예정" 표시 |
| `DID_FAIL_TO_RENEW` (`GRACE_PERIOD`) | `status='grace_period'` (**Apple 16일 유예기간 동안 서비스 유지**) | 앱 상단 비침투 배너로 Apple 결제 수단 확인 유도 |
| `EXPIRED` / `GRACE_PERIOD_EXPIRED` | `status='expired'` → **신규 온라인 매칭·방 생성 및 클럽 심층 복기 잠금** (단, 이미 진행 중인 실시간/비동기 매치는 끝까지 정상 완주 허용; 기존 리플레이·기록은 삭제 금지) | 재구독 오퍼 표시 |
| `REFUND` / `REVOKE` | 1) Non-Consumable/구독: 즉시 `status='revoked'`(가족 공유 해제 시 공유 출처만 제거, 본인 구매 권리는 유지)<br/>2) **관리형 AI 크레딧(Consumable)**: `ai_credit_ledger`에 `-N` 회수 분개 기록(소모성 전술 아이템 원장은 영구 폐지됨 `ISSUE-012`), 최신 검증 상태로 잔액 재계산 | 투명한 환불 안내 알림 |
| **`CONSUMPTION_REQUEST`** (`ISSUE-009` 준수) | **ATT와 완전히 분리된 목적별 명시적 사용자 동의(`refund_consumption_consent == true`)가 유효한 경우에만** 12시간 이내 Apple 현행 `Send Consumption Information` API로 소비 사실 제공(동일 요청 1회 멱등 전송). **미동의 또는 동의 철회 상태에서는 소비정보 API를 절대 호출하지 않고** 웹훅 수신 `200 OK` ACK만 분리 응답. 최종 환불 승인/거절은 Apple 전권이며 앱은 후속 `REFUND`/`REVOKE` 알림 결과만 반영 *(자동 환불 거절 보장 금지!)*. | 설정 화면에서 언제든 동의/철회 가능 |

> **관리형 AI 크레딧 정산 및 마진 민감도 정정 (`ISSUE-028`)**:
> - "20판" 같은 모호한 표현을 폐기하고, 대국 시작 전 **좌석·모델별 사전 크레딧 견적(예: `Flash 2석 + Pro 1석 = 6크레딧`)**과 명시적 동의를 표시합니다.
> - 유상 구매 크레딧은 **무기한 보존**, 무료 체험(4크레딧) 및 온라인 패스 월간 제공분(Flash 전용 10크레딧)은 별도 원장으로 분리합니다.
> - **마진 민감도(Apple 15% 수수료 기준, 세금·환율·환불·인프라 전)**: 월 패스 ₩935 - Flash 10석 ₩150 = ₩785(`84.0%`), 연 패스 월평균 ₩701.25 - ₩150 = ₩551.25(`78.6%`), 100크레딧 ₩5,500(실수령 ₩4,675)을 전부 Pro(25석×₩128=₩3,200)에 사용 시 잔여율 **`31.6%`**. (고정 50~76% 일괄 표기 폐기, 계약 시 실제 토큰 단가로 재산정).

---

## 6. 오프라인 내성 · 구매 복원 · 오퍼 전략

### 6.1 오프라인 권한 캐시 (지하철·비행기 모드 대응)
- iOS `BOKKIStore`는 **이중 권한 소스**를 사용합니다:
  1. 온라인 시: 서버 `/v1/me/entitlements` (SSOT) 동기화 후 Keychain에 서명된 단기 스냅샷 캐싱.
  2. 완전 오프라인 시: StoreKit 2 로컬 `Transaction.currentEntitlements` (Apple 기기 내 서명 캐시)를 폴백으로 읽어 **비행기 안에서도 영구 소유한 부산/서울 맵과 코스메틱을 100% 플레이 가능** *(영구 소유와 기간 구독 권리를 엄격히 분리해 만료 시 영구 구매분만 잔존)*.

### 6.2 구매 복원 & 프로모션 오퍼
- **구매 복원 (`AppStore.sync()`)**: 설정 화면에 원탭 `구매 복원` 버튼 상시 배치(App Store 심사 필수 요건). 실행 시 모든 `Transaction.currentEntitlements`를 서버 `/v1/iap/sync`로 일괄 재검증.
- **Offer Codes & Promotional Offers**:
  - 이탈 구독자 Win-Back 또는 시즌 이벤트 시 서버가 **StoreKit 2 Promotional Offer JWS 서명**(`POST /v1/iap/sign-offer`)을 동적 발급 → 클라이언트 `Product.PurchaseOption.promotionalOffer(...)` 호출.

---

## 7. App Store 심사 (Guideline 3.1.1 / 3.1.2 / 4.8) 완벽 준수 체크리스트

출시 리젝(Reject) 0회를 위해 설계 단계부터 강제하는 8개 필수 항목입니다.

- [ ] **3.1.1 (IAP 전용)**: 모든 디지털 맵·아이템·구독은 오직 StoreKit 2 IAP로만 결제(외부 웹 결제 링크·우회 문구 0%).
- [ ] **3.1.2(c) (구독 고지 투명성)**: 추리 클럽 결제 시트에 **구독 명칭, 갱신 주기, 정확한 현지화 가격(`product.displayPrice`), 7일 무료체험 종료 후 자동결제 안내, 이용약관(EULA)·개인정보처리방침 링크**를 한 화면에 명시.
- [ ] **3.1.2 (구독 관리 링크)**: 앱 내 설정에서 `AppStore.showManageSubscriptions(in:)` 네이티브 시트 바로 연결.
- [ ] **구매 복원 버튼**: Non-Consumable(도시 팩/코스메틱) 및 구독 화면과 설정 화면 모두에 명확한 "구매 복원" 버튼 배치.
- [ ] **계정 삭제 (5.1.1(v))**: Sign in with Apple 계정 생성이 있으므로 앱 내 **계정 영구 삭제 + SIWA 토큰 폐기(`revoke`)** 플로우 필수 구현(단, 법적·세무 감사 대상인 익명화된 결제 원장 해시는 분리 보관).
- [ ] **4.8 (로그인 서비스)**: SIWA 제공 및 게스트 플레이 우선 허용(소셜 로그인 강제 금지).
- [ ] **Sandbox Dual-Env 처리**: 심사위원이 프로덕션 바이너리에서 Sandbox 계정으로 결제할 때 서버 `/v1/iap/verify`가 에러 없이 정상 검증 및 지급 처리.
- [ ] **Zero-Ads & 개인정보 최소화**: IDFA / ATT(`AppTrackingTransparency`) 팝업 **완전 불필요** (광고 SDK 0개, App Privacy "추적 안 함" 클린 배지 획득).
