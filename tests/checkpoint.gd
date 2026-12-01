extends Node
## Final-boss checkpoint + persistence + live language switching. Run: -- checkpoint
var fails := 0
var passes := 0

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.delete_save()
	Game.reset_state()
	Game.state.seen_cutscenes = ["prologue", "opening", "intro_hymn"]
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
	Game.state.bosses = ["abbess", "warden", "ondrel", "cantor"]
	Game.state.verses = 4
	Game.state.opened = ["seal", "gate_parish_nave"]
	Game.state.room = "last_spiral"
	Game.state.vigil_room = "last_threshold"
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await get_tree().create_timer(0.5).timeout
	await _run()
	print("==== CHECKPOINT DONE: %d passed, %d failed ====" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

func check(c: bool, what: String) -> void:
	if c: passes += 1; print("PASS ", what)
	else: fails += 1; print("FAIL ", what)

func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func until(cond: Callable, sec: float) -> bool:
	var n := int(sec * 60)
	while not cond.call() and n > 0:
		await get_tree().physics_frame
		n -= 1
	return cond.call()

var _adv := 0
func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible and not w.dialogue._wait_choice:
		_adv += 1
		if _adv % 4 == 0: w.dialogue.advanced.emit()

func _vigil(w) -> Node:
	for n in w.entities.get_children():
		if n is Vigil: return n
	return null

func _run() -> void:
	var w = Game.world
	var p: Player = w.player
	# walk from the Spiral into the Heart of the Bell through the real door
	p.global_position = Vector2(w.room_size.x - 30, w.floor_below(Vector2(w.room_size.x - 30, 120)) - 1)
	var ok := false
	for i in 400:
		Input.action_press("move_right")
		await frames(1)
		if w.room_id == "bell_heart": ok = true; break
	Input.action_release("move_right")
	check(ok, "walked from the Spiral of Echoes into the Heart of the Bell")
	await frames(20)
	var vig := _vigil(w)
	check(vig != null, "a Vigil stands at the arena entrance")
	check(w.active_boss != null and not w.active_boss.fighting, "the Last Hymn has not woken yet at the entrance")
	# kindle it with the real interact button, choose Leave (activation alone must save the respawn)
	p.global_position = w._unstick(vig.global_position + Vector2(-12, -2))
	await until(func(): return p._interact_target == vig, 3.0)
	Input.action_release("interact"); await frames(1)
	Input.action_press("interact"); await frames(2); Input.action_release("interact")
	await until(func(): return w.dialogue._wait_choice, 5.0)
	await frames(5)
	w.dialogue.chosen.emit(1)
	await frames(30)
	check(Game.state.vigil_room == "bell_heart", "kindling activates the checkpoint immediately")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(Game.SAVE_PATH))
	check(saved is Dictionary and saved.get("vigil_room", "") == "bell_heart", "activation is written to the save file")
	# die in the fight three times; every time: back at the entrance, full life, controls, boss reset
	for attempt in 3:
		var boss = w.active_boss
		p.global_position = Vector2(boss.global_position.x - 150, boss.global_position.y - 2)
		var woke := await until(func(): return is_instance_valid(boss) and boss.fighting, 25.0)
		check(woke, "attempt %d: the fight begins" % (attempt + 1))
		check(w.boss_walls != null, "attempt %d: arena locks" % (attempt + 1))
		await frames(60)
		boss.hp = int(boss.max_hp * 0.5)          # make some progress before dying
		p._invuln = 0
		p.take_hit({"damage": 999, "parryable": false, "source": null, "position": p.global_position})
		check(p.dead, "attempt %d: the pilgrim falls" % (attempt + 1))
		var back := await until(func(): return not p.dead and not w.transitioning and w.fade_rect.color.a < 0.05, 15.0)
		check(back and w.room_id == "bell_heart", "attempt %d: respawn in the Heart of the Bell (%s)" % [attempt + 1, w.room_id])
		var v2 := _vigil(w)
		check(v2 != null and p.global_position.distance_to(v2.global_position) < 48, "attempt %d: respawn at the entrance Vigil" % (attempt + 1))
		check(p.hp == Game.state.hp_max, "attempt %d: full health" % (attempt + 1))
		check(not p.control_locked and not w.touch._hidden and not w.cutscene.running, "attempt %d: controls and UI work" % (attempt + 1))
		var nb = w.active_boss
		check(nb != null and not nb.fighting and nb.hp == nb.max_hp and w.boss_walls == null, "attempt %d: the Last Hymn is reset (full health, arena open)" % (attempt + 1))
		var xb: float = p.global_position.x
		Input.action_press("move_right"); await frames(20); Input.action_release("move_right")
		check(p.global_position.x > xb + 5, "attempt %d: player can move after respawn" % (attempt + 1))
	# persistence across app restarts: wipe memory, load the save, continue
	Game.reset_state()
	check(Game.load_game() and Game.state.vigil_room == "bell_heart", "checkpoint survives closing and reopening (save file)")
	Game.continue_game()
	await until(func(): return Game.world != null and is_instance_valid(Game.world) and Game.world.room_id == "bell_heart", 10.0)
	await frames(30)
	w = Game.world
	check(w != null and w.room_id == "bell_heart", "Continue starts in the Heart of the Bell")
	var v3 := _vigil(w)
	check(v3 != null and w.player.global_position.distance_to(v3.global_position) < 48, "Continue places the pilgrim at the entrance Vigil")
	# live language switching during gameplay
	Game.set_setting("lang", "ka")
	await frames(5)
	var geo := RegEx.new(); geo.compile("[ა-ჿ]")
	check(geo.search(Game.objective()) != null, "objective switches to Georgian live: " + Game.objective())
	check(geo.search(w.tr("Saved")) != null and UiTheme.font().resource_path.ends_with("unifont_ka.otf"), "Georgian font + strings active")
	Game.set_setting("lang", "en")
	await frames(5)
	check(geo.search(Game.objective()) == null, "switching back to English restores English: " + Game.objective())
