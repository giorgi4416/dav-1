extends Node
## 4.0 suite: title menu, NEW GAME bell sequence (+ skip), opening film (+ skip), CONTINUE, CHAPTER REPLAY
## isolation (the save file must stay byte-identical), locked chapters, guardian replay, film replay,
## TEST SELECT visibility, the revelation film at the Last Threshold, the Vigil shrine states and the
## live language switch.  Run: godot --headless -- menutest
const Chapters = preload("res://scripts/data/chapters.gd")
var fails := 0
var passes := 0

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _run()
	print("==== MENUTEST DONE: %d passed, %d failed ====" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

func check(c: bool, what: String) -> void:
	if c: passes += 1; print("PASS ", what)
	else: fails += 1; print("FAIL ", what)

func secs(s: float) -> void:
	await get_tree().create_timer(s).timeout

func until(cond: Callable, sec: float) -> bool:
	var t := 0.0
	while not cond.call() and t < sec:
		await get_tree().process_frame
		t += get_process_delta_time()
	return cond.call()

var _adv := 0
func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible and not w.dialogue._wait_choice:
		_adv += 1
		if _adv % 6 == 0: w.dialogue.advanced.emit()

func scene() -> Node:
	return get_tree().current_scene

func is_title() -> bool:
	return scene() != null and scene().name == "Main" and scene().get("menu") != null

func labels(m) -> Array:
	var out := []
	for b in m.menu.get_children():
		out.append(b.text)
	return out

func button(m, text: String) -> Button:
	for b in m.menu.get_children():
		if b.text == text: return b
	return null

func file_bytes() -> String:
	if not FileAccess.file_exists(Game.SAVE_PATH): return ""
	return FileAccess.get_file_as_string(Game.SAVE_PATH)

func _run() -> void:
	Game.set_setting("lang", "en")
	Game.delete_save()
	await until(is_title, 5.0)
	var m = scene()
	m._build_menu()
	await secs(0.2)
	# ---------------------------------------------------------------- menu
	var want := ["CONTINUE", "NEW GAME", "CHAPTER REPLAY", "SETTINGS", "CREDITS", "EXIT"]
	var got := labels(m).filter(func(x): return x != "TEST SELECT")
	check(got == want, "title menu has CONTINUE, NEW GAME, CHAPTER REPLAY, SETTINGS, CREDITS, EXIT (%s)" % [got])
	check(("TEST SELECT" in labels(m)) == OS.is_debug_build(), "TEST SELECT is shown only in debug builds (debug=%s)" % OS.is_debug_build())
	check(button(m, "CONTINUE").disabled, "CONTINUE is disabled without a save")
	check(m.bell != null and m.rope != null and m._layers.size() >= 6, "cathedral scene: bell, rope, %d parallax layers" % m._layers.size())
	var c0: Vector2 = m.cam
	await secs(1.5)
	check(m.cam.distance_to(c0) > 0.05, "the title camera drifts slowly")
	# ---------------------------------------------------------------- settings / credits / replay overlays open and close
	for name in ["SETTINGS", "CREDITS", "CHAPTER REPLAY"]:
		button(m, name).pressed.emit()
		await secs(0.3)
		check(m.overlay != null and not m.menu.visible, "%s opens its panel" % name)
		m._close_overlay()
		await secs(0.2)
		check(m.overlay == null and m.menu.visible, "%s closes back to the menu" % name)
	# ---------------------------------------------------------------- locked chapters
	var saved_unlocks: Dictionary = Game.unlocks.duplicate(true)
	Game.unlocks = {"regions": ["parish"], "bosses": [], "films": ["opening"]}
	button(m, "CHAPTER REPLAY").pressed.emit()
	await secs(0.3)
	var rows: Array = m.overlay.find_children("*", "Button", true, false)
	var enabled := rows.filter(func(b): return not b.disabled and b.text != "Back").map(func(b): return b.text)
	check(enabled.size() == 2, "fresh player: only Chapter I and the opening film are unlocked (%s)" % [enabled])
	m._close_overlay()
	Game.unlocks = saved_unlocks
	for r in Chapters.CHAPTERS: Game.unlock("regions", r.id)
	for b in Chapters.BOSSES: Game.unlock("bosses", b.id)
	Game.unlock("films", "revelation")
	# ---------------------------------------------------------------- NEW GAME: the bell is rung
	button(m, "NEW GAME").pressed.emit()
	await secs(3.4)
	var arm: Node = null
	for n in m.find_children("*", "AnimatedSprite2D", true, false):
		if n.sprite_frames == Sprites.frames("v4arm"): arm = n
	check(arm != null, "bell sequence: the pilgrim's arm rises from the foreground")
	check(m.zoom > 1.15, "bell sequence: the camera approaches the bell (zoom %.2f)" % m.zoom)
	var pulled := await until(func(): return m.rope_pull > 0.5, 4.0)
	check(pulled, "bell sequence: the hand pulls the rope")
	var swung := await until(func(): return abs(m.bell_angle) > 0.03 and m._shake > 0.0, 3.0)
	check(swung, "bell sequence: the bell swings with weight and the stone shudders (angle %.3f)" % m.bell_angle)
	var to_film := await until(func(): return scene() != null and scene().name == "Opening", 8.0)
	check(to_film, "bell sequence hands over to the opening film")
	# ---------------------------------------------------------------- opening film + skip
	var film = scene()
	await secs(2.0)
	check(film.now() > 0.3 or not film.music.playing, "opening film runs on its score clock")
	check(film.skip_btn != null and film.skip_btn.visible, "opening film has a Skip button")
	film.skip()
	var w_ok := await until(func(): return Game.world != null and is_instance_valid(Game.world), 6.0)
	check(w_ok, "skipping the film enters the world")
	await until(func(): return not Game.world.cutscene.running, 40.0)
	check(Game.world.room_id == "parish_outskirts" and Game.seen("opening"), "new pilgrimage starts in the Outskirts after the awakening (%s, seen=%s)" % [Game.world.room_id, Game.seen("opening")])
	check(not Game.seen("prologue"), "the opening does not reveal the Great Silence")
	# ---------------------------------------------------------------- skip the bell sequence itself
	Game.to_title()
	await until(is_title, 5.0)
	m = scene()
	Game.delete_save()
	m._build_menu()
	button(m, "NEW GAME").pressed.emit()
	await secs(0.8)
	m._skip_sequence()
	check(await until(func(): return scene() != null and scene().name == "Opening", 3.0), "the bell sequence can be skipped")
	scene().skip()
	await until(func(): return Game.world != null, 6.0)
	# ---------------------------------------------------------------- a real save to protect
	var w = Game.world
	await until(func(): return not w.cutscene.running, 40.0)
	Game.state.vigil_room = "parish_square"
	Game.state.room = "parish_square"
	Game.state.spawn = "vigil"
	Game.state.memories = ["mem_lullaby"]
	Game.save_game()
	var before := file_bytes()
	check(before != "", "a main save exists")
	Game.to_title()
	await until(is_title, 5.0)
	m = scene()
	check(not button(m, "CONTINUE").disabled, "CONTINUE is enabled with a save")
	# ---------------------------------------------------------------- CHAPTER REPLAY: isolated sandbox
	m._start_chapter(Chapters.CHAPTERS[1])
	check(await until(func(): return Game.world != null and is_instance_valid(Game.world), 6.0), "Chapter II starts")
	w = Game.world
	await secs(0.5)
	check(Game.sandbox and w.room_id == "orchard_edge", "Chapter II runs in the sandbox from the Orchard's entrance")
	check(Game.has_ability("echo_step") and Game.boss_defeated("abbess") and not Game.has_ability("toll_strike"), "Chapter II state: Echo Step, Abbess defeated, nothing later")
	Game.state.abilities.append("rising_verse")
	w.autosave()
	Game.save_game()
	w.on_player_died()
	await secs(4.0)
	check(file_bytes() == before, "dying / autosaving inside a replay never writes the save file")
	Game.to_title()
	await until(is_title, 5.0)
	check(not Game.sandbox, "leaving to the title ends the sandbox")
	check(file_bytes() == before, "the main save is byte-identical after the replay")
	m = scene()
	button(m, "CONTINUE").pressed.emit()
	check(await until(func(): return Game.world != null and is_instance_valid(Game.world), 6.0), "CONTINUE loads the real pilgrimage")
	await secs(0.5)
	check(Game.world.room_id == "parish_square" and not Game.has_ability("rising_verse") and not Game.sandbox, "CONTINUE resumes at the real Vigil with the real progress")
	# ---------------------------------------------------------------- guardian replay
	Game.to_title()
	await until(is_title, 5.0)
	m = scene()
	m._start_boss(Chapters.BOSSES[0])
	check(await until(func(): return Game.world != null and is_instance_valid(Game.world), 6.0), "guardian replay starts")
	w = Game.world
	await secs(0.6)
	var boss: Node = null
	for e in w.entities.get_children():
		if e is Boss: boss = e
	check(w.room_id == "abbess_sanctum" and boss != null and Game.sandbox, "Sister Vessane can be fought alone (sandbox)")
	Game.to_title()
	await until(is_title, 5.0)
	check(file_bytes() == before, "guardian replay left the save untouched")
	# ---------------------------------------------------------------- film replay returns to the title
	m = scene()
	m._play_film("revelation")
	check(await until(func(): return scene() != null and scene().name == "Prologue", 5.0), "The Great Silence can be replayed")
	await secs(1.0)
	scene()._skip()
	check(await until(is_title, 6.0), "a replayed film returns to the title")
	check(file_bytes() == before, "film replay left the save untouched")
	# ---------------------------------------------------------------- revelation in the story
	Game.end_sandbox()
	Game.reset_state()
	for k in Chapters.base_state("lastbell").keys():
		Game.state[k] = Chapters.base_state("lastbell")[k]
	Game.state.seen_cutscenes.erase("prologue")
	Game.state.room = "underchoir_ascent"
	Game.state.spawn = "vigil"
	Game.change_scene_to("res://scenes/world.tscn")
	await until(func(): return Game.world != null and is_instance_valid(Game.world), 6.0)
	await secs(0.5)
	Game.world.load_room("last_threshold", {"spawn": "vigil"})
	check(await until(func(): return scene() != null and scene().name == "Prologue", 5.0), "first arrival at the Last Threshold plays The Great Silence")
	await secs(1.0)
	scene()._skip()
	check(await until(func(): return Game.world != null and is_instance_valid(Game.world), 6.0), "after the revelation the World resumes")
	await secs(0.5)
	check(Game.world.room_id == "last_threshold" and Game.seen("prologue"), "...at the Threshold, revelation marked seen")
	check(Game.is_unlocked("films", "revelation"), "The Great Silence is now unlocked in Chapter Replay")
	# ---------------------------------------------------------------- Vigil shrine
	w = Game.world
	Game.state.opened.erase("vigil_parish_square")
	Game.state.vigil_room = ""
	w.load_room("parish_square", {})
	await secs(0.3)
	var v: Vigil = null
	for e in w.entities.get_children():
		if e is Vigil: v = e
	check(v != null and v.sprite.animation == "dormant", "an unlit Vigil shows the dormant shrine")
	v._kindle()
	await secs(0.2)
	check(v.sprite.animation == "kindle", "kindling plays the activation animation")
	await secs(1.2)
	check(v.sprite.animation == "lit" and Game.state.vigil_room == "parish_square", "the shrine stays lit and becomes the respawn point")
	check(v.halo.modulate.a > 0.0, "the current respawn Vigil breathes a halo")
	# ---------------------------------------------------------------- language switch on the title
	Game.to_title()
	await until(is_title, 5.0)
	m = scene()
	Game.set_setting("lang", "ka")
	await secs(0.3)
	m = scene()
	var ka_labels := labels(m).map(func(x): return tr(x))
	check("ახალი თამაში" in ka_labels and "თავების გამეორება" in ka_labels, "menu switches to Georgian live (%s)" % [ka_labels])
	Game.set_setting("lang", "en")
	Game.delete_save()
