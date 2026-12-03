extends Node
## 4.0 screenshots: title menu, Chapter Replay, Test Select, the bell-pull sequence, the opening film and
## the in-world awakening. Run under xvfb: -- shots_v4 out=DIR [lang=ka]
var out := "user://shots/"
var lang := "en"

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("lang="): lang = a.substr(5)
	DirAccess.make_dir_recursive_absolute(out)
	Game.set_setting("lang", lang)
	await _run()
	Game.set_setting("lang", "en")
	get_tree().quit()

func f(n: int) -> void:
	for i in n: await get_tree().process_frame

func secs(s: float) -> void:
	await get_tree().create_timer(s).timeout

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + lang + "_" + name + ".png")
	print("shot ", name)

func wait_t(film, t: float) -> void:
	while is_instance_valid(film) and film.now() < t:
		await get_tree().process_frame

func _press(m, text: String) -> void:
	for b in m.menu.get_children():
		if b.text == text:
			b.pressed.emit()
			return
	print("no button ", text)

func _run() -> void:
	await secs(4.0)
	var m = get_tree().current_scene
	await shot("m01_menu")
	await secs(3.0)
	await shot("m02_menu_drift")
	_press(m, "CHAPTER REPLAY")
	await secs(0.6)
	await shot("m03_chapter_replay")
	var sc: ScrollContainer = m.overlay.find_children("*", "ScrollContainer", true, false)[0]
	sc.scroll_vertical = 400
	await secs(0.3)
	await shot("m04_chapter_replay_scrolled")
	m._close_overlay()
	if OS.is_debug_build():
		_press(m, "TEST SELECT")
		await secs(0.6)
		await shot("m05_test_select")
		m._close_overlay()
	_press(m, "SETTINGS")
	await secs(0.6)
	await shot("m06_settings")
	m._close_overlay()
	_press(m, "CREDITS")
	await secs(0.6)
	await shot("m07_credits")
	m._close_overlay()
	await secs(0.5)
	Game.delete_save()
	m._build_menu()
	_press(m, "NEW GAME")
	var prev := 0.0
	for t in [1.2, 3.2, 4.1, 4.9, 5.4, 6.2, 7.4, 8.6]:
		await secs(t - prev)
		prev = t
		await shot("b_%02d" % int(t * 10))
		if get_tree().current_scene != m: break
	while not (get_tree().current_scene is Film):
		await f(5)
	var film = get_tree().current_scene
	for t in [1.5, 9.5, 13.0, 15.8, 19.0, 23.0, 25.5, 28.5, 31.5, 35.0, 39.0, 42.6, 45.0, 47.5, 51.5, 54.0, 58.0, 63.0, 69.0, 73.0, 76.0]:
		await wait_t(film, t)
		if not is_instance_valid(film): break
		await shot("o_%04.1f" % t)
	while Game.world == null:
		await f(5)
	var w = Game.world
	await secs(4.0)
	await shot("w01_wake")
	while w.cutscene.running:
		if w.dialogue.visible:
			await shot("w02_line")
			w.dialogue.advanced.emit()
			await secs(0.8)
		await f(4)
	await secs(1.0)
	await shot("w03_play")
