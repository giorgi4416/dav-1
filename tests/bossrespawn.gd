extends Node
## Guardian respawn test: enter each boss arena through its real door, die three times mid-fight, and
## record where the pilgrim respawns. Then restart (reload the save) and check again. Run: -- bossrespawn
const Rooms = preload("res://scripts/data/rooms.gd")
const ARENAS := [
	# boss id, arena room, neighbour room to walk in from, direction to walk, a far-away vigil room lit earlier
	["cantor", "cantor_apse", "bell_gallery", "move_left", "underchoir_descent"],
	["abbess", "abbess_sanctum", "parish_belfry", "move_right", "parish_square"],
	["warden", "warden_garden", "orchard_canopy", "move_right", "orchard_groves"],
	["ondrel", "glass_basin", "reservoir_flooded", "move_right", "reservoir_stair"],
	["hymn", "bell_heart", "last_spiral", "move_right", "last_threshold"],
]
var fails := 0
var passes := 0

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.delete_save()
	Game.reset_state()
	Game.state.seen_cutscenes = ["prologue", "opening", "intro_abbess", "intro_warden", "intro_ondrel", "intro_cantor", "intro_hymn"]
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
	Game.state.opened = ["seal", "gate_parish_nave", "gate_orchard_groves", "gate_parish_crypt", "gate_underchoir_ascent"]
	Game.state.hp_max = 8
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await get_tree().create_timer(0.5).timeout
	for a in ARENAS:
		if "only_cantor" in OS.get_cmdline_user_args() and a[0] != "cantor": continue
		await _arena(a)
	print("==== BOSSRESPAWN DONE: %d passed, %d failed ====" % [passes, fails])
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

func _arena_vigil(w) -> Node:
	for n in w.entities.get_children():
		if n is Vigil: return n
	return null

func _arena(a: Array) -> void:
	var boss_id: String = a[0]; var arena: String = a[1]; var from: String = a[2]; var dir: String = a[3]
	Game.state.bosses = ["abbess", "warden", "ondrel", "cantor", "hymn"].filter(func(b): return b != boss_id)
	Game.state.vigil_room = a[4]                     # a Vigil lit rooms earlier
	var w = Game.world
	var p: Player = w.player
	w.load_room(from, {})
	await frames(3)
	for e in w.entities.get_children():
		if e is Enemy: e.queue_free()
	# stand just inside the door that leads to the arena, then walk through it
	var ex: Dictionary = {}
	for e in Rooms.ROOMS[from].exits:
		if e.to == arena: ex = e
	var sz: Vector2 = w.room_size
	var y: float = (float(ex.a1) + 1.0) * 16.0 - 1.0
	p.global_position = w._unstick(Vector2(sz.x - 24 if ex.side == "E" else 24, y))
	p.velocity = Vector2.ZERO
	var entered := false
	for i in 600:
		Input.action_press(dir)
		if p.is_on_floor() and p.is_on_wall(): Input.action_press("jump")
		else: Input.action_release("jump")
		await frames(1)
		if w.room_id == arena: entered = true; break
	Input.action_release(dir); Input.action_release("jump")
	check(entered, "%s: walked into %s through the door" % [boss_id, arena])
	if not entered: return
	await frames(30)
	var v := _arena_vigil(w)
	print("   %s: arena vigil=%s  respawn room now=%s" % [boss_id, v != null, Game.state.vigil_room])
	check(Game.state.vigil_room == arena, "%s: entering the arena activated its checkpoint (respawn room = %s)" % [boss_id, Game.state.vigil_room])
	for attempt in 3:
		var boss = w.active_boss
		if boss == null:
			check(false, "%s: boss present" % boss_id); return
		p.global_position = Vector2(boss.global_position.x + (110 if dir == "move_left" else -110), boss.global_position.y - 2)
		var woke := await until(func(): return is_instance_valid(boss) and boss.fighting, 25.0)
		check(woke, "%s #%d: fight begins" % [boss_id, attempt + 1])
		await frames(40)
		boss.hp = int(boss.max_hp * 0.4)
		p._invuln = 0
		p.take_hit({"damage": 999, "parryable": false, "source": null, "position": p.global_position})
		await until(func(): return not p.dead and not w.transitioning and w.fade_rect.color.a < 0.05, 15.0)
		await frames(10)
		var v2 := _arena_vigil(w)
		var dist: float = p.global_position.distance_to(v2.global_position) if v2 else 9999.0
		print("   %s #%d: respawned in %s at %s (%.0f px from the arena Vigil)" % [boss_id, attempt + 1, w.room_id, p.global_position, dist])
		check(w.room_id == arena and dist < 48, "%s #%d: respawn beside the arena (in %s)" % [boss_id, attempt + 1, w.room_id])
		check(p.hp == Game.state.hp_max and not p.control_locked and not w.touch._hidden, "%s #%d: full health, controls & UI" % [boss_id, attempt + 1])
		var nb = w.active_boss
		check(nb != null and not nb.fighting and nb.hp == nb.max_hp and w.boss_walls == null, "%s #%d: boss reset for a fresh attempt" % [boss_id, attempt + 1])
	# restart the game: memory wiped, save reloaded, Continue
	Game.reset_state()
	check(Game.load_game() and Game.state.vigil_room == arena, "%s: checkpoint persists after restart (save says %s)" % [boss_id, Game.state.vigil_room])
	Game.continue_game()
	await until(func(): return Game.world != null and is_instance_valid(Game.world) and Game.world.room_id == arena, 10.0)
	await frames(30)
	w = Game.world
	var v3 := _arena_vigil(w)
	check(w.room_id == arena and v3 != null and w.player.global_position.distance_to(v3.global_position) < 48, "%s: Continue starts beside the arena (in %s)" % [boss_id, w.room_id])
