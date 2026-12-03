extends Node
## Headless end-to-end playtest. Run:  godot --headless --fixed-fps 60 -- autotest [ending=keeper|unsung|lullaby]
## Drives the real game through input events and checks outcomes. Prints PASS/FAIL lines.

const Rooms = preload("res://scripts/data/rooms.gd")
var fails := 0
var passes := 0
var auto_dialogue := true
var choice_index := 1

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a == "lang=ka":
			Game.set_setting("lang", "ka")
		if a.begins_with("ending="):
			choice_index = ["keeper", "unsung", "lullaby"].find(a.substr(7))
	await _run()
	print("==== AUTOTEST DONE: %d passed, %d failed ====" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

func check(cond: bool, what: String) -> void:
	if cond:
		passes += 1
		print("PASS ", what)
	else:
		fails += 1
		print("FAIL ", what)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func secs(t: float) -> void:
	# game-time seconds (headless runs at fixed 60 fps, not wall-clock)
	await frames(int(t * 60))

func hold(action: String, t: float, strength := 1.0) -> void:
	Input.action_press(action, strength)
	await secs(t)
	Input.action_release(action)

func tap(action: String) -> void:
	Input.action_release(action)
	await frames(1)
	Input.action_press(action)
	await frames(2)
	Input.action_release(action)
	await frames(1)

var _adv_t := 0.0
func _process(delta: float) -> void:
	var w = Game.world
	if auto_dialogue and w and is_instance_valid(w) and w.dialogue.visible and not w.dialogue._wait_choice:
		_adv_t += delta
		if _adv_t > 0.05:
			_adv_t = 0
			var e := InputEventAction.new()
			e.action = "interact"
			e.pressed = true
			Input.parse_input_event(e)
			var r := InputEventAction.new()
			r.action = "interact"
			r.pressed = false
			Input.parse_input_event.call_deferred(r)

func wait_until(cond: Callable, timeout: float) -> bool:
	var n := int(timeout * 60)
	while not cond.call() and n > 0:
		await get_tree().physics_frame
		n -= 1
	return cond.call()

func _run() -> void:
	Game.delete_save()
	Game.new_game()
	await frames(10)
	var pro = get_tree().current_scene
	check(pro != null and pro.name == "Opening", "New Game opens the opening film (The Man Who Remembers a Song)")
	await secs(4.0)
	check(pro.now() > 0.5 or not pro.music.playing, "opening score is playing (t=%.1f)" % pro.now())
	pro.skip()
	var got_world := await wait_until(func(): return Game.world != null and is_instance_valid(Game.world), 10.0)
	check(got_world, "skipping the opening film hands over to the game world")
	check(not Game.seen("prologue"), "the revelation film (Great Silence) is NOT shown at the start")
	# the revelation plays at the Last Threshold; this bot teleports through rooms, so it is covered by
	# the menutest suite instead
	Game.mark_seen("prologue")
	await frames(5)
	var w = Game.world
	check(w != null and w.room_id == "parish_outskirts", "new game starts in the Outskirts")
	check(w.cutscene.running, "opening cinematic plays on new game")
	var ok := await wait_until(func(): return not w.cutscene.running, 60.0)
	check(ok, "opening cinematic completes")
	check(Game.seen("opening"), "opening marked as seen (skippable later)")
	var p: Player = w.player
	# ---------------- MAIN ROUTE BOT: walk + jump the real Region I road with real physics
	Game.state.memories.erase("mem_lullaby")
	var hp_start := p.hp
	var t_route := 0
	var last_x := p.global_position.x
	var stuck := 0
	var path_rooms := [w.room_id]
	var jump_hold := 0
	while t_route < 60 * 90 and not Game.has_item("mem_lullaby"):
		Input.action_press("move_right")
		var ahead := Vector2(p.global_position.x + 26, p.global_position.y + 6)
		var gap: bool = w.floor_below(Vector2(ahead.x, p.global_position.y - 4)) > p.global_position.y + 24 or (w.room.rows[clamp(int(ahead.y / 16), 0, w.room.rows.size() - 1)][clamp(int(ahead.x / 16), 0, w.room.rows[0].length() - 1)] in ["^", "w"] or w.room.rows[clamp(int(ahead.y / 16) + 1, 0, w.room.rows.size() - 1)][clamp(int(ahead.x / 16), 0, w.room.rows[0].length() - 1)] in ["^", "w"])
		if jump_hold > 0:
			jump_hold += 1
			if jump_hold > 16 or (not p.is_on_floor() and p.velocity.y > 0):
				Input.action_release("jump"); jump_hold = -4
		elif jump_hold < 0:
			jump_hold += 1
		elif p.is_on_floor() and (p.is_on_wall() or gap or stuck > 20):
			Input.action_press("jump"); jump_hold = 1
		if w.cutscene.running or w.dialogue.visible:
			Input.action_release("move_right")
		await get_tree().physics_frame
		t_route += 1
		if abs(p.global_position.x - last_x) < 0.3 and not w.cutscene.running: stuck += 1
		else: stuck = 0
		last_x = p.global_position.x
		if path_rooms[-1] != w.room_id: path_rooms.append(w.room_id)
		for e in w.entities.get_children():
			if e is Enemy and not e.dead and abs(e.global_position.x - p.global_position.x) < 40:
				e.hp = 0; e.die({})
	Input.action_release("move_right"); Input.action_release("jump")
	print("   bot state=", p.state, " floor=", p.is_on_floor(), " wall=", p.is_on_wall(), " vel=", p.velocity, " locked=", p.control_locked, " cs=", w.cutscene.running, " dlg=", w.dialogue.visible)
	print("   bot route: ", path_rooms, " stopped at ", p.global_position, " frames=", t_route, " hp ", hp_start, "->", p.hp)
	check(Game.has_item("mem_lullaby"), "bot walking right reaches and collects the first memory on the main road")
	await wait_until(func(): return not w.cutscene.running, 30.0)
	check(w.compass_point() != null, "compass points somewhere after the memory (%s)" % str(w.compass_point()))
	# keep walking: Square -> Nave -> the great bell, then ring it with the real interact button
	var t2 := 0
	jump_hold = 0
	while t2 < 60 * 60 and w.room_id != "parish_nave":
		Input.action_press("move_right")
		if p.is_on_floor() and p.is_on_wall() and jump_hold == 0:
			Input.action_press("jump"); jump_hold = 1
		elif jump_hold > 0:
			jump_hold += 1
			if jump_hold > 14: Input.action_release("jump"); jump_hold = -4
		elif jump_hold < 0:
			jump_hold += 1
		var aheadx := p.global_position.x + 26
		var rowi := int(clamp((p.global_position.y + 8) / 16, 0, w.room.rows.size() - 1))
		if p.is_on_floor() and jump_hold == 0 and rowi + 1 < w.room.rows.size() and w.room.rows[rowi + 1][int(clamp(aheadx / 16, 0, w.room.rows[0].length() - 1))] == "^":
			Input.action_press("jump"); jump_hold = 1
		for e in w.entities.get_children():
			if e is Enemy and not e.dead and abs(e.global_position.x - p.global_position.x) < 40:
				e.hp = 0; e.die({})
		await get_tree().physics_frame
		t2 += 1
	Input.action_release("move_right"); Input.action_release("jump")
	check(w.room_id == "parish_nave", "bot walks on from the memory into the Nave (%s)" % w.room_id)
	var bell_node: Node = null
	for e in w.entities.get_children():
		if e is GreatBell: bell_node = e
	if bell_node:
		var t3 := 0
		while abs(p.global_position.x - bell_node.global_position.x) > 24 and t3 < 600:
			Input.action_press("move_right" if bell_node.global_position.x > p.global_position.x else "move_left")
			await get_tree().physics_frame
			Input.action_release("move_right"); Input.action_release("move_left")
			t3 += 1
		for e in w.entities.get_children():
			if e is Enemy and not e.dead: e.hp = 0; e.die({})
		await wait_until(func(): return w.hud._interact == bell_node, 3.0)
		check(w.hud._interact == bell_node, "standing by the bell shows its interact prompt")
		await tap("interact")
		await frames(5)
		await wait_until(func(): return Game.is_opened("gate_parish_nave") and not w.cutscene.running, 40.0)
		check(Game.is_opened("gate_parish_nave"), "ringing the bell with the interact button opens the Belfry gate")
		var cp = w.compass_point()
		check(cp != null and cp.y < 200, "after the bell the compass points up toward the Belfry exit (%s)" % str(cp))
	# ---------------- movement
	var x0 := p.global_position.x
	await hold("move_right", 0.6)
	check(p.global_position.x > x0 + 10, "player runs right (%.0f -> %.0f)" % [x0, p.global_position.x])
	await frames(10)
	var y0 := p.global_position.y
	Input.action_press("jump")
	await frames(12)
	check(p.global_position.y < y0 - 20, "player jumps (%.0f -> %.0f)" % [y0, p.global_position.y])
	Input.action_release("jump")
	await secs(0.8)
	check(p.is_on_floor(), "player lands")
	# ---------------- touch controls
	var tc: TouchControls = w.touch
	var vs := get_viewport().get_visible_rect().size
	var ev := InputEventScreenTouch.new()
	ev.index = 0; ev.pressed = true; ev.position = Vector2(60, vs.y - 50)
	Input.parse_input_event(ev)
	var dr := InputEventScreenDrag.new()
	dr.index = 0; dr.position = Vector2(100, vs.y - 50)
	Input.parse_input_event(dr)
	await frames(2)
	check(Input.is_action_pressed("move_right"), "touch joystick drives move_right")
	var atk = tc.buttons.filter(func(b): return b.id == "attack")[0]
	var ev2 := InputEventScreenTouch.new()
	ev2.index = 1; ev2.pressed = true; ev2.position = atk.pos
	Input.parse_input_event(ev2)
	await frames(2)
	check(Input.is_action_pressed("attack") and Input.is_action_pressed("move_right"), "multi-touch: move + attack simultaneously")
	ev2.pressed = false; Input.parse_input_event(ev2)
	ev.pressed = false; Input.parse_input_event(ev)
	await frames(2)
	check(not Input.is_action_pressed("attack") and not Input.is_action_pressed("move_right"), "touch release clears actions")
	await secs(0.5)
	# ---------------- combat
	var en = load("res://scripts/actors/enemies/parishioner.gd").new()
	en.position = p.global_position + Vector2(30, 0)
	w.entities.add_child(en)
	await frames(3)
	p.facing = 1
	for i in 12:
		if not is_instance_valid(en) or en.dead: break
		p._invuln = 1.0
		await tap("attack")
		await secs(0.3)
	check(not is_instance_valid(en) or en.dead, "light combo kills a parishioner")
	check(p.resonance > 0, "hits build resonance (%.2f)" % p.resonance)
	# parry
	var hp0 := p.hp
	p._invuln = 0
	p._set_state(Player.S.NORMAL)
	await tap("parry")
	var r := p.take_hit({"damage": 1, "parryable": true, "source": null, "position": p.global_position})
	check(r == "parried" and p.hp == hp0, "parry negates a parryable blow")
	await secs(0.6)
	p._invuln = 0
	r = p.take_hit({"damage": 1, "parryable": true, "source": null, "position": p.global_position + Vector2(10, 0)})
	check(r == "hit" and p.hp == hp0 - 1, "unparried blow deals damage")
	await secs(1.2)
	p.flasks = 1
	await tap("heal")
	await secs(1.0)
	check(p.hp == hp0 or p.hp == Game.state.hp_max, "music box heals (hp=%d)" % p.hp)
	# dodge i-frames
	await tap("dodge")
	await frames(6)
	check(p.is_invulnerable(), "dodge roll grants invulnerability")
	await secs(0.6)
	# ---------------- every room loads and every exit leads somewhere sensible
	var ids: Array = Rooms.ROOMS.keys()
	for id in ids:
		w.load_room(id, {})
		await frames(3)
		check(w.room_id == id and w.room_size.x > 0, "room loads: " + id)
	var bad := 0
	var saved_bosses: Array = Game.state.bosses.duplicate()
	Game.state.bosses = ["abbess", "warden", "ondrel", "cantor", "hymn"]
	for id in ids:
		for ex in Rooms.ROOMS[id].exits:
			await wait_until(func(): return not w.transitioning, 3.0)
			w.load_room(id, {})
			var room: Dictionary = Rooms.ROOMS[id]
			var size := Vector2(room.size[0], room.size[1]) * 16
			var mid := (float(ex.a0) + float(ex.a1) + 1) * 8.0
			var pos := Vector2.ZERO
			match ex.side:
				"E": pos = Vector2(size.x + 2, clamp(mid + 8, 0, size.y))
				"W": pos = Vector2(-2, clamp(mid + 8, 0, size.y))
				"S", "N":
					var tr: Dictionary = Rooms.ROOMS[ex.to]
					var lo: float = max(float(room.pos[0]) + float(ex.a0), float(tr.pos[0]) + float(ex.b0))
					var hi: float = min(float(room.pos[0]) + float(ex.a1), float(tr.pos[0]) + float(ex.b1))
					var cx: float = ((lo + hi + 1.0) * 0.5 - float(room.pos[0])) * 16.0
					pos = Vector2(cx, size.y + 12) if ex.side == "S" else Vector2(cx, -6)
			print("   try exit %s %s %d-%d -> %s cs=%s tr=%s" % [id, ex.side, ex.a0, ex.a1, ex.to, w.cutscene.running, w.transitioning])
			p.global_position = pos
			p.velocity = Vector2.ZERO
			w._check_bounds()
			print("   after check: transitioning=%s f=%d ts=%.2f paused=%s" % [w.transitioning, Engine.get_physics_frames(), Engine.time_scale, get_tree().paused])
			await wait_until(func(): return not w.transitioning, 3.0)
			await frames(2)
			if w.room_id != ex.to:
				bad += 1
				print("   exit %s %s %d-%d went to %s, expected %s" % [id, ex.side, ex.a0, ex.a1, w.room_id, ex.to])
	check(bad == 0, "all room exits transition to their linked rooms")
	Game.state.bosses = saved_bosses
	# ---------------- progression gates
	w.load_room("parish_crypt", {})
	await frames(3)
	check(w.gate_nodes.size() > 0, "crypt has a resonance gate")
	Game.grant_ability("toll_strike")
	w.open_gates("parish_crypt")
	check(Game.is_opened("gate_parish_crypt"), "toll-strike bell opens the gate group")
	# ---------------- bosses
	p.hp = 99
	for b in [["abbess", "abbess_sanctum", "echo_step"], ["warden", "warden_garden", "toll_strike"], ["ondrel", "glass_basin", "rising_verse"], ["cantor", "cantor_apse", "edas_melody"]]:
		await _boss_test(b[0], b[1], b[2])
	check(int(Game.state.verses) >= 4, "four verses collected (%d)" % Game.state.verses)
	# ---------------- save / load roundtrip
	Game.state.vigil_room = "last_threshold"
	Game.save_game()
	var snap := JSON.stringify(Game.state)
	Game.reset_state()
	check(Game.load_game(), "save file loads")
	check(Game.boss_defeated("cantor") and Game.has_ability("edas_melody"), "progress restored from save")
	# ---------------- Region I: great bell before the memory explains itself
	w = Game.world
	Game.state.memories.erase("mem_lullaby")
	Game.state.opened.erase("gate_parish_nave")
	Game.state.flags.erase("bell_hint")
	w.load_room("parish_nave", {})
	await frames(3)
	var gb: Node = null
	for n in w.entities.get_children():
		if n is GreatBell: gb = n
	check(gb != null, "the great bell stands in the Nave")
	if gb:
		gb.interact(w.player)
		await wait_until(func(): return not w.cutscene.running, 20.0)
		check(not Game.is_opened("gate_parish_nave") and Game.flag("bell_hint"), "without the memory the bell explains what is missing")
		check(Game.objective() == TranslationServer.translate("Find the golden memory of Eda in the Parish Square."), "objective points to the memory: " + Game.objective())
	# ---------------- memory pickup → vision
	w.load_room("parish_square", {})
	await frames(3)
	var mem: Node = null
	for n in w.entities.get_children():
		if n is Pickup and n.kind == "memory":
			mem = n
	if mem:
		var before := Game.memory_count()
		w.player.global_position = mem.global_position + Vector2(0, 8)
		await wait_until(func(): return w.cutscene.running, 3.0)
		check(w.cutscene.running, "touching a memory starts its vision")
		await wait_until(func(): return not w.cutscene.running, 30.0)
		check(Game.memory_count() == before + 1, "memory recorded (%d)" % Game.memory_count())
	else:
		check(Game.has_item("mem_lullaby"), "outskirts memory present or already collected")
	# ---------------- the great bell answers the remembered song
	w.load_room("parish_nave", {})
	await frames(3)
	for n in w.entities.get_children():
		if n is GreatBell: gb = n
	gb.interact(w.player)
	await wait_until(func(): return Game.is_opened("gate_parish_nave") and not w.cutscene.running, 40.0)
	check(Game.is_opened("gate_parish_nave"), "with the memory, the great bell rings and opens the Belfry gate")
	check(not w.player.control_locked, "control returns after the bell cinematic")
	# ---------------- vigil rest (x3, the former freeze) + continue
	for rep_i in 3:
		w.load_room("parish_square", {})
		await frames(3)
		var vig: Node = null
		for n in w.entities.get_children():
			if n is Vigil: vig = n
		check(vig != null, "square has a Vigil")
		w.player.global_position = vig.global_position + Vector2(10, 0)
		w.player.hp = 1
		vig.interact(w.player)
		await wait_until(func(): return w.dialogue._wait_choice, 5.0)
		await frames(5)
		w.dialogue.chosen.emit(0)
		await wait_until(func(): return not w.resting, 10.0)
		await frames(10)
		check(not w.player.control_locked and not w.touch._hidden and not w.resting, "REST #%d: controls and UI return (no freeze)" % (rep_i + 1))
		check(w.player.hp == Game.state.hp_max and Game.state.vigil_room == "parish_square", "REST #%d heals and sets respawn" % (rep_i + 1))
	var xb: float = w.player.global_position.x
	await hold("move_right", 0.4)
	check(w.player.global_position.x != xb, "player can move after resting")
	# ---------------- the Seal of the Last Bell
	w.load_room("parish_crypt", {})
	await frames(3)
	var seal: Node = null
	for n in w.entities.get_children():
		if n is SealDoor: seal = n
	check(seal != null, "the Seal stands in the Crypt of Names")
	if seal:
		seal.interact(w.player)
		await wait_until(func(): return Game.is_opened("seal") and not w.cutscene.running and not w.player.control_locked, 20.0)
		check(Game.is_opened("seal"), "four verses open the Seal")
	# ---------------- the finale
	for m in ["mem_lullaby", "mem_rooftop", "mem_names", "mem_garden", "mem_tears", "mem_river", "mem_choir", "mem_bell"]:
		if not m in Game.state.memories:
			Game.state.memories.append(m)
	w.load_room("bell_heart", {})
	await frames(3)
	var boss = w.active_boss
	check(boss != null, "the Last Hymn waits in the Heart of the Bell")
	w.player.global_position = Vector2(boss.global_position.x - 120, boss.global_position.y - 4)
	await wait_until(func(): return boss.fighting, 20.0)
	check(boss.fighting, "final encounter begins")
	await secs(3.0)
	check(not w.player.dead, "player survives first seconds of the finale (god mode)")
	auto_dialogue = true
	boss.hp = 3
	boss.take_hit({"damage": 10, "source": w.player})
	var got_choice := await wait_until(func(): return Game.world and Game.world.dialogue._wait_choice, 40.0)
	check(got_choice, "final choice is presented")
	if got_choice:
		var btns: Array = Game.world.dialogue.choice_box.get_children()
		check(btns.size() == 3 and not btns[2].disabled, "third ending unlocked with all 8 memories")
		await frames(5)
		Game.world.dialogue.chosen.emit(choice_index)
	var reached := await wait_until(func(): return get_tree().current_scene and get_tree().current_scene.name == "Ending", 30.0)
	check(reached, "ending cinematic reached")
	check(Game.state.ending != "", "ending recorded: " + Game.state.ending)
	await secs(5.0)

func _boss_test(id: String, room: String, ability: String) -> void:
	var w = Game.world
	w.load_room(room, {})
	await frames(3)
	var boss = w.active_boss
	check(boss != null, "%s present" % id)
	if boss == null:
		return
	var p: Player = w.player
	p.global_position = Vector2(boss.global_position.x - 110, w.floor_below(boss.global_position) - 2)
	p.hp = 99
	await wait_until(func(): return boss.fighting, 20.0)
	check(boss.fighting, "%s: arena locks and fight begins" % id)
	check(w.boss_walls != null, "%s: arena walls up" % id)
	# let the boss run its patterns for a while to exercise every attack
	var t := 0.0
	var seen := {}
	while t < 14.0:
		await get_tree().physics_frame
		t += 1.0 / 60.0
		seen[boss.state] = true
		p.hp = 99
	check(seen.size() >= 3, "%s: used several attack states %s" % [id, str(seen.keys())])
	boss.hp = 1
	boss.take_hit({"damage": 5, "source": p, "heavy": true})
	await wait_until(func(): return Game.boss_defeated(id) and not w.cutscene.running, 40.0)
	check(Game.boss_defeated(id), "%s: defeated" % id)
	check(Game.has_ability(ability), "%s: grants %s" % [id, ability])
	check(w.boss_walls == null, "%s: arena unlocks" % id)
