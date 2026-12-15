# 00. 마스터 스타일 앵커 프롬프트 (`MASTER STYLE LOCK`)

> **사용 규칙**: 어떤 에셋을 새로 만들든 아래 **MASTER POSITIVE PREFIX**를 프롬프트 맨 앞에, **MASTER NEGATIVE PROMPT**를 부정 프롬프트에 그대로 복사해 고정합니다.

---

## 1. MASTER POSITIVE PREFIX (영문 — AI 이미지 생성기 권장 정본)

```text
Authentic 16-bit pixel art tactical strategy game sprite, Midnight Rain Pixel Noir aesthetic inspired by Into the Breach and Papers Please, crisp hard pixel edges with zero anti-aliasing, strict 1px deep navy-black outline (#0B0F1A), restrained 32-color nocturnal detective palette (deep slate navy #0B0F1A #121826 #232E45, cool steel highlights #3E4F70, high-contrast tactical accents in amber #F59E0B, teal #14B8A6, crimson #EF4444, electric cyan #38BDF8, reveal gold #FACC15), clean readable silhouette optimized for integer pixel scaling on mobile screens, flat shading with minimal 2-tone pixel clusters, centered on a solid flat chroma background for clean extraction.
```

## 2. MASTER NEGATIVE PROMPT (절대 금지 요소)

```text
blurry, anti-aliased, smooth gradients, soft airbrush, painterly, 3D render, voxel, chibi anime shine, bloom glow haze, photorealistic, mixed pixel sizes (mixels), subpixel lines, noisy texture clutter, messy background, text watermark, low contrast muddy shadows, neon rainbow overload.
```

---

## 3. 한국어 스타일 브리프 (외주 도트 아티스트 / 한국어 프롬프트용)

```text
16비트 픽셀 누아르 정통 전략 보드게임 스타일 (Into the Breach의 극강 시인성 + Papers, Please의 수사 서류철 질감 + 한국 대도시 심야 지하철 감성).
- 모든 스프라이트는 안티앨리어싱·그라데이션 0%, 정수 픽셀 그리드 엄수, 외곽선 1px #0B0F1A 통일.
- 명도 위계 엄수: 배경 지형(명도 10~25%) < 교통 노선(45~65%) < 정거장 배지·캐릭터 말·전술 경고(80~100%).
- 32색 Midnight Rain 팔레트 외 색상 사용 금지(palette-lock.json 참조).
- 작은 iPhone 화면에서도 0.2초 만에 식별되는 단순하고 선명한 실루엣 우선.
```

---

## 4. 품질 검수 체크리스트 (생성 직후 5초 확인)

- [ ] 픽셀 크기가 이미지 전체에서 100% 균일한가? (mixels 금지)
- [ ] 외곽선이 끊김 없는 1px `#0B0F1A`로 닫혀 있는가?
- [ ] 배경에 그라데이션이나 후광(bloom) 번짐 없이 투명/단색 분리가 깔끔한가?
- [ ] 1× 원본 크기(24px / 32px / 48px)로 축소해 봤을 때도 형태가 즉시 읽히는가?
- [ ] 색각 이상(적녹 색약) 흑백 변환 시에도 모양/실루엣만으로 구분되는가?
