extends Node
## Room sweep: enemies, interactables, pickups, UI state, in every room. Run: -- sweep
const Rooms = preload("res://scripts/data/rooms.gd")
var fails := 0
var passes := 0

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.reset_state()
	Game.state.seen_cutscenes = ["prologue", "opening", "intro_abbess", "intro_warden", "intro_ondrel", "intro_cantor", "intro_hymn"]
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse"]
	Game.state.memories = ["mem_lullaby"]
	Game.state.hp_max = 99
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await get_tree().create_timer(0.5).timeout
	await _run()
	print("==== SWEEP DONE: %d passed, %d failed ====" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

func ok(c: bool, what: String) -> void:
	if c: passes += 1
	else:
		fails += 1
		print("FAIL ", what)

func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame

func solid(w, p: Vector2) -> bool:
	var rows: Array = w.room.rows
	var tx := int(floor(p.x / 16.0)); var ty := int(floor(p.y / 16.0))
	if tx < 0 or ty < 0 or ty >= rows.size() or tx >= rows[0].length(): return false
	return rows[ty][tx] == "#"

var _adv := 0
func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible:
		_adv += 1
		if w.dialogue._wait_choice:
			if _adv % 20 == 0:
				var b: Array = w.dialogue.choice_box.get_children()
				if b.size() > 0: w.dialogue.chosen.emit(0)
		elif _adv % 4 == 0:
			w.dialogue.advanced.emit()

func settle(w) -> void:
	var n := 0
	while (w.cutscene.running or w.dialogue.visible or w.resting or w.transitioning) and n < 60 * 40:
		await get_tree().physics_frame
		n += 1

func _run() -> void:
	var w = Game.world
	var p: Player = w.player
	for id in Rooms.ROOMS.keys():
		if Rooms.ROOMS[id].music in ["boss", "final"]:
			Game.state.bosses = ["abbess", "warden", "ondrel", "cantor", "hymn"]
		else:
			Game.state.bosses = []
		w.load_room(id, {})
		await frames(3)
		var safe: Vector2 = w._safe_spot()
		# --- enemies: run their AI with the pilgrim present (invulnerable) for 8 s
		p.global_position = safe
		var enemies := []
		for e in w.entities.get_children():
			if is_instance_valid(e) and e is Enemy and not e is Boss: enemies.append(e)
		var stuck_in := {}
		for k in 480:
			p.hp = 99
			p._invuln = 1.0
			await get_tree().physics_frame
			for e in enemies:
				if not is_instance_valid(e) or e.dead: continue
				if e.global_position.y > w.room_size.y + 48 or e.global_position.x < -48 or e.global_position.x > w.room_size.x + 48:
					stuck_in[e] = "left the room at %s" % e.global_position
				elif not e.flying and solid(w, e.global_position + Vector2(0, -6)):
					stuck_in[e] = "inside terrain at %s" % e.global_position
		for e in stuck_in.keys():
			ok(false, "%s: enemy %s %s" % [id, e.sprite_name if is_instance_valid(e) else "?", stuck_in[e]])
		if stuck_in.is_empty(): ok(true, id + " enemies")
		await settle(w)
		# --- interactables through the real interact button
		var nodes := []
		for n in get_tree().get_nodes_in_group("interactable"):
			if is_instance_valid(n) and w.entities.is_ancestor_of(n): nodes.append(n)
		for n in nodes:
			if not is_instance_valid(n): continue
			for e in w.entities.get_children():
				if is_instance_valid(e) and e is Enemy and not e is Boss: e.queue_free()
			p.global_position = w._unstick(n.global_position + Vector2(-14, -2))
			p.velocity = Vector2.ZERO
			p._set_state(Player.S.NORMAL)
			var shown := false
			for k in 60:
				await get_tree().physics_frame
				if p._interact_target == n: shown = true; break
			var label := "%s: %s" % [id, n.get_class() if n.get_script() == null else n.get_script().get_global_name()]
			ok(shown, label + " shows an interact prompt")
			if not shown: continue
			Input.action_release("interact"); await frames(1)
			Input.action_press("interact"); await frames(2); Input.action_release("interact")
			await frames(4)
			await settle(w)
			await frames(10)
			ok(not p.control_locked and not w.touch._hidden and not w.cutscene.running, label + " returns control & UI")
		# --- pickups
		for n in w.entities.get_children().duplicate():
			if is_instance_valid(n) and n is Pickup and not n._taken:
				var iid: String = n.item_id
				p.global_position = n.global_position + Vector2(0, 8)
				p.velocity = Vector2.ZERO
				await frames(20)
				await settle(w)
				ok(not is_instance_valid(n) or n._taken or Game.has_item(iid), "%s: pickup %s collects" % [id, iid])
		# --- camera inside limits
		var cam: Vector2 = w.camera.get_screen_center_position()
		print("   swept ", id)
		ok(cam.x >= -1 and cam.y >= -1 and cam.x <= w.room_size.x + 1 and cam.y <= w.room_size.y + 1, id + " camera within room")
