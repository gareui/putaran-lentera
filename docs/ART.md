# Putaran Lentera — Art & UI Guide

Original procedural art (`scripts/art.gd`, `class_name PutaranArt`, all static,
`CanvasItem.draw_*` only — no textures/fonts). Identity: **indigo night,
amber lantern light, mint fireflies**. One landscape arena, centre clean,
screen never crowded. Design space **1280×720**.

## Palette

| Role | Hex | Use |
|---|---|---|
| Indigo deep | `#0E1030` | sky top, face/eyes dark, text-on-amber |
| Indigo mid | `#1B1E4A` | sky mid band |
| Indigo horizon | `#2E3170` | horizon glow |
| Ground | `#171A3D` | clearing ground |
| Ground light | `#21244F` | central clearing pool |
| Hill | `#10122E` | far hill silhouette |
| Pine | `#0B0E26` | pine silhouettes (edges only) |
| Amber | `#FFB84D` | lantern light, scarf, accents, key numbers |
| Amber bright | `#FFD98A` | flame core, firefly body, highlights |
| Amber deep | `#E07B2A` | lantern frame, shade, pressed state |
| Mint | `#7DF0C8` | fireflies, player cloak, positive/safe |
| Mint deep | `#2EC4A6` | cloak shade, grass ticks |
| Cream | `#FFF3D6` | stars, eyes, primary text on indigo |
| Shadow body | `#08081A` | shadow creature body |
| Violet | `#8B5CF6` | shadow rim/eye — danger only, never decoration |
| Eye red | `#FF4D6D` | shadow eye/mouth — danger only |

Rules: amber = light/goal, mint = collect/safe, violet+red = danger.
Never recolour danger amber/mint or the goal violet. Text is cream on
indigo (or indigo on amber); no pure white/black UI.

## API (called from `main.gd` `_draw()`, then `queue_redraw()` per frame)

```gdscript
PutaranArt.draw_arena(self, Rect2(Vector2.ZERO, Vector2(1280, 720)), time)
PutaranArt.draw_lantern(self, center, 38.0, time, pulse)   # pulse 0..1, swell on delivery
PutaranArt.draw_firefly(self, pos, time, seed)             # seed stable per firefly
PutaranArt.draw_shadow(self, pos, time)
PutaranArt.draw_player(self, pos, dir, dashing, invuln, time)  # dir may be Vector2.ZERO
```

Draw order: arena → lantern glow/ground pool → fireflies → shadows → player
→ HUD. Sizes at 1280×720: player ≈46 px tall, shadow ≈64 px, firefly
≈16 px body (halo to ~34), lantern frame radius 34–44 (glow ≈2.5× radius).
Centre clearing ellipse is decoration-free; pines/fog/ambient fireflies hug
the edges so the middle reads instantly.

State cues are never colour-only: dash = ghost trail + speed lines,
invulnerable = blink, facing = hand lantern forward + scarf trailing,
danger = silhouette + mismatched red/violet eyes.

## HUD: seamless + text diet

- **No panels, no borders by default.** HUD floats on the scene: soft
  indigo pill (alpha ≈0.55) only behind a number that needs contrast.
  One function per corner/edge; centre of the screen stays empty.
- **Text diet:** on screen only short name, key number, icon, action
  button. No sentences, no explanations, no duplicate info (one fact,
  one place). Detail/rules live behind a tap (ⓘ / pause), never inline.
- Layout: score/fireflies-carried = top-left pill (icon + number);
  timer/wave = top-centre small; pause = top-right icon button;
  notifications = **one** pill queue at the top edge, max 2 visible,
  auto-expire — never stack popups over gameplay.
- Controls (landscape): left floating analog (movement only, appears
  where the thumb lands), right-side round buttons for dash/action.
  No tap-to-move. Buttons: amber ring, indigo fill alpha 0.45, cream
  icon; pressed = amber fill. Fullscreen/landscape lock only in
  Settings, never a HUD button.
- Type: one rounded sans; key numbers 32–40 design px, labels 24–28,
  nothing below 22 design px (see scaling below). Numbers tabular,
  cream; amber reserved for the current objective value.

## Safe sizes: 844×390 and 740×360

Both are wider than 16:9 (2.16 / 2.06 vs 1.78), so plan for the
1280×720 design area to be fitted by height (uniform scale, never
non-uniform stretch):

| Phone | Uniform scale | Design area on screen | Side space |
|---|---|---|---|
| 844×390 | 390/720 = **0.542** | 693×390 | ≈75 px each side |
| 740×360 | 360/720 = **0.500** | 640×360 | ≈50 px each side |

- Keep all gameplay-critical elements and HUD inside the fitted
  1280×720 area; if the project uses aspect *expand*, the extra side
  width may show only arena edge decoration (pines/fog), never a
  button, spawn cue, or the lantern.
- Safe margin inside design space: **28 px** from every edge for HUD
  (≈15 px physical at 844×390, 14 px at 740×360) — also clears notches.
- Touch targets: ≥48 physical px ⇒ **≥96 design px** diameter for
  action buttons, analog base ≈140 design px. At 0.5 scale a 28 px
  label renders 14 px — that is the floor; key numbers at 36 design
  px render 18 px.
- Verify both sizes before delivery: no cropped HUD, analog does not
  cover the player spawn, centre clearing + lantern fully visible,
  notifications do not overlap the timer.

## Performance budget

Procedural draw calls per frame (approx.): arena ≈120, lantern ≈25,
player ≈25 (+6 dashing), each shadow ≈18, each firefly ≈10.
A busy frame (8 shadows, 10 fireflies) stays ≈450 canvas commands —
light for Godot 2D on low-end phones. Keep it that way: no per-frame
allocations beyond point arrays, no shaders, no textures; if enemy
counts grow past ~12, trim arena stars/speckles first, not gameplay
silhouettes.
