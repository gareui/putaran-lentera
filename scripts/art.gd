class_name PutaranArt
extends RefCounted

## Putaran Lentera — original procedural art.
## All drawing is local to the given rect/pos, designed for a 1280x720 arena.
## No textures, no fonts, no state: call these from a Node2D/Control _draw().

# --- Palette: indigo night, amber lantern light, mint fireflies -------------
const INDIGO_DEEP := Color(0.055, 0.063, 0.188) # #0E1030 sky top
const INDIGO_MID := Color(0.106, 0.118, 0.290) # #1B1E4A sky mid
const INDIGO_HORIZON := Color(0.180, 0.192, 0.439) # #2E3170 horizon glow
const GROUND := Color(0.090, 0.102, 0.239) # #171A3D clearing ground
const GROUND_LIGHT := Color(0.129, 0.141, 0.310) # #21244F centre clearing
const HILL := Color(0.063, 0.071, 0.180) # #10122E far hills
const PINE := Color(0.043, 0.055, 0.149) # #0B0E26 pine silhouettes
const AMBER := Color(1.000, 0.722, 0.302) # #FFB84D lantern / accent
const AMBER_BRIGHT := Color(1.000, 0.851, 0.541) # #FFD98A flame core
const AMBER_DEEP := Color(0.878, 0.482, 0.165) # #E07B2A lantern frame shade
const MINT := Color(0.490, 0.941, 0.784) # #7DF0C8 fireflies / player cloak
const MINT_DEEP := Color(0.180, 0.769, 0.651) # #2EC4A6 cloak shade
const CREAM := Color(1.000, 0.953, 0.839) # #FFF3D6 highlights / stars
const SHADOW_BODY := Color(0.031, 0.031, 0.102) # #08081A shadow creature
const VIOLET := Color(0.545, 0.361, 0.965) # #8B5CF6 shadow rim / eye
const EYE_RED := Color(1.000, 0.302, 0.431) # #FF4D6D shadow eye


# --- Helpers -----------------------------------------------------------------

static func _a(color: Color, alpha: float) -> Color:
	return Color(color.r, color.g, color.b, clampf(color.a * alpha, 0.0, 1.0))


static func _fract(x: float) -> float:
	return x - floorf(x)


static func _hash01(n: float) -> float:
	# Deterministic scatter without RNG state, so the backdrop never reshuffles.
	return _fract(sin(n * 127.1 + 311.7) * 43758.5453)


static func _ellipse_points(center: Vector2, radii: Vector2, segments: int = 24, rotation: float = 0.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(segments):
		var t := TAU * float(i) / float(segments)
		points.append(center + Vector2(cos(t) * radii.x, sin(t) * radii.y).rotated(rotation))
	return points


static func _hex_points(center: Vector2, radius: float, rotation: float = -PI / 2.0) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in range(6):
		var t := rotation + TAU * float(i) / 6.0
		points.append(center + Vector2(cos(t), sin(t)) * radius)
	return points


static func _pine(ci: CanvasItem, base: Vector2, height: float, color: Color) -> void:
	var w := height * 0.34
	ci.draw_rect(Rect2(base + Vector2(-height * 0.035, -height * 0.16), Vector2(height * 0.07, height * 0.16)), color)
	for tier in range(3):
		var f := float(tier)
		var tier_base_y := base.y - height * (0.10 + 0.26 * f)
		var tier_w := w * (1.0 - 0.24 * f)
		var tier_top := Vector2(base.x, tier_base_y - height * 0.42)
		ci.draw_colored_polygon(PackedVector2Array([
			Vector2(base.x - tier_w, tier_base_y),
			Vector2(base.x + tier_w, tier_base_y),
			tier_top,
		]), color)


# --- Arena -------------------------------------------------------------------
## Indigo gradient sky, silhouette hills/pines at the edges, a clean central
## clearing, drifting fog and ambient sparkles. The centre stays quiet so the
## lantern, player and shadows read instantly.

static func draw_arena(ci: CanvasItem, rect: Rect2, time: float) -> void:
	var u := minf(rect.size.x / 1280.0, rect.size.y / 720.0)
	var horizon_y := rect.position.y + rect.size.y * 0.30
	var center := rect.get_center()

	# Sky gradient in flat bands (cheap, no shader).
	var bands := 12
	for i in range(bands):
		var f0 := float(i) / float(bands)
		var col := INDIGO_DEEP.lerp(INDIGO_MID, clampf(f0 * 1.6, 0.0, 1.0))
		if f0 > 0.45:
			col = INDIGO_MID.lerp(INDIGO_HORIZON, (f0 - 0.45) / 0.55)
		ci.draw_rect(Rect2(
			rect.position.x, rect.position.y + rect.size.y * f0,
			rect.size.x, rect.size.y / float(bands) + 1.0), col)

	# Stars / high ambient sparkles, twinkling, mostly above the horizon.
	for i in range(36):
		var sx := rect.position.x + _hash01(float(i) * 1.37) * rect.size.x
		var sy := rect.position.y + _hash01(float(i) * 2.91 + 40.0) * rect.size.y * 0.34
		var twinkle := 0.35 + 0.65 * (0.5 + 0.5 * sin(time * (1.2 + _hash01(float(i)) * 1.8) + float(i) * 1.7))
		var star_col := CREAM if i % 4 != 0 else MINT
		ci.draw_circle(Vector2(sx, sy), (1.1 + _hash01(float(i) * 5.3) * 1.4) * maxf(u, 0.6), _a(star_col, 0.55 * twinkle))

	# Far hills along the horizon.
	var hill := PackedVector2Array()
	var steps := 16
	for i in range(steps + 1):
		var f := float(i) / float(steps)
		var y := horizon_y - (14.0 + 30.0 * (0.5 + 0.5 * sin(f * 9.0 + 1.3)) + 18.0 * sin(f * 23.0)) * u
		hill.append(Vector2(rect.position.x + rect.size.x * f, y))
	hill.append(Vector2(rect.end.x, horizon_y + 4.0 * u))
	hill.append(Vector2(rect.position.x, horizon_y + 4.0 * u))
	ci.draw_colored_polygon(hill, _a(HILL, 0.85))

	# Ground clearing with a gently curved top edge.
	var ground := PackedVector2Array()
	for i in range(steps + 1):
		var f := float(i) / float(steps)
		var y := horizon_y + (10.0 * sin(f * PI) - 4.0) * u
		ground.append(Vector2(rect.position.x + rect.size.x * f, y))
	ground.append(rect.end)
	ground.append(Vector2(rect.position.x, rect.end.y))
	ci.draw_colored_polygon(ground, GROUND)

	# Central clearing: one soft lighter pool + a faint delivery ring.
	# Deliberately empty of decoration — gameplay lives here.
	ci.draw_colored_polygon(_ellipse_points(
		Vector2(center.x, center.y + rect.size.y * 0.06),
		Vector2(rect.size.x * 0.33, rect.size.y * 0.30), 36), _a(GROUND_LIGHT, 0.55))
	var ring := _ellipse_points(
		Vector2(center.x, center.y + rect.size.y * 0.06),
		Vector2(rect.size.x * 0.33, rect.size.y * 0.30), 40)
	ring.append(ring[0])
	ci.draw_polyline(ring, _a(AMBER, 0.07), 2.0 * maxf(u, 0.6), true)

	# Pine silhouettes hugging the left/right edges and far corners only.
	var pine_specs: Array = [
		[0.015, 0.52, 190.0], [0.055, 0.44, 150.0], [0.095, 0.50, 120.0],
		[0.030, 0.36, 105.0], [0.130, 0.38, 82.0], [0.175, 0.34, 58.0],
		[0.985, 0.52, 195.0], [0.945, 0.44, 148.0], [0.905, 0.50, 118.0],
		[0.970, 0.36, 102.0], [0.870, 0.38, 80.0], [0.825, 0.34, 56.0],
	]
	for spec in pine_specs:
		var sway := sin(time * 0.7 + float(spec[0]) * 20.0) * 1.5 * u
		_pine(ci, Vector2(rect.position.x + rect.size.x * float(spec[0]) + sway,
			rect.position.y + rect.size.y * float(spec[1])), float(spec[2]) * u, PINE)

	# Ground texture: sparse grass ticks / pebbles, kept out of the centre.
	for i in range(44):
		var gx := rect.position.x + _hash01(float(i) * 3.71 + 90.0) * rect.size.x
		var gy := horizon_y + rect.size.y * (0.06 + _hash01(float(i) * 6.13 + 7.0) * 0.62)
		var rel := Vector2((gx - center.x) / (rect.size.x * 0.36), (gy - center.y) / (rect.size.y * 0.34))
		if rel.length() < 1.0:
			continue
		if i % 3 == 0:
			ci.draw_circle(Vector2(gx, gy), 2.2 * maxf(u, 0.6), _a(CREAM, 0.10))
		else:
			var lean := sin(time * 1.4 + float(i)) * 1.6 * u
			ci.draw_line(Vector2(gx, gy), Vector2(gx + lean, gy - 7.0 * u), _a(MINT_DEEP, 0.35), 1.6 * maxf(u, 0.6), true)

	# Thin fog drifting along the horizon and the bottom edge.
	for i in range(5):
		var speed := 6.0 + float(i) * 2.5
		var span := rect.size.x + 420.0 * u
		var fx := rect.position.x - 210.0 * u + fposmod(_hash01(float(i) * 8.3) * span + time * speed * u, span)
		var fy := horizon_y + rect.size.y * (0.02 if i < 3 else 0.60) + sin(time * 0.4 + float(i) * 2.0) * 5.0 * u
		ci.draw_colored_polygon(_ellipse_points(Vector2(fx, fy),
			Vector2((150.0 + float(i % 3) * 60.0) * u, 17.0 * u), 20), _a(CREAM, 0.038))

	# Ambient fireflies wandering the edges (decoration, dimmer than pickups).
	for i in range(10):
		var bx := rect.position.x + rect.size.x * (0.06 + _hash01(float(i) * 4.7 + 21.0) * 0.88)
		var by := rect.position.y + rect.size.y * (0.36 + _hash01(float(i) * 9.1 + 3.0) * 0.52)
		var rel := Vector2((bx - center.x) / (rect.size.x * 0.30), (by - center.y) / (rect.size.y * 0.28))
		if rel.length() < 1.0:
			bx += signf(bx - center.x + 0.01) * rect.size.x * 0.16
		var drift := Vector2(sin(time * 0.6 + float(i) * 2.4), cos(time * 0.8 + float(i) * 1.9)) * 12.0 * u
		var glow := 0.25 + 0.55 * (0.5 + 0.5 * sin(time * 2.2 + float(i) * 2.9))
		ci.draw_circle(Vector2(bx, by) + drift, 5.0 * maxf(u, 0.6), _a(MINT, 0.10 * glow))
		ci.draw_circle(Vector2(bx, by) + drift, 1.8 * maxf(u, 0.6), _a(AMBER_BRIGHT, 0.65 * glow))


# --- Central lantern ---------------------------------------------------------
## Hexagonal amber lantern. `radius` is the frame radius (~34-44 at 1280x720);
## `pulse` 0..1 swells the glow, e.g. on each firefly delivered.

static func draw_lantern(ci: CanvasItem, pos: Vector2, radius: float, time: float, pulse: float) -> void:
	var p := clampf(pulse, 0.0, 1.0)
	var flicker := 0.92 + 0.08 * sin(time * 7.0) + 0.04 * sin(time * 13.7)
	var glow_r := radius * (2.5 + 0.9 * p) * flicker

	# Soft halo: stacked translucent discs, widest faintest.
	for i in range(5):
		var f := 1.0 - float(i) * 0.17
		ci.draw_circle(pos, glow_r * f, _a(AMBER_BRIGHT if i >= 3 else AMBER, 0.035 + 0.03 * p))
	# Ground light pool.
	ci.draw_colored_polygon(_ellipse_points(pos + Vector2(0, radius * 1.25),
		Vector2(radius * 1.7, radius * 0.42), 28), _a(AMBER, 0.10 + 0.08 * p))

	# Hanging ring + cap + base.
	ci.draw_arc(pos + Vector2(0, -radius * 1.28), radius * 0.20, 0.0, TAU, 20, AMBER_DEEP, radius * 0.09, true)
	ci.draw_colored_polygon(PackedVector2Array([
		pos + Vector2(-radius * 0.55, -radius * 0.92),
		pos + Vector2(radius * 0.55, -radius * 0.92),
		pos + Vector2(radius * 0.30, -radius * 1.18),
		pos + Vector2(-radius * 0.30, -radius * 1.18),
	]), AMBER_DEEP)
	ci.draw_rect(Rect2(pos + Vector2(-radius * 0.42, radius * 0.95), Vector2(radius * 0.84, radius * 0.20)), AMBER_DEEP)

	# Hexagon glass, frame and spokes.
	ci.draw_colored_polygon(_hex_points(pos, radius), _a(AMBER_BRIGHT, 0.92))
	ci.draw_colored_polygon(_hex_points(pos, radius * 0.78), _a(AMBER, 0.85))
	var frame := _hex_points(pos, radius)
	frame.append(frame[0])
	ci.draw_polyline(frame, AMBER_DEEP, radius * 0.13, true)
	for i in range(6):
		var t := -PI / 2.0 + TAU * float(i) / 6.0
		ci.draw_line(pos, pos + Vector2(cos(t), sin(t)) * radius * 0.94, _a(AMBER_DEEP, 0.55), radius * 0.06, true)

	# Flame: teardrop leaning with the flicker.
	var sway := sin(time * 5.3) * radius * 0.06
	var fh := radius * 0.52 * flicker * (1.0 + 0.25 * p)
	ci.draw_colored_polygon(PackedVector2Array([
		pos + Vector2(sway, -fh),
		pos + Vector2(radius * 0.24, radius * 0.10),
		pos + Vector2(radius * 0.14, radius * 0.34),
		pos + Vector2(-radius * 0.14, radius * 0.34),
		pos + Vector2(-radius * 0.24, radius * 0.10),
	]), CREAM)
	ci.draw_circle(pos + Vector2(0, radius * 0.16), radius * 0.15, AMBER_BRIGHT)

	# Orbiting sparks — the "putaran" (rotation) motif.
	for i in range(6):
		var t := time * 0.9 + TAU * float(i) / 6.0
		var orbit := Vector2(cos(t) * radius * 1.55, sin(t) * radius * 0.62)
		var spark_a := 0.35 + 0.65 * (0.5 + 0.5 * sin(time * 3.0 + float(i) * 2.1))
		ci.draw_circle(pos + orbit, radius * 0.07, _a(MINT if i % 2 == 0 else AMBER_BRIGHT, 0.8 * spark_a))


# --- Player ------------------------------------------------------------------
## Small lantern-keeper: mint cloak, amber scarf trailing behind, hand lantern
## held toward `dir` so facing reads at a glance. Zero dir = idle facing right.

static func draw_player(ci: CanvasItem, pos: Vector2, dir: Vector2, dashing: bool, invuln: bool, time: float) -> void:
	var moving := dir.length() > 0.01
	var facing := dir.normalized() if moving else Vector2.RIGHT
	var bob := sin(time * 9.0) * 1.6 if moving else sin(time * 2.4) * 1.2
	var alpha := 1.0
	if invuln:
		alpha = 0.35 if _fract(time * 9.0) > 0.5 else 0.95
	# Body stays upright on screen; facing reads from lean, eyes, the scarf
	# trailing behind and the hand lantern held out front.
	var lean := facing * 3.0

	# Dash ghosts + speed lines behind the keeper.
	if dashing:
		for i in range(3):
			var back := pos - facing * (18.0 + float(i) * 16.0)
			ci.draw_colored_polygon(_ellipse_points(back + Vector2(0, -16),
				Vector2(13.0 - float(i) * 2.0, 18.0 - float(i) * 2.5), 18), _a(MINT, 0.26 - float(i) * 0.08))
		for i in range(-1, 2):
			var off := Vector2(-facing.y, facing.x) * float(i) * 11.0
			ci.draw_line(pos + off + Vector2(0, -16) - facing * 16.0,
				pos + off + Vector2(0, -16) - facing * 42.0, _a(MINT, 0.45), 2.4, true)

	# Ground shadow.
	ci.draw_colored_polygon(_ellipse_points(pos + Vector2(0, 2), Vector2(15, 5), 20), _a(SHADOW_BODY, 0.45 * alpha))

	var body := pos + Vector2(0, bob)
	# Feet stepping under the cloak hem.
	var step := sin(time * 11.0) * 5.0 if moving else 0.0
	ci.draw_circle(body + Vector2(6.0 + step * facing.x, step * facing.y * 0.4), 4.0, _a(INDIGO_DEEP, alpha))
	ci.draw_circle(body + Vector2(-6.0 - step * facing.x, -step * facing.y * 0.4), 4.0, _a(INDIGO_DEEP, alpha))

	# Amber scarf trailing opposite the facing, waving.
	var wave := sin(time * 8.0) * 4.0
	var scarf_root := body + lean + Vector2(0, -29)
	ci.draw_colored_polygon(PackedVector2Array([
		scarf_root + Vector2(-4, -3),
		scarf_root - facing * 20.0 + Vector2(0, 2 + wave * 0.5),
		scarf_root - facing * 30.0 + Vector2(0, 8 + wave),
		scarf_root - facing * 19.0 + Vector2(0, 12 - wave * 0.5),
		scarf_root + Vector2(4, 3),
	]), _a(AMBER, alpha))

	# Mint cloak: rounded teardrop, wider at the hem.
	ci.draw_colored_polygon(PackedVector2Array([
		body + lean + Vector2(0, -38),
		body + lean + Vector2(11, -26),
		body + Vector2(14, -4),
		body + Vector2(7, 0),
		body + Vector2(-7, 0),
		body + Vector2(-14, -4),
		body + lean + Vector2(-11, -26),
	]), _a(MINT_DEEP, alpha))
	ci.draw_colored_polygon(PackedVector2Array([
		body + lean + Vector2(0, -38),
		body + lean + Vector2(8, -27),
		body + Vector2(9, -6),
		body + Vector2(-9, -6),
		body + lean + Vector2(-8, -27),
	]), _a(MINT, alpha))

	# Scarf band across the neck so the amber accent always shows.
	ci.draw_colored_polygon(_ellipse_points(body + lean + Vector2(0, -25), Vector2(8.5, 3.6), 16), _a(AMBER, alpha))

	# Hood + face, eyes shifted toward facing.
	var head := body + lean + Vector2(0, -34)
	ci.draw_circle(head, 10.5, _a(MINT, alpha))
	ci.draw_circle(head + facing * 2.5, 7.6, _a(INDIGO_DEEP, alpha))
	var eye_off := facing * 4.2 + Vector2(0, -0.5)
	ci.draw_circle(head + eye_off + Vector2(3.0, 0), 1.7, _a(CREAM, alpha))
	ci.draw_circle(head + eye_off + Vector2(-3.0, 0), 1.7, _a(CREAM, alpha))
	# Hood tip with a tiny amber bead.
	ci.draw_colored_polygon(PackedVector2Array([
		head + Vector2(6, -6),
		head + Vector2(-6, -6),
		head - facing * 6.0 + Vector2(0, -16),
	]), _a(MINT_DEEP, alpha))
	ci.draw_circle(head - facing * 6.0 + Vector2(0, -16), 2.6, _a(AMBER, alpha))

	# Arm + hand lantern held out front: the clearest facing cue.
	var hand := body + facing * 17.0 + Vector2(0, -18)
	ci.draw_line(body + facing * 6.0 + Vector2(0, -22), hand, _a(MINT_DEEP, alpha), 5.0, true)
	var lamp := hand + Vector2(0, 7)
	ci.draw_circle(lamp, 13.0, _a(AMBER, 0.16 * alpha))
	ci.draw_colored_polygon(_hex_points(lamp, 7.0), _a(AMBER_BRIGHT, alpha))
	var lamp_frame := _hex_points(lamp, 7.0)
	lamp_frame.append(lamp_frame[0])
	ci.draw_polyline(lamp_frame, _a(AMBER_DEEP, alpha), 1.8, true)
	ci.draw_circle(lamp, 2.4, _a(CREAM, alpha))


# --- Shadow enemy ------------------------------------------------------------
## Neat but threatening: wobbling near-black blob, violet rim, mismatched
## red/violet eyes, jagged mouth, claw tendrils. ~64px tall at 1280x720.

static func draw_shadow(ci: CanvasItem, pos: Vector2, time: float) -> void:
	var hover := sin(time * 2.6) * 3.0
	var c := pos + Vector2(0, -26 + hover)

	# Ground shadow + cold violet under-glow (never amber: danger ≠ light).
	ci.draw_colored_polygon(_ellipse_points(pos + Vector2(0, 2), Vector2(24, 7), 22), _a(SHADOW_BODY, 0.55))
	ci.draw_circle(c, 40.0, _a(VIOLET, 0.07))

	# Wobbling body blob with two horn spikes.
	var body := PackedVector2Array()
	var segments := 22
	for i in range(segments):
		var t := TAU * float(i) / float(segments)
		var r := 27.0 + sin(t * 3.0 + time * 4.2) * 2.6 + sin(t * 5.0 - time * 3.1) * 1.6
		var p := c + Vector2(cos(t) * r * 0.92, sin(t) * r * 1.08)
		body.append(p)
	ci.draw_colored_polygon(body, SHADOW_BODY)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(-20, -18), c + Vector2(-9, -24), c + Vector2(-24, -36 - sin(time * 3.0) * 2.0),
	]), SHADOW_BODY)
	ci.draw_colored_polygon(PackedVector2Array([
		c + Vector2(20, -18), c + Vector2(9, -24), c + Vector2(24, -36 - cos(time * 3.0) * 2.0),
	]), SHADOW_BODY)

	# Violet rim light on the upper edge so it separates from the dark ground.
	ci.draw_arc(c, 27.5, PI * 1.08, PI * 1.92, 24, _a(VIOLET, 0.75), 3.0, true)
	ci.draw_arc(c, 27.5, PI * 0.15, PI * 0.55, 14, _a(VIOLET, 0.30), 2.4, true)

	# Tendril claws reaching down/out, swaying.
	for i in range(-1, 2):
		var sway := sin(time * 4.6 + float(i) * 1.8) * 4.0
		var root := c + Vector2(float(i) * 15.0, 22)
		ci.draw_colored_polygon(PackedVector2Array([
			root + Vector2(-4.5, 0), root + Vector2(4.5, 0),
			root + Vector2(sway + float(i) * 5.0, 17.0),
		]), SHADOW_BODY)

	# Eyes: one red, one violet, angry slant; glow first, core second.
	var blink := 0.25 if _fract(time * 0.23) > 0.965 else 1.0
	for side_i in range(2):
		var sx := -10.0 if side_i == 0 else 10.0
		var eye_col := EYE_RED if side_i == 0 else VIOLET
		var eye := c + Vector2(sx, -6)
		ci.draw_circle(eye, 7.5, _a(eye_col, 0.22))
		ci.draw_colored_polygon(_ellipse_points(eye, Vector2(4.6, 3.4 * blink), 14, sx * 0.03), eye_col)
		ci.draw_circle(eye, 1.5, _a(CREAM, 0.9))
		ci.draw_line(eye + Vector2(-6, -8 if side_i == 0 else -5),
			eye + Vector2(6, -5 if side_i == 0 else -8), _a(VIOLET, 0.8), 2.6, true)

	# Jagged mouth.
	var mouth := PackedVector2Array()
	for i in range(7):
		var mx := -12.0 + float(i) * 4.0
		var my := 9.0 + (4.5 if i % 2 == 1 else 0.0) + sin(time * 5.0) * 0.8
		mouth.append(c + Vector2(mx, my))
	ci.draw_polyline(mouth, _a(EYE_RED, 0.85), 2.4, true)


# --- Firefly pickup ----------------------------------------------------------
## Pulsing mint/amber point with tiny flapping wings. `seed` must be stable
## per firefly so phase and tint do not flicker between frames.

static func draw_firefly(ci: CanvasItem, pos: Vector2, time: float, seed: float) -> void:
	var phase := seed * 6.2831
	var pulse := 0.5 + 0.5 * sin(time * 4.4 + phase)
	var tint := MINT.lerp(AMBER_BRIGHT, _hash01(seed * 3.17))
	var hover := Vector2(sin(time * 1.9 + phase) * 3.0, cos(time * 2.6 + phase) * 2.6)
	var c := pos + hover

	# Halo + sparkle cross that swells with the pulse.
	ci.draw_circle(c, 9.0 + pulse * 4.0, _a(tint, 0.08 + pulse * 0.08))
	ci.draw_circle(c, 5.5 + pulse * 2.5, _a(tint, 0.14 + pulse * 0.12))
	var spark := 7.0 + pulse * 5.0
	ci.draw_line(c + Vector2(-spark, 0), c + Vector2(spark, 0), _a(tint, 0.35 * pulse), 1.6, true)
	ci.draw_line(c + Vector2(0, -spark), c + Vector2(0, spark), _a(tint, 0.35 * pulse), 1.6, true)

	# Wings: translucent ellipses flapping fast.
	var flap := 0.45 + 0.55 * absf(sin(time * 17.0 + phase))
	for side_i in range(2):
		var sx := -1.0 if side_i == 0 else 1.0
		ci.draw_colored_polygon(_ellipse_points(
			c + Vector2(sx * 6.5, -4.5), Vector2(5.0 * flap + 1.5, 2.6), 12, sx * -0.55),
			_a(CREAM, 0.35))

	# Body: amber abdomen (the light), indigo head, mint rim dot.
	ci.draw_colored_polygon(_ellipse_points(c + Vector2(0, 1.5), Vector2(5.0, 6.2), 16),
		AMBER_BRIGHT.lerp(AMBER, pulse * 0.5))
	ci.draw_circle(c + Vector2(0, -4.6), 3.0, INDIGO_DEEP)
	ci.draw_circle(c + Vector2(-1.1, -5.2), 0.9, CREAM)
	ci.draw_circle(c + Vector2(1.1, -5.2), 0.9, CREAM)
	ci.draw_circle(c + Vector2(0, 2.5), 2.0 + pulse * 0.9, CREAM)
