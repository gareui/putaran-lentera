extends Node2D
## Putaran Lentera — inti mekanik (satu loop, satu layar landscape 1280x720).
##
## Loop: ambil kunang-kunang (maks. bawa 3) -> antar ke lentera di tengah
## untuk skor -> bayangan mengejar dan makin cepat tiap putaran.
## Kena bayangan = nyawa -1, bawaan hilang, posisi reset + kebal singkat.
## Skor mencapai TARGET (15) = menang, lalu bisa LANJUT (tanpa ujung)
## atau MAIN LAGI. Nyawa habis = game over + MAIN LAGI.
##
## Visual arena/karakter digambar scripts/art.gd (class_name PutaranArt,
## fungsi static draw_arena/draw_lantern/draw_player/draw_shadow/
## draw_firefly). Script itu dimuat dinamis supaya mekanik tetap bisa
## dites sebelum art selesai; bila belum ada, dipakai gambar cadangan
## sederhana. HUD, analog, dan tombol DASH digambar di sini (seamless).
##
## API QA: get_state(), debug_collect(), debug_deliver(), debug_hit(),
## reset_run(), start_run().

const VIEW := Vector2(1280.0, 720.0)
const ARENA := Rect2(36.0, 76.0, 1208.0, 608.0)
const LANTERN_POS := Vector2(640.0, 380.0)
const LANTERN_R := 72.0 ## radius antar (jarak pusat pemain ke lentera)
const PLAYER_START := Vector2(640.0, 516.0)
const SHADOW_CORNERS: Array[Vector2] = [
	Vector2(128.0, 158.0), Vector2(1152.0, 158.0),
	Vector2(128.0, 602.0), Vector2(1152.0, 602.0),
]

const TARGET_SCORE := 15
const MAX_LIVES := 3
const MAX_CARRY := 3
const SCORE_PER_ROUND := 5 ## putaran naik tiap 5 skor

const PLAYER_R := 22.0
const PLAYER_SPEED := 288.0
const CARRY_SLOW := 10.0 ## kecepatan turun per kunang-kunang dibawa
const DASH_SPEED := 680.0
const DASH_TIME := 0.16
const DASH_COOLDOWN := 1.15
const DASH_INVULN := 0.22

const SHADOW_R := 26.0
const SHADOW_SPEED_BASE := 176.0
const SHADOW_SPEED_PER_ROUND := 22.0
const SHADOW_SPEED_PER_SCORE := 1.5
const SHADOW_SPEED_MAX := 302.0
const SHADOW_TURN_RATE := 4.54 ## rad/detik (~260 derajat/detik, bisa dikecoh)
const HIT_DIST := 42.0
const HIT_INVULN := 2.0

const FIREFLY_TARGET := 5 ## kunang-kunang selalu segini di arena
const FIREFLY_RESPAWN := 0.7
const COLLECT_DIST := 40.0

const ANALOG_R := 64.0
const ANALOG_IDLE_POS := Vector2(150.0, 572.0)
const DASH_CENTER := Vector2(1140.0, 572.0)
const DASH_R := 60.0
const NO_POINTER := -100
const MOUSE_POINTER := -1

const PANEL_RECT := Rect2(420.0, 218.0, 440.0, 284.0)
const BTN_LANJUT := Rect2(452.0, 408.0, 176.0, 56.0)
const BTN_LAGI_WIN := Rect2(652.0, 408.0, 176.0, 56.0)
const BTN_LAGI_OVER := Rect2(552.0, 408.0, 176.0, 56.0)

const ART_PATH := "res://scripts/art.gd"

const COL_CREAM := Color(1.0, 0.93, 0.78)
const COL_AMBER := Color(1.0, 0.72, 0.25)
const COL_CORAL := Color(1.0, 0.42, 0.38)
const COL_MUTED := Color(0.78, 0.8, 0.92, 0.75)
const COL_PANEL := Color(0.07, 0.08, 0.17, 0.94)

enum State { PLAY, WIN, OVER }

var state: State = State.PLAY
var score := 0
var lives := MAX_LIVES
var carrying := 0
var won := false

var player_pos := PLAYER_START
var player_vel := Vector2.ZERO
var facing := Vector2.UP
var shadow_pos := SHADOW_CORNERS[0]
var shadow_dir := Vector2.RIGHT

var fireflies: Array[Dictionary] = [] ## {pos: Vector2, seed: float}
var particles: Array[Dictionary] = []
var floaters: Array[Dictionary] = []

var time := 0.0
var dash_t := 0.0
var dash_cd := 0.0
var dash_dir := Vector2.UP
var invuln_t := 0.0
var shadow_slow_t := 0.0
var spawn_t := 0.0
var lantern_pulse := 0.0
var hit_flash := 0.0
var shake_t := 0.0
var hint_text := ""
var hint_t := 0.0
var banner_text := ""
var banner_t := 0.0

var analog_id := NO_POINTER
var analog_base := ANALOG_IDLE_POS
var analog_knob := ANALOG_IDLE_POS
var analog_vec := Vector2.ZERO
var dash_pointer_id := NO_POINTER

var font: Font
var panel_style: StyleBoxFlat
var button_primary_style: StyleBoxFlat
var button_secondary_style: StyleBoxFlat
var art_script: GDScript
var art_methods: Dictionary = {}

var audio_players: Array[AudioStreamPlayer] = []
var audio_idx := 0
var sounds: Dictionary = {}


func _ready() -> void:
	font = ThemeDB.fallback_font
	panel_style = StyleBoxFlat.new()
	panel_style.bg_color = COL_PANEL
	panel_style.border_color = Color(COL_AMBER, 0.85)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(18)
	button_primary_style = StyleBoxFlat.new()
	button_primary_style.bg_color = COL_AMBER
	button_primary_style.border_color = COL_AMBER
	button_primary_style.set_border_width_all(2)
	button_primary_style.set_corner_radius_all(14)
	button_secondary_style = StyleBoxFlat.new()
	button_secondary_style.bg_color = Color(1.0, 1.0, 1.0, 0.06)
	button_secondary_style.border_color = COL_AMBER
	button_secondary_style.set_border_width_all(2)
	button_secondary_style.set_corner_radius_all(14)
	_load_art()
	_init_audio()
	start_run()
	if "--screenshot" in OS.get_cmdline_user_args():
		_take_screenshot()


func _take_screenshot() -> void:
	# Mode bukti visual: keadaan deterministik lalu simpan PNG dan keluar.
	debug_collect()
	debug_collect()
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	var args := OS.get_cmdline_user_args()
	var idx := args.find("--screenshot")
	var path := "user://screenshot.png"
	if idx >= 0 and idx + 1 < args.size():
		path = args[idx + 1]
	var err := img.save_png(path)
	print("SHOT_", "OK " if err == OK else "FAIL ", img.get_size(), " ", path)
	get_tree().quit(0 if err == OK else 1)


# ---------------------------------------------------------------- API QA

func get_state() -> Dictionary:
	return {
		"score": score,
		"lives": lives,
		"carrying": carrying,
		"round": current_round(),
		"playing": state == State.PLAY,
		"player_pos": player_pos,
		"shadow_pos": shadow_pos,
	}


## Paksa ambil satu kunang-kunang (menghapus yang terdekat bila ada).
func debug_collect() -> bool:
	if state != State.PLAY or carrying >= MAX_CARRY:
		return false
	if not fireflies.is_empty():
		var nearest := 0
		var best := INF
		for i in fireflies.size():
			var d := player_pos.distance_squared_to(fireflies[i]["pos"])
			if d < best:
				best = d
				nearest = i
		fireflies.remove_at(nearest)
		spawn_t = FIREFLY_RESPAWN
	carrying += 1
	return true


## Paksa antar semua bawaan ke lentera.
func debug_deliver() -> bool:
	if state != State.PLAY or carrying <= 0:
		return false
	_deliver()
	return true


## Paksa kena bayangan (menembus masa kebal, khusus QA).
func debug_hit() -> void:
	_apply_hit(true)


func reset_run() -> void:
	start_run()


func start_run() -> void:
	score = 0
	lives = MAX_LIVES
	carrying = 0
	won = false
	state = State.PLAY
	player_pos = PLAYER_START
	player_vel = Vector2.ZERO
	facing = Vector2.UP
	shadow_pos = SHADOW_CORNERS[randi() % 2] ## sudut atas, jauh dari pemain
	shadow_dir = (player_pos - shadow_pos).normalized()
	fireflies.clear()
	for i in FIREFLY_TARGET:
		_spawn_firefly()
	particles.clear()
	floaters.clear()
	dash_t = 0.0
	dash_cd = 0.0
	invuln_t = 0.0
	shadow_slow_t = 0.0
	spawn_t = 0.0
	lantern_pulse = 0.0
	hit_flash = 0.0
	shake_t = 0.0
	banner_t = 0.0
	_clear_pointers()
	_show_hint("Ambil kunang-kunang, antar ke lentera", 4.0)
	queue_redraw()


func current_round() -> int:
	return 1 + int(score / float(SCORE_PER_ROUND))


# ---------------------------------------------------------------- proses

func _process(delta: float) -> void:
	time += delta
	lantern_pulse = maxf(0.0, lantern_pulse - delta * 1.8)
	hit_flash = maxf(0.0, hit_flash - delta * 2.4)
	shake_t = maxf(0.0, shake_t - delta)
	hint_t = maxf(0.0, hint_t - delta)
	banner_t = maxf(0.0, banner_t - delta)
	_update_particles(delta)
	_update_floaters(delta)
	if state == State.PLAY:
		_step_play(delta)
	queue_redraw()


func _step_play(delta: float) -> void:
	dash_cd = maxf(0.0, dash_cd - delta)
	invuln_t = maxf(0.0, invuln_t - delta)
	shadow_slow_t = maxf(0.0, shadow_slow_t - delta)

	# --- gerak pemain ---
	var input_vec := _input_vector()
	if input_vec.length() > 0.12:
		facing = input_vec.normalized()
	if dash_t > 0.0:
		dash_t -= delta
		player_vel = dash_dir * DASH_SPEED
		_spawn_particle(player_pos, -dash_dir * 40.0, 0.32,
			Color(COL_AMBER, 0.55), 13.0)
	else:
		var speed := PLAYER_SPEED - CARRY_SLOW * float(carrying)
		var target := input_vec * speed
		player_vel = player_vel.lerp(target, 1.0 - exp(-14.0 * delta))
	player_pos += player_vel * delta
	player_pos = _clamp_arena(player_pos, PLAYER_R)

	# --- bayangan mengejar, belokan terbatas supaya bisa dikecoh ---
	var to_player := player_pos - shadow_pos
	if to_player.length() > 1.0:
		var want := to_player.angle()
		var turn := clampf(angle_difference(shadow_dir.angle(), want),
			-SHADOW_TURN_RATE * delta, SHADOW_TURN_RATE * delta)
		shadow_dir = Vector2.from_angle(shadow_dir.angle() + turn)
	var shadow_speed := minf(SHADOW_SPEED_MAX,
		SHADOW_SPEED_BASE
		+ SHADOW_SPEED_PER_ROUND * float(current_round() - 1)
		+ SHADOW_SPEED_PER_SCORE * float(score))
	if shadow_slow_t > 0.0:
		shadow_speed *= 0.45
	shadow_pos = _clamp_arena(shadow_pos + shadow_dir * shadow_speed * delta,
		SHADOW_R)

	# --- kunang-kunang: spawn ulang + pungut ---
	if fireflies.size() < FIREFLY_TARGET:
		spawn_t -= delta
		if spawn_t <= 0.0:
			_spawn_firefly()
			spawn_t = FIREFLY_RESPAWN
	for i in range(fireflies.size() - 1, -1, -1):
		if player_pos.distance_to(fireflies[i]["pos"]) <= COLLECT_DIST:
			if carrying < MAX_CARRY:
				_collect(i)
			elif hint_t <= 0.0:
				_show_hint("Penuh — antar ke lentera", 1.6)

	# --- antar ke lentera ---
	if carrying > 0 and player_pos.distance_to(LANTERN_POS) <= LANTERN_R + 6.0:
		_deliver()

	# --- kena bayangan ---
	if state == State.PLAY and invuln_t <= 0.0 and dash_t <= 0.0 \
			and player_pos.distance_to(shadow_pos) <= HIT_DIST:
		_apply_hit(false)


func _input_vector() -> Vector2:
	if analog_id != NO_POINTER and analog_vec.length() > 0.14:
		return analog_vec.limit_length(1.0)
	var v := Vector2.ZERO
	if Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT):
		v.x -= 1.0
	if Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT):
		v.x += 1.0
	if Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP):
		v.y -= 1.0
	if Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN):
		v.y += 1.0
	if v == Vector2.ZERO:
		var joy := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X),
			Input.get_joy_axis(0, JOY_AXIS_LEFT_Y))
		if joy.length() > 0.18:
			v = joy
	return v.limit_length(1.0)


func _collect(index: int) -> void:
	var pos: Vector2 = fireflies[index]["pos"]
	fireflies.remove_at(index)
	spawn_t = FIREFLY_RESPAWN
	carrying += 1
	hint_t = minf(hint_t, 0.4)
	_burst(pos, COL_AMBER, 8, 90.0, 4.0, 0.4)
	_play_sound("collect%d" % carrying)


func _deliver() -> void:
	var round_before := current_round()
	var n := carrying
	carrying = 0
	score += n
	lantern_pulse = 1.0
	_burst(LANTERN_POS, COL_AMBER, 22, 190.0, 5.0, 0.7)
	_add_floater(LANTERN_POS + Vector2(0.0, -86.0), "+%d" % n, COL_AMBER, 40)
	# Cahaya lentera mendorong bayangan mundur + memperlambatnya sesaat.
	var away := (shadow_pos - LANTERN_POS).normalized()
	shadow_pos = _clamp_arena(shadow_pos + away * 72.0, SHADOW_R)
	shadow_slow_t = 0.8
	_play_sound("deliver")
	if score >= TARGET_SCORE and not won:
		won = true
		state = State.WIN
		_clear_pointers()
		_play_sound("win")
	elif current_round() > round_before:
		banner_text = "Putaran %d" % current_round()
		banner_t = 1.3


func _apply_hit(forced: bool) -> void:
	if state != State.PLAY:
		return
	if not forced and invuln_t > 0.0:
		return
	lives -= 1
	carrying = 0
	dash_t = 0.0
	hit_flash = 1.0
	shake_t = 0.35
	_burst(player_pos, COL_CORAL, 16, 170.0, 5.0, 0.55)
	_clear_pointers()
	if lives <= 0:
		lives = 0
		state = State.OVER
		_play_sound("over")
		return
	_play_sound("hit")
	player_pos = PLAYER_START
	player_vel = Vector2.ZERO
	facing = Vector2.UP
	shadow_pos = _farthest_corner(player_pos)
	shadow_dir = (player_pos - shadow_pos).normalized()
	invuln_t = HIT_INVULN


func _continue_run() -> void:
	state = State.PLAY
	invuln_t = maxf(invuln_t, 1.0)
	shadow_pos = _farthest_corner(player_pos)
	shadow_dir = (player_pos - shadow_pos).normalized()
	banner_text = "Putaran %d" % current_round()
	banner_t = 1.3


func _try_dash() -> void:
	if state != State.PLAY or dash_cd > 0.0 or dash_t > 0.0:
		return
	var input_vec := _input_vector()
	dash_dir = input_vec.normalized() if input_vec.length() > 0.12 else facing
	dash_t = DASH_TIME
	dash_cd = DASH_COOLDOWN
	invuln_t = maxf(invuln_t, DASH_INVULN)
	_play_sound("dash")


func _spawn_firefly() -> void:
	var pos := LANTERN_POS
	for attempt in 28:
		pos = Vector2(
			randf_range(ARENA.position.x + 56.0, ARENA.end.x - 56.0),
			randf_range(ARENA.position.y + 56.0, ARENA.end.y - 56.0))
		if pos.distance_to(player_pos) < 170.0:
			continue
		if pos.distance_to(LANTERN_POS) < 150.0:
			continue
		if pos.distance_to(shadow_pos) < 150.0:
			continue
		var crowded := false
		for f in fireflies:
			if pos.distance_to(f["pos"]) < 76.0:
				crowded = true
				break
		if not crowded:
			break
	fireflies.append({"pos": pos, "seed": randf() * 100.0})


func _farthest_corner(from: Vector2) -> Vector2:
	var best := SHADOW_CORNERS[0]
	for corner in SHADOW_CORNERS:
		if corner.distance_to(from) > best.distance_to(from):
			best = corner
	return best


func _clamp_arena(pos: Vector2, margin: float) -> Vector2:
	return Vector2(
		clampf(pos.x, ARENA.position.x + margin, ARENA.end.x - margin),
		clampf(pos.y, ARENA.position.y + margin, ARENA.end.y - margin))


func _show_hint(text: String, seconds: float) -> void:
	hint_text = text
	hint_t = seconds


# ---------------------------------------------------------------- input

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_pointer(event.index, event.position, event.pressed)
	elif event is InputEventScreenDrag:
		_pointer_drag(event.index, event.position)
	elif event is InputEventMouseButton \
			and event.button_index == MOUSE_BUTTON_LEFT:
		_pointer(MOUSE_POINTER, event.position, event.pressed)
	elif event is InputEventMouseMotion and analog_id == MOUSE_POINTER:
		_pointer_drag(MOUSE_POINTER, event.position)
	elif event is InputEventKey and event.pressed and not event.echo:
		_key(event.keycode)


func _key(keycode: Key) -> void:
	match state:
		State.PLAY:
			if keycode == KEY_SPACE or keycode == KEY_SHIFT:
				_try_dash()
		State.WIN:
			if keycode == KEY_SPACE or keycode == KEY_ENTER \
					or keycode == KEY_KP_ENTER:
				_continue_run()
			elif keycode == KEY_R:
				start_run()
		State.OVER:
			if keycode == KEY_SPACE or keycode == KEY_ENTER \
					or keycode == KEY_KP_ENTER or keycode == KEY_R:
				start_run()


func _pointer(id: int, pos: Vector2, pressed: bool) -> void:
	if not pressed:
		if id == analog_id:
			analog_id = NO_POINTER
			analog_vec = Vector2.ZERO
			analog_base = ANALOG_IDLE_POS
			analog_knob = ANALOG_IDLE_POS
		if id == dash_pointer_id:
			dash_pointer_id = NO_POINTER
		return
	if state == State.WIN:
		if BTN_LANJUT.has_point(pos):
			_continue_run()
		elif BTN_LAGI_WIN.has_point(pos):
			start_run()
		return
	if state == State.OVER:
		if BTN_LAGI_OVER.has_point(pos):
			start_run()
		return
	if pos.distance_to(DASH_CENTER) <= DASH_R + 16.0:
		dash_pointer_id = id
		_try_dash()
	elif analog_id == NO_POINTER and pos.x < VIEW.x * 0.5 and pos.y > 190.0:
		# Analog melayang: muncul di titik sentuh separuh kiri layar.
		analog_id = id
		analog_base = Vector2(clampf(pos.x, 92.0, 548.0),
			clampf(pos.y, 300.0, 628.0))
		analog_knob = analog_base
		analog_vec = Vector2.ZERO


func _pointer_drag(id: int, pos: Vector2) -> void:
	if id != analog_id:
		return
	var offset := pos - analog_base
	analog_knob = analog_base + offset.limit_length(ANALOG_R)
	analog_vec = (offset / ANALOG_R).limit_length(1.0)


func _clear_pointers() -> void:
	analog_id = NO_POINTER
	analog_vec = Vector2.ZERO
	analog_base = ANALOG_IDLE_POS
	analog_knob = ANALOG_IDLE_POS
	dash_pointer_id = NO_POINTER


# ---------------------------------------------------------------- gambar

func _load_art() -> void:
	if not ResourceLoader.exists(ART_PATH):
		return
	var res: Resource = load(ART_PATH)
	if res is GDScript:
		art_script = res
		for method in art_script.get_script_method_list():
			art_methods[str(method.get("name", ""))] = true


func _art(method: String, args: Array) -> bool:
	if art_script == null or not art_methods.has(method):
		return false
	art_script.callv(method, args)
	return true


func _draw() -> void:
	if font == null:
		font = ThemeDB.fallback_font
	var offset := Vector2.ZERO
	if shake_t > 0.0:
		var amp := 11.0 * shake_t / 0.35
		offset = Vector2(randf_range(-amp, amp), randf_range(-amp, amp))
	draw_set_transform(offset, 0.0, Vector2.ONE)

	if not _art("draw_arena", [self, ARENA, time]):
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.05, 0.06, 0.13))
		draw_rect(ARENA, Color(0.09, 0.1, 0.2))
		draw_rect(ARENA, Color(COL_AMBER, 0.35), false, 2.0)

	# Lingkaran antar lentera, sangat tipis.
	draw_arc(LANTERN_POS, LANTERN_R + 6.0, 0.0, TAU, 64,
		Color(COL_AMBER, 0.16 + 0.2 * lantern_pulse), 2.0, true)
	if not _art("draw_lantern", [self, LANTERN_POS, LANTERN_R, time,
			lantern_pulse]):
		draw_circle(LANTERN_POS, 46.0 + 14.0 * lantern_pulse,
			Color(COL_AMBER, 0.16))
		draw_circle(LANTERN_POS, 24.0, Color(COL_AMBER, 0.9))
		draw_circle(LANTERN_POS, 12.0, COL_CREAM)

	for f in fireflies:
		var p: Vector2 = f["pos"]
		p.y += sin(time * 2.4 + float(f["seed"])) * 5.0
		if not _art("draw_firefly", [self, p, time, float(f["seed"])]):
			draw_circle(p, 13.0, Color(COL_AMBER, 0.22))
			draw_circle(p, 5.0, COL_CREAM)

	if not _art("draw_shadow", [self, shadow_pos, time]):
		draw_circle(shadow_pos, SHADOW_R, Color(0.13, 0.08, 0.24, 0.95))
		draw_circle(shadow_pos + Vector2(-8.0, -4.0), 3.5, COL_CORAL)
		draw_circle(shadow_pos + Vector2(8.0, -4.0), 3.5, COL_CORAL)

	# Kunang-kunang bawaan mengorbit pemain.
	for i in carrying:
		var angle := time * 2.7 + TAU * float(i) / float(MAX_CARRY)
		var p := player_pos + Vector2(cos(angle) * 38.0,
			sin(angle) * 22.0 - 8.0)
		draw_circle(p, 11.0, Color(COL_AMBER, 0.25))
		draw_circle(p, 4.5, COL_CREAM)

	# Petunjuk arah pulang saat membawa kunang-kunang.
	if state == State.PLAY and carrying > 0:
		var to_lantern := (LANTERN_POS - player_pos).normalized()
		var tip := player_pos + to_lantern * 52.0
		var side := to_lantern.orthogonal() * 9.0
		var alpha := 0.55 + 0.3 * sin(time * 5.0)
		draw_colored_polygon(PackedVector2Array([
			tip, tip - to_lantern * 18.0 + side,
			tip - to_lantern * 18.0 - side]), Color(COL_AMBER, alpha))

	if not _art("draw_player", [self, player_pos, facing, dash_t > 0.0,
			invuln_t > 0.0, time]):
		var blink := invuln_t > 0.0 and int(time * 10.0) % 2 == 0
		var body := Color(COL_CREAM, 0.35 if blink else 1.0)
		draw_circle(player_pos, PLAYER_R, body)
		draw_circle(player_pos + facing * 10.0, 7.0, COL_AMBER)
	if invuln_t > 0.0 and state == State.PLAY:
		draw_arc(player_pos, PLAYER_R + 9.0, 0.0, TAU, 40,
			Color(COL_CREAM, 0.35), 2.0, true)

	_draw_particles()
	_draw_floaters()
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

	if hit_flash > 0.0:
		draw_rect(Rect2(Vector2.ZERO, VIEW), Color(COL_CORAL, hit_flash * 0.2))

	_draw_hud()
	if state == State.PLAY:
		_draw_controls()
	if banner_t > 0.0 and state == State.PLAY:
		_draw_centered(banner_text, Vector2(VIEW.x * 0.5, 148.0), 44,
			Color(COL_CREAM, minf(1.0, banner_t)))
	if hint_t > 0.0 and state == State.PLAY:
		_draw_centered(hint_text, Vector2(VIEW.x * 0.5, 106.0), 23,
			Color(COL_CREAM, minf(1.0, hint_t) * 0.92))
	if state != State.PLAY:
		_draw_overlay()


func _draw_hud() -> void:
	for i in MAX_LIVES:
		_draw_heart(Vector2(52.0 + 42.0 * float(i), 38.0), 15.0,
			i < lives)
	_draw_text("Putaran %d" % current_round(), Vector2(36.0, 70.0), 20,
		COL_MUTED)
	_draw_centered("%d / %d" % [score, TARGET_SCORE],
		Vector2(VIEW.x * 0.5, 44.0), 38, COL_CREAM)
	for i in MAX_CARRY:
		var p := Vector2(1136.0 + 44.0 * float(i), 40.0)
		if i < carrying:
			draw_circle(p, 16.0, Color(COL_AMBER, 0.28))
			draw_circle(p, 8.0, COL_AMBER)
			draw_circle(p, 3.5, COL_CREAM)
		else:
			draw_arc(p, 8.0, 0.0, TAU, 24, Color(COL_MUTED, 0.5), 2.0, true)


func _draw_heart(center: Vector2, size: float, filled: bool) -> void:
	var col := COL_CORAL if filled else Color(COL_MUTED, 0.28)
	draw_circle(center + Vector2(-size * 0.45, -size * 0.25), size * 0.52, col)
	draw_circle(center + Vector2(size * 0.45, -size * 0.25), size * 0.52, col)
	draw_colored_polygon(PackedVector2Array([
		center + Vector2(-size * 0.92, -size * 0.05),
		center + Vector2(size * 0.92, -size * 0.05),
		center + Vector2(0.0, size * 1.05)]), col)


func _draw_controls() -> void:
	# Analog kiri (melayang saat disentuh, redup saat diam).
	var active := analog_id != NO_POINTER
	draw_circle(analog_base, ANALOG_R,
		Color(1.0, 1.0, 1.0, 0.07 if active else 0.04))
	draw_arc(analog_base, ANALOG_R, 0.0, TAU, 48,
		Color(COL_CREAM, 0.32 if active else 0.16), 2.0, true)
	draw_circle(analog_knob, 27.0,
		Color(COL_CREAM, 0.34 if active else 0.16))
	draw_arc(analog_knob, 27.0, 0.0, TAU, 36,
		Color(COL_CREAM, 0.4 if active else 0.2), 2.0, true)

	# Tombol DASH kanan bawah; cincin = cooldown menyapu.
	var ready := dash_cd <= 0.0
	var pressed := dash_pointer_id != NO_POINTER
	draw_circle(DASH_CENTER, DASH_R, Color(0.05, 0.06, 0.13, 0.42))
	if ready:
		var pulse := 0.65 + 0.3 * sin(time * 4.0)
		draw_arc(DASH_CENTER, DASH_R, 0.0, TAU, 56,
			Color(COL_AMBER, pulse), 4.0, true)
	else:
		var frac := 1.0 - dash_cd / DASH_COOLDOWN
		draw_arc(DASH_CENTER, DASH_R, -PI * 0.5,
			-PI * 0.5 + TAU * frac, 56, Color(COL_AMBER, 0.75), 4.0, true)
	_draw_centered("DASH", DASH_CENTER, 23,
		Color(COL_CREAM, 1.0 if ready or pressed else 0.55))


func _draw_overlay() -> void:
	draw_rect(Rect2(Vector2.ZERO, VIEW), Color(0.02, 0.02, 0.06, 0.5))
	draw_style_box(panel_style, PANEL_RECT)
	if state == State.WIN:
		_draw_centered("Lentera Menyala!", Vector2(VIEW.x * 0.5, 292.0),
			42, COL_AMBER)
		_draw_centered("Skor %d" % score, Vector2(VIEW.x * 0.5, 348.0),
			30, COL_CREAM)
		_draw_button(BTN_LANJUT, "LANJUT", true)
		_draw_button(BTN_LAGI_WIN, "MAIN LAGI", false)
	else:
		_draw_centered("Lentera Padam", Vector2(VIEW.x * 0.5, 292.0),
			42, COL_CREAM)
		_draw_centered("Skor %d" % score, Vector2(VIEW.x * 0.5, 348.0),
			30, COL_AMBER)
		_draw_button(BTN_LAGI_OVER, "MAIN LAGI", true)


func _draw_button(rect: Rect2, label: String, primary: bool) -> void:
	draw_style_box(button_primary_style if primary
		else button_secondary_style, rect)
	_draw_centered(label, rect.get_center(), 24,
		Color(0.12, 0.08, 0.02) if primary else COL_CREAM)


func _draw_text(text: String, pos: Vector2, size: int, color: Color) -> void:
	draw_string(font, pos + Vector2(1.5, 1.5), text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, Color(0.0, 0.0, 0.0, 0.45))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, size, color)


func _draw_centered(text: String, center: Vector2, size: int,
		color: Color) -> void:
	var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0,
		size).x
	_draw_text(text, Vector2(center.x - w * 0.5, center.y + size * 0.36),
		size, color)


# ---------------------------------------------------------------- partikel

func _spawn_particle(pos: Vector2, vel: Vector2, life: float,
		color: Color, size: float) -> void:
	if particles.size() > 220:
		return
	particles.append({"pos": pos, "vel": vel, "life": life,
		"max_life": life, "color": color, "size": size})


func _burst(pos: Vector2, color: Color, count: int, speed: float,
		size: float, life: float) -> void:
	for i in count:
		var dir := Vector2.from_angle(randf() * TAU)
		_spawn_particle(pos, dir * speed * randf_range(0.3, 1.0),
			life * randf_range(0.6, 1.1), color, size * randf_range(0.6, 1.3))


func _update_particles(delta: float) -> void:
	for i in range(particles.size() - 1, -1, -1):
		var p := particles[i]
		p["life"] = float(p["life"]) - delta
		if float(p["life"]) <= 0.0:
			particles.remove_at(i)
			continue
		p["vel"] = (p["vel"] as Vector2) * exp(-3.2 * delta)
		p["pos"] = (p["pos"] as Vector2) + (p["vel"] as Vector2) * delta
		particles[i] = p


func _draw_particles() -> void:
	for p in particles:
		var frac := float(p["life"]) / float(p["max_life"])
		var col: Color = p["color"]
		col.a *= frac
		draw_circle(p["pos"], float(p["size"]) * (0.4 + 0.6 * frac), col)


func _add_floater(pos: Vector2, text: String, color: Color,
		size: int) -> void:
	floaters.append({"pos": pos, "text": text, "life": 1.0,
		"color": color, "size": size})


func _update_floaters(delta: float) -> void:
	for i in range(floaters.size() - 1, -1, -1):
		var f := floaters[i]
		f["life"] = float(f["life"]) - delta
		if float(f["life"]) <= 0.0:
			floaters.remove_at(i)
			continue
		f["pos"] = (f["pos"] as Vector2) + Vector2(0.0, -46.0) * delta
		floaters[i] = f


func _draw_floaters() -> void:
	for f in floaters:
		var col: Color = f["color"]
		col.a = minf(1.0, float(f["life"]) * 1.6)
		_draw_centered(f["text"], f["pos"], int(f["size"]), col)


# ---------------------------------------------------------------- audio
## Suara prosedural sine lembut (tanpa hiss/noise), volume rendah.

func _init_audio() -> void:
	for i in 6:
		var player := AudioStreamPlayer.new()
		player.volume_db = -15.0
		add_child(player)
		audio_players.append(player)
	sounds["collect1"] = _make_tone([[740.0, 1100.0, 0.1, 0.45]])
	sounds["collect2"] = _make_tone([[880.0, 1320.0, 0.1, 0.45]])
	sounds["collect3"] = _make_tone([[1040.0, 1560.0, 0.12, 0.45]])
	sounds["deliver"] = _make_tone([
		[660.0, 660.0, 0.08, 0.4], [880.0, 880.0, 0.08, 0.4],
		[1320.0, 1320.0, 0.16, 0.42]])
	sounds["dash"] = _make_tone([[320.0, 720.0, 0.14, 0.22]])
	sounds["hit"] = _make_tone([[220.0, 70.0, 0.28, 0.6]])
	sounds["win"] = _make_tone([
		[660.0, 660.0, 0.1, 0.4], [880.0, 880.0, 0.1, 0.4],
		[1100.0, 1100.0, 0.1, 0.4], [1320.0, 1560.0, 0.24, 0.45]])
	sounds["over"] = _make_tone([
		[392.0, 392.0, 0.16, 0.4], [330.0, 330.0, 0.16, 0.4],
		[262.0, 196.0, 0.32, 0.42]])


func _make_tone(notes: Array) -> AudioStreamWAV:
	const RATE := 22050
	var total := 0
	for note in notes:
		total += int(float(note[2]) * RATE)
	var data := PackedByteArray()
	data.resize(total * 2)
	var cursor := 0
	for note in notes:
		var count := int(float(note[2]) * RATE)
		var phase := 0.0
		for i in count:
			var frac := float(i) / float(maxi(count, 1))
			var freq := lerpf(float(note[0]), float(note[1]), frac)
			phase += TAU * freq / float(RATE)
			var attack := minf(1.0, float(i) / (0.008 * RATE))
			var env := attack * pow(1.0 - frac, 1.4)
			var sample := sin(phase) * float(note[3]) * env
			data.encode_s16(cursor * 2, int(clampf(sample, -1.0, 1.0) * 32767.0))
			cursor += 1
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = RATE
	stream.stereo = false
	stream.data = data
	return stream


func _play_sound(sound_name: String) -> void:
	if not sounds.has(sound_name) or audio_players.is_empty():
		return
	var player := audio_players[audio_idx]
	audio_idx = (audio_idx + 1) % audio_players.size()
	player.stream = sounds[sound_name]
	player.play()
