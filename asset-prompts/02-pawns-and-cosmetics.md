# 02. 캐릭터 말(Pawn) & 16-Bit 코스메틱 스킨 프롬프트

> 규격: 보드 위 말 `24×32` px (발밑 반투명 타원 그림자 포함, 1px `#0B0F1A` 아웃라인).  
> 애니메이션 구성: Row 0 `Idle Frame 1`, Row 1 `Idle Frame 2 (1px 호흡 바운스 / Mr. X는 황금 노출 서치라이트 프레임)`.

---

## A. 기본 1983 클래식 수사대 & 괴도 X (`pawns_sheet.png` · 8열 × 2행)

```text
[MASTER POSITIVE PREFIX]
Top-down 3/4 view tactical boardgame pawn sprite sheet, exact 24x32 pixel cells, 8 columns by 2 rows, standing detective figurines with small oval dark ground shadows, distinct silhouette per role for instant board readability:
Col 1: Detective 1 — crimson fedora and trench coat (#F43F5E).
Col 2: Detective 2 — cyan fedora and trench coat (#06B6D4).
Col 3: Detective 3 — emerald fedora and trench coat (#10B981).
Col 4: Detective 4 — amber-orange fedora and trench coat (#F97316).
Col 5: Detective 5 — violet fedora and trench coat (#A855F7).
Col 6: Bobby 1 — slate-blue patrol uniform (#64748B) with dark navy police cap and tiny gold crest (#FACC15).
Col 7: Bobby 2 — slightly darker navy patrol uniform (#153257) with police cap and gold crest.
Col 8: Mr. X (Phantom) — pitch-black noir silhouette trench coat and wide fedora with gold hatband and two tiny glowing violet eyes (#C084FC).
Row 1: Standing idle pose.
Row 2: Subtle 1px idle breathing animation; Col 8 Mr. X has a dramatic golden spotlight halo ring (#FACC15) around him for Reveal Turns.
```

---

## B. 코스메틱 스킨 1 — 조선 포도청 수사대 (`skin_joseon_pawns.png` · `24×32` px)

```text
[MASTER POSITIVE PREFIX]
Top-down 3/4 view 24x32 pixel art boardgame pawns, Joseon Dynasty Noir detective theme ("Podocheong"):
- 5 Detectives: Joseon police officers (Pojol) wearing dark military robe (Dopo) accented in team colors (#F43F5E, #06B6D4, #10B981, #F97316, #A855F7), traditional black Jeonrip hat with colored feather tassel, carrying a tiny pixel lantern.
- 2 Bobbies: Patrol guards in slate-navy Joseon uniform with wooden club silhouette.
- Mr. X (Phantom): Mysterious hooded shadow thief (Hong Gil-dong Noir) wearing a wide dark Satgat (bamboo hat) hiding face in shadow, glowing crimson-violet eyes (#C084FC), flowing dark cape.
Keep exact 24x32 proportions and ground shadow matching the classic pawns sheet.
```

---

## C. 코스메틱 스킨 2 — 1983 레트로 런던/서울 형사 (`skin_noir1983_pawns.png` · `24×32` px)

```text
[MASTER POSITIVE PREFIX]
Top-down 3/4 view 24x32 pixel art boardgame pawns, 1983 vintage Korean/British detective cinema theme:
- 5 Detectives: 1980s inspectors in popped-collar raincoats, deerstalker/trilby hats, muted retro film color accents (#F43F5E, #06B6D4, #10B981, #F97316, #A855F7), holding a tiny magnifying glass or walkie-talkie.
- 2 Bobbies: Classic 1980s traffic patrol officers with peaked cap and white belt stripe.
- Mr. X: Classic 1983 spy-thriller silhouette in long Inverness cape, dark visor cap, briefcase silhouette, glowing gold eyes on reveal frame.
```

---

## D. 코스메틱 스킨 3 — 네온 사이버 메트로 (`skin_cyber_pawns.png` · `24×32` px)

```text
[MASTER POSITIVE PREFIX]
Top-down 3/4 view 24x32 pixel art boardgame pawns, dark cyberpunk neo-Seoul midnight rain aesthetic (still strictly restrained to our 32-color Noir palette, no blurry glow):
- 5 Detectives: Cyber-investigators in high-collar tech-wear coats with crisp 1px visor strip in team colors (#F43F5E, #06B6D4, #10B981, #F97316, #A855F7).
- 2 Bobbies: Compact bipedal patrol drones in steel-slate chassis (#64748B) with single cyan sensor eye.
- Mr. X: Digital phantom hacker in glitch-edged dark hood (#0B0F1A) with twin pixel holo-eyes (#C084FC) and sharp cyan data-trail pixels on reveal frame.
```
