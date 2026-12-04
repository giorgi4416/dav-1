extends Node
## Global game state: progression, flags, settings, save/load, input map, scene flow.

const SAVE_PATH := "user://hymn_save.json"
const SETTINGS_PATH := "user://hymn_settings.json"
const VERSION := 1
const VERSION_NAME := "4.1"
const UNLOCKS_PATH := "user://hymn_unlocks.json"

signal state_changed
signal settings_changed

const ABILITY_NAMES := {
	"echo_step": "Echo Step",
	"toll_strike": "Toll Strike",
	"rising_verse": "Rising Verse",
	"edas_melody": "Eda's Melody",
}

var settings := {
	"music": 0.8, "sfx": 0.9, "controls_scale": 1.0, "controls_opacity": 0.65,
	"layout": 0, "haptics": true, "shake": true, "show_fps": false, "fixed_stick": false, "lang": "en",
}

var state := {}
var world: Node = null            # active World node (gameplay)
var pending_load := false
var playtime := 0.0
var in_gameplay := false
## Chapter Replay / Test Select run in a sandbox: an in-memory state that is NEVER written to the save slot.
var sandbox := false
var sandbox_label := ""
var _main_playtime := 0.0
## What the player has reached at least once (any save) — drives which chapters Chapter Replay offers.
var unlocks := {"regions": ["parish"], "bosses": [], "films": ["opening"]}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	_setup_translations()
	load_settings()
	reset_state()
	_load_unlocks()

func reset_state() -> void:
	state = {
		"version": VERSION,
		"room": "parish_outskirts", "spawn": "start", "spawn_pos": [-1, -1],
		"hp_max": 6, "res_max": 3, "flasks_max": 2,
		"abilities": [], "flags": {}, "items": [], "memories": [], "relics": [],
		"visited": [], "verses": 0, "bosses": [], "seen_cutscenes": [], "deaths": 0,
		"playtime": 0.0, "opened": [], "ending": "",
	}

# ------------------------------------------------------------------ queries
func has_ability(a: String) -> bool:
	return a in state.abilities

func grant_ability(a: String) -> void:
	if not has_ability(a):
		state.abilities.append(a)
		state_changed.emit()

func flag(f: String) -> bool:
	return state.flags.get(f, false)

func set_flag(f: String, v := true) -> void:
	state.flags[f] = v
	state_changed.emit()

func is_opened(id: String) -> bool:
	return id in state.opened

func mark_opened(id: String) -> void:
	if not is_opened(id):
		state.opened.append(id)

func boss_defeated(id: String) -> bool:
	return id in state.bosses

func has_item(id: String) -> bool:
	return id in state.items or id in state.memories or id in state.relics

func seen(cs: String) -> bool:
	return cs in state.seen_cutscenes

func mark_seen(cs: String) -> void:
	if not seen(cs):
		state.seen_cutscenes.append(cs)
	if cs == "prologue":
		unlock("films", "revelation")

func visit(room: String) -> void:
	if not room in state.visited:
		state.visited.append(room)
	var Rooms = load("res://scripts/data/rooms.gd")
	if Rooms.ROOMS.has(room):
		unlock("regions", Rooms.ROOMS[room].region)

## Records a chapter / guardian / film as reached. Ignored inside the sandbox, so replays never unlock anything.
func unlock(kind: String, id: String) -> void:
	if sandbox or id == "":
		return
	if not id in unlocks[kind]:
		unlocks[kind].append(id)
		_save_unlocks()

func is_unlocked(kind: String, id: String) -> bool:
	return id in unlocks[kind]

func _load_unlocks() -> void:
	if FileAccess.file_exists(UNLOCKS_PATH):
		var f := FileAccess.open(UNLOCKS_PATH, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text()) if f else null
		if typeof(data) == TYPE_DICTIONARY:
			for k in unlocks.keys():
				for v in data.get(k, []):
					if not v in unlocks[k]:
						unlocks[k].append(v)
	# players arriving from an older version: everything their save already reached is unlocked
	if has_save():
		var f2 := FileAccess.open(SAVE_PATH, FileAccess.READ)
		var sv = JSON.parse_string(f2.get_as_text()) if f2 else null
		if typeof(sv) == TYPE_DICTIONARY:
			var Rooms = load("res://scripts/data/rooms.gd")
			for r in sv.get("visited", []):
				if Rooms.ROOMS.has(r) and not Rooms.ROOMS[r].region in unlocks.regions:
					unlocks.regions.append(Rooms.ROOMS[r].region)
			for b in sv.get("bosses", []):
				if not b in unlocks.bosses:
					unlocks.bosses.append(b)
			if "prologue" in sv.get("seen_cutscenes", []) and "last_threshold" in sv.get("visited", []) and not "revelation" in unlocks.films:
				unlocks.films.append("revelation")
	_save_unlocks()

func _save_unlocks() -> void:
	var f := FileAccess.open(UNLOCKS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(unlocks))

func memory_count() -> int:
	return state.memories.size()

## The current goal, phrased for a player who has been away. Shown under the HUD and in the pause menu.
func objective() -> String:
	if not has_item("mem_lullaby"):
		if flag("bell_hint"):
			return tr("Find the golden memory of Eda in the Parish Square.")
		return tr("Follow the road east, into the Sunken Parish.")
	if not is_opened("gate_parish_nave"):
		return tr("Return to the great bell in the Nave of St. Ulme.")
	if not boss_defeated("abbess"):
		return tr("Climb the Nave to the Belfry. The Sanctum of Candles lies beyond.")
	if not boss_defeated("warden"):
		return tr("Cross the broken bridge east of the Sanctum. (Dodge in mid-air: Echo Step)")
	if not is_opened("gate_orchard_groves"):
		return tr("Ring the Silent Bell in the Groves of Ash with a Toll Strike.")
	if not boss_defeated("ondrel"):
		return tr("Descend the Drowned Stair. Find the Glass Basin.")
	if not boss_defeated("cantor"):
		return tr("Climb the high ledge of the Glass Basin into the Underchoir.")
	if not is_opened("seal"):
		return tr("Bring the four Verses to the Seal in the Crypt of Names.")
	return tr("Descend to the Heart of the Bell.")

## Where the current objective is: [room_id, legend spec or map char]. Used by the compass.
func objective_target() -> Array:
	if not has_item("mem_lullaby"): return ["parish_square", "memory:mem_lullaby"]
	if not is_opened("gate_parish_nave"): return ["parish_nave", "k"]
	if not boss_defeated("abbess"): return ["abbess_sanctum", "boss:abbess"]
	if not boss_defeated("warden"): return ["warden_garden", "boss:warden"]
	if not is_opened("gate_orchard_groves"): return ["orchard_groves", "b"]
	if not boss_defeated("ondrel"): return ["glass_basin", "boss:ondrel"]
	if not boss_defeated("cantor"): return ["cantor_apse", "boss:cantor"]
	if not is_opened("seal"): return ["parish_crypt", "D"]
	return ["bell_heart", "boss:hymn"]

# ------------------------------------------------------------------ save/load
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func save_game() -> void:
	if sandbox:
		return            # Chapter Replay / Test Select: progress here is never written to the save slot
	state.playtime = playtime
	var f := FileAccess.open(SAVE_PATH + ".tmp", FileAccess.WRITE)
	if f == null:
		push_warning("Save failed: %s" % FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(state))
	f.close()
	# write-then-rename so a crash mid-save never corrupts the slot
	DirAccess.rename_absolute(SAVE_PATH + ".tmp", SAVE_PATH)

func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var data = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		push_warning("Save file unreadable; ignoring.")
		return false
	reset_state()
	for k in data.keys():
		state[k] = data[k]
	# JSON numbers come back as floats
	for k in ["hp_max", "res_max", "flasks_max", "verses", "deaths"]:
		state[k] = int(state[k])
	playtime = float(state.get("playtime", 0.0))
	return true

func delete_save() -> void:
	if sandbox:
		return
	if has_save():
		DirAccess.remove_absolute(SAVE_PATH)

func save_settings() -> void:
	var f := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(settings))

func load_settings() -> void:
	if FileAccess.file_exists(SETTINGS_PATH):
		var f := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
		var data = JSON.parse_string(f.get_as_text()) if f else null
		if typeof(data) == TYPE_DICTIONARY:
			for k in data.keys():
				settings[k] = data[k]
	apply_settings()

func apply_settings() -> void:
	if has_node("/root/Audio"):
		get_node("/root/Audio").apply_volumes()
	var lang := String(settings.get("lang", "en"))
	if lang != "en" and lang != "ka":
		lang = "en"
		settings.lang = "en"
	TranslationServer.set_locale(lang)
	UiTheme.apply_lang()
	settings_changed.emit()

## Georgian is a Translation keyed by the English source text (scripts/data/lang_ka.gd).
## Controls translate their own text automatically; drawn text and story lines go through tr().
func _setup_translations() -> void:
	var KA = load("res://scripts/data/lang_ka.gd")
	var tr_ka := Translation.new()
	tr_ka.locale = "ka"
	for k in KA.T.keys():
		tr_ka.add_message(k, KA.T[k])
	TranslationServer.add_translation(tr_ka)

func set_setting(k: String, v) -> void:
	settings[k] = v
	apply_settings()
	save_settings()

# ------------------------------------------------------------------ flow
func _process(delta: float) -> void:
	if in_gameplay and not get_tree().paused:
		playtime += delta

func change_scene_to(path: String) -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	get_tree().change_scene_to_file(path)

func new_game() -> void:
	end_sandbox()
	reset_state()
	playtime = 0.0
	# the story begins with the opening film, which hands over to the World when it ends (or is skipped)
	change_scene_to("res://scenes/opening.tscn")

## Films replayed from the menu return to the title and never touch progress.
func play_film(id: String) -> void:
	end_sandbox()
	reset_state()
	set_flag("_replay_film")
	match id:
		"revelation": change_scene_to("res://scenes/prologue.tscn")
		_: change_scene_to("res://scenes/opening.tscn")

## Kept for older callers/tests: watch the revelation film again from the title.
func replay_prologue() -> void:
	play_film("revelation")

## The revelation film plays once in the story, at the Threshold of the Last Bell, then the World resumes
## from the in-memory state (nothing is saved by the detour).
func play_revelation_in_story() -> void:
	set_flag("_revelation_return")
	change_scene_to("res://scenes/prologue.tscn")

func continue_game() -> void:
	end_sandbox()
	if load_game():
		change_scene_to("res://scenes/world.tscn")
	else:
		new_game()

## Start a chapter/guardian/room from a prepared state. Nothing done inside is saved.
func start_sandbox(label: String, st: Dictionary) -> void:
	if not sandbox:
		_main_playtime = playtime
	sandbox = true
	sandbox_label = label
	reset_state()
	for k in st.keys():
		state[k] = st[k].duplicate(true) if st[k] is Array or st[k] is Dictionary else st[k]
	change_scene_to("res://scenes/world.tscn")

func end_sandbox() -> void:
	if sandbox:
		sandbox = false
		sandbox_label = ""
		playtime = _main_playtime
		reset_state()

func to_title() -> void:
	in_gameplay = false
	end_sandbox()
	change_scene_to("res://scenes/main.tscn")

## Leave the game cleanly: settings saved, music and sounds stopped, and a few frames for the audio server to
## release its playbacks before the process ends (quitting in the same frame leaked them at exit).
func quit_game(code := 0) -> void:
	save_settings()
	Audio.release_all()
	await get_tree().process_frame
	OS.delay_msec(150)            # real time, so the mixing thread runs at least once (frames can be instant)
	for i in 2:
		await get_tree().process_frame
	get_tree().quit(code)

func haptic(ms: int) -> void:
	if settings.haptics and OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)

func _notification(what: int) -> void:
	# Android: the activity is backgrounded/resumed. Pause the game and persist settings.
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_settings()
		if in_gameplay and world and world.has_method("request_pause"):
			world.request_pause()
			if what == NOTIFICATION_APPLICATION_PAUSED:
				world.autosave()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		# Android back button: open/close pause menu in gameplay
		if in_gameplay and world and world.has_method("toggle_pause"):
			world.toggle_pause()

# ------------------------------------------------------------------ input map
func _add_action(name: String, keys: Array, joy_buttons: Array = []) -> void:
	if not InputMap.has_action(name):
		InputMap.add_action(name, 0.2)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(name, e)
	for b in joy_buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(name, j)

func _setup_input() -> void:
	# Touch is the primary input (see ui/touch_controls.gd, which drives these same actions).
	# Keyboard/gamepad bindings exist only for desktop testing.
	_add_action("move_left", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT])
	_add_action("move_right", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT])
	_add_action("move_up", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP])
	_add_action("move_down", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN])
	_add_action("jump", [KEY_SPACE, KEY_K], [JOY_BUTTON_A])
	_add_action("attack", [KEY_J], [JOY_BUTTON_X])
	_add_action("dodge", [KEY_L, KEY_SHIFT], [JOY_BUTTON_B])
	_add_action("parry", [KEY_I], [JOY_BUTTON_LEFT_SHOULDER])
	_add_action("special", [KEY_U], [JOY_BUTTON_Y])
	_add_action("heal", [KEY_H], [JOY_BUTTON_RIGHT_SHOULDER])
	_add_action("interact", [KEY_E], [])
	_add_action("pause", [KEY_ESCAPE, KEY_P], [JOY_BUTTON_START])
	for a in ["move_left", "move_right", "move_up", "move_down"]:
		var ax := InputEventJoypadMotion.new()
		ax.axis = JOY_AXIS_LEFT_X if a in ["move_left", "move_right"] else JOY_AXIS_LEFT_Y
		ax.axis_value = -1.0 if a in ["move_left", "move_up"] else 1.0
		InputMap.action_add_event(a, ax)
