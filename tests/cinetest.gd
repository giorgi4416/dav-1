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
	Game.quit_game(1 if fails > 0 else 0)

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
	elif only in ["keeper", "unsung", "lullaby"]:
		await _one_ending(only, ["keeper", "unsung", "lullaby"].find(only))
	elif only == "skip":
		await _ending_skip("lullaby")
	Game.to_title()
	await secs(6.0)
	var after := FileAccess.get_file_as_string(Game.SAVE_PATH) if FileAccess.file_exists(Game.SAVE_PATH) else ""
	check(before == after, "the main save is untouched by the cinematic suite")

# ------------------------------------------------------------------ memories
func _memories() -> void:
	var w = await _enter_world("lastbell", "parish_square")
	check(w != null, "world ready for memories (%s)" % (w.room_id if w else "-"))
	for id in Story.MEMORY_ORDER:
		await until(func(): return Game.world and not Game.world.player.dead and not Game.world.transitioning, 10.0)
		w = Game.world
		w.player.hp = 99          # live enemies share the room; the test player idles between memories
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

	# ---------------------------------------------- safety: no damage during a vision; a cancel cleans up
	w = Game.world
	w.player.hp = 99          # the room's enemies are live; the test player idles between checks
	var hp0: int = w.player.hp
	var fin := [false]
	var run2 := func():
		await w.cutscene.memory_vision("mem_garden", true)
		fin[0] = true
	run2.call()
	await secs(2.5)
	var r = w.player.take_hit({"damage": 2, "knockback": Vector2(100, -50), "parryable": false, "position": w.player.global_position + Vector2(10, 0)})
	w.player.take_hazard_damage()
	check(w.player.hp == hp0 and not w.player.dead, "the pilgrim cannot be hurt while a memory plays (hp %d -> %d, %s)" % [hp0, w.player.hp, r])
	w.cutscene.cancel()
	await until(func(): return fin[0], 8.0)
	check(fin[0] and not w.cutscene.vision.visible and not w.dialogue.visible and not w.player.control_locked, "cancelling a memory mid-way clears it and returns control (%s %s %s %s)" % [fin[0], w.cutscene.vision.visible, w.dialogue.visible, w.player.control_locked])

	# ---------------------------------------------- relive a found memory from Pause > Memories
	await until(func(): return Game.world and not Game.world.player.dead and not Game.world.transitioning, 10.0)
	w = Game.world
	w.player.hp = 99
	Game.state.memories = Story.MEMORY_ORDER.duplicate()
	var pause = w.pause_menu
	check(pause != null, "pause menu found")
	if pause:
		pause.open()
		await secs(0.3)
		pause._show("journal")
		await secs(0.3)
		var mb: Button = null
		var rb: Button = null
		for b in pause.find_children("*", "Button", true, false):
			if b.text.ends_with(tr(Story.MEMORIES["mem_river"].name)): mb = b
		check(mb != null, "the journal lists a found memory")
		if mb:
			mb.pressed.emit()
			for b in pause.find_children("*", "Button", true, false):
				if b.text == "Relive this memory" and b.visible: rb = b
			check(rb != null, "a found memory offers 'Relive this memory'")
			if rb:
				var count_before := Game.memory_count()
				rb.pressed.emit()
				await secs(2.4)
				check(not pause.visible and w.cutscene.stage != null and w.cutscene.stage.id == "mem_river", "reliving plays the memory film again")
				await until(func(): return not w.cutscene.running, 120.0)
				check(not w.cutscene.running and Game.memory_count() == count_before, "after reliving, play resumes and nothing is added")

# ------------------------------------------------------------------ endings
func _endings() -> void:
	var i := 0
	for ending in ["keeper", "unsung", "lullaby"]:
		await _one_ending(ending, i)
		i += 1
	await _ending_skip("lullaby")

func _final_choice_to(index: int) -> bool:
	var w = await _enter_world("lastbell", "last_threshold")
	Game.state.memories = Story.MEMORY_ORDER.duplicate()
	Game.mark_seen("prologue")
	w.load_room("bell_heart", {})
	await secs(0.5)
	var boss = w.active_boss
	if boss == null:
		return false
	w.cutscene.final_choice(boss)
	var got := await until(func(): return Game.world and Game.world.dialogue._wait_choice, 60.0)
	if not got:
		return false
	var btns: Array = Game.world.dialogue.choice_box.get_children()
	check(btns.size() == 3 and not btns[2].disabled, "final choice offers three endings (all memories)")
	await secs(0.3)
	Game.world.dialogue.chosen.emit(index)
	return await until(func(): return scene() != null and scene().name == "Ending", 40.0)

func _one_ending(ending: String, index: int) -> void:
	var ok := await _final_choice_to(index)
	check(ok, "%s: the final choice leads into the ending film" % ending)
	if not ok:
		return
	var f = scene()
	check(f is Film and f.ending == ending and Game.state.ending == ending, "%s: the film plays this ending (%s)" % [ending, f.get("ending")])
	check(f.music.stream != null and f.music.stream.resource_path.ends_with("ending_%s.ogg" % ending), "%s: its own score" % ending)
	var expected: Array = Story.ENDINGS[ending].lines.map(func(x): return tr(x))
	var seen_caps: Array = []
	var shots_seen := {}
	var marks := [3.0, 9.0, 15.0, 20.0, 26.0, 31.0, 36.0, 44.0, 52.0, 60.0, 67.0, 74.0, 80.0, 86.0]
	var mi := 0
	while is_instance_valid(f) and f.now() < f.T_CREDITS + 1.0 and scene() == f:
		var c: String = f.caption.text
		if f.caption.modulate.a > 0.3 and (seen_caps.is_empty() or seen_caps[-1] != c):
			seen_caps.append(c)
		shots_seen[f.shot] = true
		if mi < marks.size() and f.now() >= marks[mi]:
			await shot("%s_%02d" % [ending, int(marks[mi])])
			mi += 1
		await get_tree().process_frame
	check(seen_caps == expected, "%s: every epilogue line is shown, in order (%d/%d)" % [ending, seen_caps.size(), expected.size()])
	var want_shots := {"keeper": ["heart", "close", "hands", "dawn"], "unsung": ["heart", "close", "hands", "candle", "dawn"], "lullaby": ["heart", "close", "hands", "box", "roof"]}
	var missing: Array = want_shots[ending].filter(func(x): return not shots_seen.has(x))
	check(missing.is_empty(), "%s: all its shots were played (%s, missing %s)" % [ending, shots_seen.keys(), missing])
	check(f._credits_on and f.credits != null, "%s: the credits roll over the final scene" % ending)
	check(f.credits.text.find(tr(Story.ENDINGS[ending].title)) >= 0, "%s: the credits name the ending" % ending)
	await secs(2.0)
	await shot("%s_credits" % ending)
	var back := await until(is_title_scene, 120.0)
	check(back, "%s: the credits end on the title screen" % ending)
	check(not Game.sandbox, "%s: the sandbox is closed afterwards" % ending)

func is_title_scene() -> bool:
	return scene() != null and scene().name == "Main"

func _ending_skip(ending: String) -> void:
	var ok := await _final_choice_to(2)
	if not ok:
		check(false, "skip test: ending reached")
		return
	var f = scene()
	await secs(4.0)
	f.skip()
	await secs(2.0)
	check(f._credits_on and scene() == f, "Skip during the ending goes to the credits, not past them")
	var shot_after: String = f.shot
	await secs(3.0)
	check(f.shot == shot_after and f.shot == "roof", "...over the final scene, and nothing from the film overwrites it (%s)" % f.shot)
	f._credits_t = 2.0
	var ev := InputEventAction.new()
	ev.action = "ui_accept"; ev.pressed = true
	Input.parse_input_event(ev)
	check(await until(is_title_scene, 8.0), "tapping during the credits returns to the title")
