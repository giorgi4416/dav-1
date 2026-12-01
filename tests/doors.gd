extends Node
## Physics door test: for every exit of every room, put the pilgrim just inside the opening,
## push him through with real movement (walk / fall / jump), then watch the next 1.5 s for:
## wrong target room, bouncing back, being inside terrain, falling out of the map, camera outside limits.
## Run: godot --headless --fixed-fps 60 -- doors

const Rooms = preload("res://scripts/data/rooms.gd")
var fails := 0
var passes := 0

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.reset_state()
	Game.state.seen_cutscenes = ["prologue", "opening"]
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
	Game.state.bosses = ["abbess", "warden", "ondrel", "cantor", "hymn"]
	Game.state.opened = ["gate_parish_nave", "gate_orchard_groves", "gate_parish_crypt", "gate_underchoir_ascent", "seal"]
	Game.state.hp_max = 99
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await get_tree().create_timer(0.5).timeout
	await _run()
	await _orchard_descent()
	print("==== DOORS DONE: %d passed, %d failed ====" % [passes, fails])
	get_tree().quit(1 if fails > 0 else 0)

func frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

func solid_at(w, p: Vector2) -> bool:
	var rows: Array = w.room.rows
	var tx := int(floor(p.x / 16.0)); var ty := int(floor(p.y / 16.0))
	if tx < 0 or ty < 0 or ty >= rows.size() or tx >= rows[0].length():
		return false
	return "#".contains(rows[ty][tx])

func _run() -> void:
	var w = Game.world
	var p: Player = w.player
	for id in Rooms.ROOMS.keys():
		var r: Dictionary = Rooms.ROOMS[id]
		for ex in r.exits:
			w.load_room(id, {})
			for e in w.entities.get_children():
				if e is Enemy: e.queue_free()
			await frames(2)
			var size := Vector2(r.size[0], r.size[1]) * 16
			var a0 := float(ex.a0); var a1 := float(ex.a1)
			var start := Vector2.ZERO
			var push := ""
			match ex.side:
				"E": start = Vector2(size.x - 10, (a1 + 1) * 16 - 1); push = "move_right"
				"W": start = Vector2(10, (a1 + 1) * 16 - 1); push = "move_left"
				"S", "N":
					# start where this opening and the target's opening really overlap in world space
					var t: Dictionary = Rooms.ROOMS[ex.to]
					var lo: float = max(float(r.pos[0]) + a0, float(t.pos[0]) + float(ex.b0))
					var hi: float = min(float(r.pos[0]) + a1, float(t.pos[0]) + float(ex.b1))
					if hi < lo:
						print("INFO %s %s -> %s: openings do not overlap (no real passage)" % [id, ex.side, ex.to])
						continue
					var cx: float = ((lo + hi + 1.0) * 0.5 - float(r.pos[0])) * 16.0
					start = Vector2(cx, size.y - 20) if ex.side == "S" else Vector2(cx, 30)
					push = ""
			p.global_position = w._unstick(start)
			p.velocity = Vector2.ZERO
			p.hp = 99
			p._set_state(Player.S.NORMAL)
			w._cam_pos = w._camera_target()
			var target: String = ex.to
			var reached := false
			var t := 0
			var log := []
			while t < 240 and not reached:
				if push != "": Input.action_press(push)
				if ex.side == "N": p.velocity.y = min(p.velocity.y, -360.0)
				await get_tree().physics_frame
				t += 1
				if w.room_id == target and not w.transitioning:
					reached = true
			Input.action_release("move_right"); Input.action_release("move_left")
			var tag := "%s %s[%d-%d] -> %s" % [id, ex.side, ex.a0, ex.a1, target]
			if not reached:
				fails += 1
				print("FAIL %s: never arrived (in %s at %s)" % [tag, w.room_id, p.global_position])
				continue
			# watch the arrival
			var problems := []
			var hops := 0
			var last_room: String = w.room_id
			var steer := ""
			if ex.side == "N":
				steer = "move_right" if p.global_position.x < w.room_size.x * 0.5 else "move_left"
			for k in 90:
				for e in w.entities.get_children():
					if e is Enemy: e.queue_free()
				if steer != "" and k < 40: Input.action_press(steer)
				elif steer != "": Input.action_release(steer)
				await get_tree().physics_frame
				if w.room_id != last_room:
					hops += 1
					last_room = w.room_id
				var gp := p.global_position
				if solid_at(w, gp + Vector2(0, -12)) and "inside terrain" not in problems:
					problems.append("inside terrain at %s" % gp)
				var cam: Vector2 = w.camera.get_screen_center_position()
				if cam.x < -1 or cam.y < -1 or cam.x > w.room_size.x + 1 or cam.y > w.room_size.y + 1:
					if not problems.has("camera"): problems.append("camera")
			if hops > 0 and w.room_id != target:
				var water_channel: bool = id == "reservoir_halls" and w.room_id == "reservoir_flooded"
				if water_channel:
					print("INFO %s: arrived underwater and sank on through the Stair's pool into the Flooded Machinery (by design)" % tag)
				else:
					problems.append("bounced to %s" % w.room_id)
			if p.hp < 99:
				problems.append("took damage on arrival (hazard?) hp=%d" % p.hp)
			if p.dead:
				problems.append("died")
			if problems.is_empty():
				passes += 1
			else:
				fails += 1
				print("FAIL %s: %s" % [tag, ", ".join(problems)])


var _adv := 0
func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible and not w.dialogue._wait_choice:
		_adv += 1
		if _adv % 4 == 0: w.dialogue.advanced.emit()

func check(c: bool, what: String) -> void:
	if c:
		passes += 1; print("PASS ", what)
	else:
		fails += 1; print("FAIL ", what)

## The reported bug, end to end: Groves of Ash -> ring the Silent Bell -> drop into the Drowned Stair -> climb back.
func _orchard_descent() -> void:
	var w = Game.world
	var p: Player = w.player
	Game.state.opened.erase("gate_orchard_groves")
	Game.state.abilities = ["echo_step", "toll_strike"]
	w.load_room("orchard_groves", {})
	await frames(3)
	var bell: Node = null
	for e in w.entities.get_children():
		if e is SilentBell: bell = e
		elif e is Enemy: e.queue_free()
	check(bell != null and w.gate_nodes.size() > 0, "Groves: Silent Bell and closed gate present")
	p.global_position = w._unstick(bell.global_position + Vector2(-16, -2))
	p.velocity = Vector2.ZERO
	await frames(30)
	Input.action_release("interact"); await frames(1)
	Input.action_press("interact"); await frames(2); Input.action_release("interact")
	var n := 0
	while not Game.is_opened("gate_orchard_groves") and n < 300:
		await frames(1); n += 1
	check(Game.is_opened("gate_orchard_groves"), "Groves: ringing the bell (interact button) opens the gate")
	await frames(90)
	# walk left from the bell into the gate shaft and fall
	var t := 0
	while w.room_id == "orchard_groves" and t < 600:
		Input.action_press("move_left")
		await frames(1); t += 1
	Input.action_release("move_left")
	check(w.room_id == "reservoir_stair", "Groves: walking into the open shaft drops the pilgrim into the Drowned Stair (%s)" % w.room_id)
	var bounced := false
	for k in 180:
		await frames(1)
		if w.room_id != "reservoir_stair": bounced = true
	check(not bounced and not p.dead and p.is_on_floor(), "Stair: lands on a floor and stays (no bounce, no death) at %s" % p.global_position)
	var cam: Vector2 = w.camera.get_screen_center_position()
	check(cam.x >= 0 and cam.y >= 0 and cam.x <= w.room_size.x and cam.y <= w.room_size.y, "Stair: camera inside room")
	check(not p.control_locked and not w.touch._hidden, "Stair: controls and UI present")
