extends SceneTree
## Autotest headless Putaran Lentera (QA independen).
##
## Jalankan dari root proyek:
##   godot --headless --path . --script res://tests/autotest.gd
## Sukses: cetak "AUTOTEST_PASS" + state akhir, exit 0.
## Gagal:  cetak "AUTOTEST_FAIL" + alasan tiap cek yang gagal, exit 1.
##
## Kontrak API root main scene (dari Mechanics):
##   get_state() -> Dictionary {score, lives, carrying, round, playing,
##                              player_pos, shadow_pos}
##   debug_collect() -> bool, debug_deliver() -> bool,
##   debug_hit(), reset_run(), start_run()
##
## Sengaja TIDAK memakai assert() telanjang: assert yang gagal menghentikan
## _initialize() sebelum quit() terpanggil dan proses headless jadi hang.
## Semua cek dihitung manual supaya exit code selalu berarti.

const MAIN_SCENE := "res://scenes/main.tscn"
const API_METHODS := [
	"get_state", "debug_collect", "debug_deliver",
	"debug_hit", "reset_run", "start_run",
]
## Toleransi posisi di luar viewport (mis. bayangan spawn persis di tepi arena).
## Asumsi: player_pos/shadow_pos adalah koordinat layar arena (origin kiri-atas).
const ARENA_MARGIN := 128.0

var _checks := 0
var _failures: Array[String] = []
var _last_state: Dictionary = {}


func _initialize() -> void:
	await _run()
	if _failures.is_empty():
		print("AUTOTEST_PASS checks=%d state=%s" % [_checks, str(_last_state)])
		quit(0)
	else:
		print("AUTOTEST_FAIL checks=%d failures=%d state=%s"
			% [_checks, _failures.size(), str(_last_state)])
		for reason in _failures:
			print("AUTOTEST_FAIL reason: ", reason)
		quit(1)


func _run() -> void:
	if not ResourceLoader.exists(MAIN_SCENE):
		_fail("scene tidak ditemukan: " + MAIN_SCENE)
		return
	var packed := load(MAIN_SCENE) as PackedScene
	if packed == null:
		_fail("gagal load PackedScene: " + MAIN_SCENE)
		return

	await process_frame  # root baru masuk tree setelah frame pertama
	var game: Node = packed.instantiate()
	root.add_child(game)
	await _wait_frames(5)

	for method_name in API_METHODS:
		_check(game.has_method(method_name), "API ada: " + str(method_name))
	if not _failures.is_empty():
		await _cleanup(game)
		return

	# --- Mulai: game harus masuk keadaan playing ---
	var state := _state(game)
	if not bool(state.get("playing", false)):
		game.call("start_run")
		await _wait_frames(3)
		state = _state(game)
	_check(bool(state.get("playing", false)), "playing true setelah start")

	var score0 := int(state.get("score", -999))
	var lives0 := int(state.get("lives", -999))
	var carrying0 := int(state.get("carrying", -999))
	_check(score0 >= 0, "score awal valid (>= 0), dapat %d" % score0)
	_check(lives0 > 0, "lives awal valid (> 0), dapat %d" % lives0)
	_check(carrying0 >= 0, "carrying awal valid (>= 0), dapat %d" % carrying0)
	_check_positions(state, "awal")

	# --- Ambil kunang-kunang: carrying naik ---
	var collected := bool(game.call("debug_collect"))
	await _wait_frames(2)
	state = _state(game)
	var carrying1 := int(state.get("carrying", -999))
	_check(collected, "debug_collect() return true")
	_check(carrying1 > carrying0,
		"carrying naik setelah collect (%d -> %d)" % [carrying0, carrying1])

	# --- Antar ke lentera: score naik, carrying turun ---
	var score_before_deliver := int(state.get("score", -999))
	var delivered := bool(game.call("debug_deliver"))
	await _wait_frames(2)
	state = _state(game)
	var score1 := int(state.get("score", -999))
	var carrying2 := int(state.get("carrying", -999))
	_check(delivered, "debug_deliver() return true")
	_check(score1 > score_before_deliver,
		"score naik setelah deliver (%d -> %d)" % [score_before_deliver, score1])
	_check(carrying2 < carrying1,
		"carrying turun setelah deliver (%d -> %d)" % [carrying1, carrying2])

	# --- Kena bayangan: lives turun ---
	var lives_before_hit := int(state.get("lives", -999))
	game.call("debug_hit")
	await _wait_frames(2)
	state = _state(game)
	var lives1 := int(state.get("lives", -999))
	_check(lives1 < lives_before_hit,
		"lives turun setelah hit (%d -> %d)" % [lives_before_hit, lives1])

	# --- Reset: score & lives kembali ke nilai awal run ---
	game.call("reset_run")
	await _wait_frames(3)
	state = _state(game)
	_check(int(state.get("score", -999)) == score0,
		"reset_run mengembalikan score awal (%d), dapat %d"
		% [score0, int(state.get("score", -999))])
	_check(int(state.get("lives", -999)) == lives0,
		"reset_run mengembalikan lives awal (%d), dapat %d"
		% [lives0, int(state.get("lives", -999))])
	_check_positions(state, "setelah reset")

	_last_state = state
	await _cleanup(game)


func _state(game: Node) -> Dictionary:
	var result: Variant = game.call("get_state")
	if result is Dictionary:
		_last_state = result
		return result
	_fail("get_state() tidak mengembalikan Dictionary, dapat: " + str(result))
	return {}


func _check_positions(state: Dictionary, label: String) -> void:
	var arena_size := root.get_visible_rect().size
	for key in ["player_pos", "shadow_pos"]:
		var raw: Variant = state.get(key, null)
		var pos := Vector2.INF
		if raw is Vector2:
			pos = raw
		elif raw is Vector2i:
			pos = Vector2(raw)
		_check(pos.is_finite(),
			"%s %s: posisi Vector2 finite, dapat %s" % [label, key, str(raw)])
		if pos.is_finite() and arena_size.x > 0.0 and arena_size.y > 0.0:
			var inside := (
				pos.x >= -ARENA_MARGIN and pos.x <= arena_size.x + ARENA_MARGIN
				and pos.y >= -ARENA_MARGIN and pos.y <= arena_size.y + ARENA_MARGIN
			)
			_check(inside,
				"%s %s: di dalam arena %s (+margin %d), dapat %s"
				% [label, key, str(arena_size), int(ARENA_MARGIN), str(pos)])


func _check(condition: bool, label: String) -> void:
	_checks += 1
	if condition:
		print("  ok   - ", label)
	else:
		_failures.append(label)
		print("  FAIL - ", label)


func _fail(reason: String) -> void:
	_checks += 1
	_failures.append(reason)
	print("  FAIL - ", reason)


func _wait_frames(count: int) -> void:
	for i in count:
		await process_frame


func _cleanup(game: Node) -> void:
	game.queue_free()
	await process_frame
