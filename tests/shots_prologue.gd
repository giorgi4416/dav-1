extends Node
## Screenshots of the prologue + Region I polish. Run under xvfb with: -- shots_prologue out=DIR
var out := "user://shots/"

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	await _run()
	get_tree().quit()

func f(n: int) -> void:
	for i in n: await get_tree().process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("shot ", name)

func wait_t(pro, t: float) -> void:
	while pro.now() < t:
		await get_tree().process_frame

func _run() -> void:
	Game.delete_save()
	Game.new_game()
	await f(10)
	var pro = get_tree().current_scene
	for t in [8.0, 20.0, 35.0, 41.5, 44.0, 52.0, 61.0, 71.0]:
		await wait_t(pro, t)
		await shot("p_%02d" % int(t))
	while Game.world == null:
		await f(5)
	var w = Game.world
	await f(200)
	await shot("w_01_wake")
	while w.cutscene.running:
		if w.dialogue.visible:
			w.dialogue.advanced.emit()
		await f(4)
	await f(60)
	await shot("w_02_outskirts")
	w.load_room("parish_square", {})
	w.player.global_position = Vector2(640, w.floor_below(Vector2(640, 0)) - 1)
	await f(60)
	await shot("w_03_square_memory")
	w.load_room("parish_nave", {})
	w.player.global_position = Vector2(300, w.floor_below(Vector2(300, 380)) - 1)
	await f(60)
	await shot("w_04_nave_bell")
	w.player.global_position = Vector2(400, 300)
	await f(60)
	await shot("w_05_nave_mid")
	w.load_room("parish_square", {})
	for n in w.entities.get_children():
		if n is Vigil:
			w.player.global_position = n.global_position + Vector2(12, 0)
			n.interact(w.player)
	await f(40)
	await shot("w_06_vigil_menu")
	w.dialogue.chosen.emit(0)
	await f(50)
	await shot("w_07_resting")
	await f(200)
	await shot("w_08_after_rest")
	w.pause_menu.open()
	w.pause_menu._show("journal")
	await f(10)
	await shot("w_09_memories")
	w.pause_menu.close()
