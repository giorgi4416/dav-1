extends Node
## Captures screenshots of key moments at Galaxy S23 resolution (2340x1080). Run under a display:
##   xvfb-run -s "-screen 0 2340x1080x24" godot --rendering-driver opengl3 -- shots

var out := "user://shots/"

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(2340, 1080)
	await _run()
	get_tree().quit()

func f(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out + name + ".png")
	print("shot ", name, " ", img.get_size())

func _skip_dialogue() -> void:
	var w = Game.world
	while w and w.dialogue.visible:
		w.dialogue.advanced.emit()
		await f(2)

func _room(id: String, x: float, y := -1.0, frames := 40) -> void:
	var w = Game.world
	w.load_room(id, {})
	if x >= 0:
		var pos := Vector2(x, y if y >= 0 else w.player.global_position.y)
		if y < 0:
			pos.y = w.floor_below(Vector2(x, 0)) - 1
		w.player.global_position = pos
		w._cam_pos = w._camera_target()
	await f(frames)

func _run() -> void:
	Game.delete_save()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await f(10)
	# title (main.gd skipped autotest branch, it's "shots") — let the logo fade in
	await f(200)
	await shot("01_title")
	Game.new_game()
	await f(10)
	# opening: grab a few moments
	await f(320)
	await shot("02_opening_caption")
	await f(420)
	await shot("03_opening_city")
	var w = Game.world
	while w.cutscene.running:
		if w.dialogue.visible:
			await shot("04_opening_dialogue")
			await _skip_dialogue()
		await f(5)
	await f(30)
	await shot("05_gameplay_outskirts")
	Game.state.bosses = ["abbess", "warden", "ondrel", "cantor"]
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
	await _room("parish_square", 330)
	await shot("06_square")
	# talk to Maud
	for n in w.entities.get_children():
		if n is Npc:
			w.player.global_position = n.global_position + Vector2(-20, 0)
			n.interact(w.player)
			await f(60)
			await shot("07_dialogue_maud")
			await _skip_dialogue()
	await _room("parish_nave", 200, 400)
	await shot("08_nave")
	await _room("orchard_groves", 300)
	await shot("09_orchard")
	await _room("reservoir_halls", 340)
	await shot("10_reservoir")
	await _room("underchoir_nave", 420)
	await shot("11_underchoir")
	await _room("last_spiral", 120)
	await shot("12_lastbell")
	# combat with an enemy close
	await _room("parish_square", 600)
	var en = load("res://scripts/actors/enemies/parishioner.gd").new()
	en.position = w.player.global_position + Vector2(34, 0)
	w.entities.add_child(en)
	await f(20)
	Input.action_press("attack")
	await f(4)
	Input.action_release("attack")
	await f(3)
	await shot("13_combat")
	await f(60)
	# a boss
	Game.state.bosses = []
	await _room("abbess_sanctum", 300)
	var boss = w.active_boss
	w.player.global_position = Vector2(boss.global_position.x - 120, boss.global_position.y - 2)
	while not boss.fighting:
		if w.dialogue.visible:
			await _skip_dialogue()
		await f(3)
	w.player.hp = 99
	for i in 200:
		w.player.hp = 99
		await f(1)
	await shot("14_boss_abbess")
	await _room("cantor_apse", 300)
	boss = w.active_boss
	w.player.global_position = Vector2(boss.global_position.x - 120, boss.global_position.y - 2)
	while not boss.fighting:
		if w.dialogue.visible:
			await _skip_dialogue()
		await f(3)
	for i in 260:
		w.player.hp = 99
		await f(1)
	await shot("15_boss_cantor")
	# memory vision
	Game.state.bosses = ["abbess", "warden", "ondrel", "cantor"]
	await _room("parish_outskirts", 300)
	w.cutscene.memory_vision("mem_lullaby")
	await f(150)
	await shot("16_memory_vision")
	while w.cutscene.running:
		await _skip_dialogue()
		await f(5)
	# pause menu tabs
	w.pause_menu.open()
	await f(20)
	await shot("17_pause_map")
	w.pause_menu._show("journal")
	await f(10)
	await shot("18_pause_journal")
	w.pause_menu._show("settings")
	await f(10)
	await shot("19_pause_settings")
	w.pause_menu.close()
	await f(5)
	# ending
	Game.state.ending = "lullaby"
	get_tree().change_scene_to_file("res://scenes/ending.tscn")
	await f(600)
	await shot("20_ending_lullaby")
