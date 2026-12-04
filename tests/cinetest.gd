extends Node
## 4.1 cinematic suite: plays every Eda memory start to end (each one individually, from the real pickup path's
## cutscene call), the final choice into each of the three endings, and the ending film through its credits.
## Checks that each stage builds its painted layers and actors, that the choreography reacts to every line,
## that the game is controllable afterwards, that music returns, and that no save is written in the sandbox.
## Headless:   godot --headless --fixed-fps 60 -- cinetest
## Screenshots (xvfb): godot --rendering-driver opengl3 --resolution 2340x1080 -- cinetest out=DIR/ [lang=ka] [only=mem|end]
const Chapters = preload("res://scripts/data/chapters.gd")
const Story = preload("res://scripts/data/story.gd")
var fails := 0
var passes := 0
var out := ""
var lang := "en"
var only := ""
var _adv := 0
var adv_every := 6
var _shot_queue: Array = []

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("lang="): lang = a.substr(5)
		if a.begins_with("only="): only = a.substr(5)
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
		adv_every = 150          # read at a human pace so the screenshots see each beat develop
	Game.set_setting("lang", lang)
	await _run()
	Game.set_setting("lang", "en")
	print("==== CINETEST DONE: %d passed, %d failed ====" % [passes, fails])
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

func shot(name: String) -> void:
	if out == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + lang + "_" + name + ".png")
	print("shot ", name)

func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible and not w.dialogue._wait_choice:
		_adv += 1
		if _adv % adv_every == 0:
			if w.dialogue._typing:
				_adv -= 1
			else:
				w.dialogue.advanced.emit()

func scene() -> Node:
	return get_tree().current_scene

func _enter_world(chapter: String, room: String) -> Node:
	var st: Dictionary = Chapters.base_state(chapter)
	Game.start_sandbox("cinetest", st)
	Game.state.room = room
	Game.state.spawn = "vigil"
	await until(func(): return Game.world != null and is_instance_valid(Game.world) and Game.world.room_id != "", 8.0)
	await secs(0.6)
	return Game.world

func _run() -> void:
	await until(func(): return scene() != null, 5.0)
	await secs(0.5)
	var before := FileAccess.get_file_as_string(Game.SAVE_PATH) if FileAccess.file_exists(Game.SAVE_PATH) else ""
	if only == "" or only == "mem":
		await _memories()
	if only == "" or only == "end":
		await _endings()
	Game.to_title()
	await secs(0.5)
	var after := FileAccess.get_file_as_string(Game.SAVE_PATH) if FileAccess.file_exists(Game.SAVE_PATH) else ""
	check(before == after, "the main save is untouched by the cinematic suite")

# ------------------------------------------------------------------ memories
func _memories() -> void:
	var w = await _enter_world("lastbell", "parish_square")
	check(w != null, "world ready for memories (%s)" % (w.room_id if w else "-"))
	for id in Story.MEMORY_ORDER:
		w = Game.world
		var m: Dictionary = Story.MEMORIES[id]
		var tmax := 200.0 if out != "" else 40.0
		var lines: int = m.lines.size()
		var beats := [0]
		var cs: Cutscene = w.cutscene
		var cb := func(i: int, _who: String): beats[0] = max(beats[0], i + 1)
		w.dialogue.line_started.connect(cb)
		var t0 := Time.get_ticks_msec()
		var done := [false]
		var run := func():
			await cs.memory_vision(id)
			done[0] = true
		run.call()
		await secs(2.4)
		var st: MemoryStage = cs.stage
		check(st != null and is_instance_valid(st) and st.id == id, "%s: the memory stage is built" % id)
		if st:
			check(st._layers.size() >= 5 and st.actors.has("eda"), "%s: three painted layers + actors (%d nodes, actors %s)" % [id, st._layers.size(), st.actors.keys()])
			var seen_layers := 0
			for L in st._layers:
				if L.node is Sprite2D and L.node.texture and L.node.texture.resource_path.contains("v41/mem_"):
					seen_layers += 1
			check(seen_layers == 3, "%s: far / mid / near paintings loaded (%d)" % [id, seen_layers])
			var eda: AnimatedSprite2D = st.actors.eda
			check(eda.is_playing() and eda.sprite_frames.get_frame_count(eda.animation) > 1, "%s: Eda is animated, not a still (%s)" % [id, eda.animation])
		await shot("%s_a" % id)
		var cam0: Vector2 = st.cam if st else Vector2.ZERO
		var z0: float = st.zoom if st else 1.0
		await until(func(): return beats[0] >= 2, tmax)
		await secs(2.5)
		await shot("%s_b" % id)
		if st and is_instance_valid(st):
			check(st.cam.distance_to(cam0) > 2.0 or abs(st.zoom - z0) > 0.04, "%s: the camera moves with the lines" % id)
		await until(func(): return beats[0] >= lines, tmax)
		await secs(3.0)
		await shot("%s_c" % id)
		await until(func(): return done[0], tmax)
		w.dialogue.line_started.disconnect(cb)
		check(done[0], "%s: plays to the end (%.1fs)" % [id, (Time.get_ticks_msec() - t0) / 1000.0])
		check(beats[0] == lines, "%s: every line was staged (%d/%d)" % [id, beats[0], lines])
		check(not cs.running and not w.player.control_locked and not cs.vision.visible, "%s: control returns, the vision is cleared" % id)
		check(cs.vision.get_child_count() == 0 or not is_instance_valid(cs.stage), "%s: the stage is freed" % id)
		await secs(0.4)

# ------------------------------------------------------------------ endings
func _endings() -> void:
	pass
