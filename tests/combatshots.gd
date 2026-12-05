extends Node
## Captures each attack mid-swing and on impact. Run under xvfb: -- combatshots out=DIR/
var out := "user://combat/"

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(2340, 1080)
	Game.reset_state()
	Game.sandbox = true
	Game.state.seen_cutscenes = ["prologue", "opening", "intro_abbess", "intro_warden", "intro_ondrel", "intro_cantor", "intro_hymn"]
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
	Game.state.hp_max = 99
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await get_tree().create_timer(0.5).timeout
	await _run()
	Game.quit_game()

func f(n: int) -> void:
	for i in n: await get_tree().physics_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")

func press(a: String, hold := 1) -> void:
	Input.action_press(a)
	await f(hold)
	Input.action_release(a)

func _run() -> void:
	var w = Game.world
	w.load_room("parish_outskirts", {})
	w.hud.visible = false
	w.touch.visible = false
	var p = w.player
	await f(30)
	var enemy = null
	for e in w.entities.get_children():
		if e.is_in_group("enemy"): enemy = e
	var seq := [["attack1", "", 1], ["attack2", "", 1], ["attack3", "", 1], ["up", "move_up", 1], ["heavy", "", 50]]
	var k := 0
	for s in seq:
		p.global_position = Vector2(560, w.floor_below(Vector2(560, 100)) - 1)
		p.facing = 1
		if enemy and is_instance_valid(enemy):
			enemy.global_position = p.global_position + Vector2(30, 0)
			enemy.hp = 99
		w._cam_pos = w._camera_target()
		await f(20)
		if s[0] == "attack2" or s[0] == "attack3":
			for j in (1 if s[0] == "attack2" else 2):
				await press("attack")
				await f(8)
		if s[1] != "": Input.action_press(s[1])
		Input.action_press("attack")
		if s[2] > 1:
			await f(s[2])
			await shot("%02d_%s_charge" % [k, s[0]])
		else:
			await f(1)
		Input.action_release("attack")
		for fr in [3, 3, 3]:
			await f(fr)
			await shot("%02d_%s_%d" % [k, s[0], fr])
			k += 1
		if s[1] != "": Input.action_release(s[1])
		await f(30)
	# air attack
	p.global_position = Vector2(560, w.floor_below(Vector2(560, 100)) - 1)
	await f(10)
	await press("jump", 6)
	await f(8)
	await press("attack")
	for fr in [3, 3, 3]:
		await f(fr)
		await shot("%02d_air" % k); k += 1
	print("==== COMBATSHOTS DONE ====")
