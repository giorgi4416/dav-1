extends Node
## Visual tour: every room at several positions along its width, at S23 aspect. Run under xvfb:
##   -- roomshots out=DIR/ [only=room_id] [boss=1]
const Rooms = preload("res://scripts/data/rooms.gd")
var out := "user://roomshots/"
var only := ""
var boss := false

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("only="): only = a.substr(5)
		if a == "boss=1": boss = true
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
	for i in n: await get_tree().process_frame

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")

func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible and Engine.get_process_frames() % 4 == 0:
		if w.dialogue._wait_choice: w.dialogue.chosen.emit(0)
		else: w.dialogue.advanced.emit()

func _run() -> void:
	var w = Game.world
	var p = w.player
	for id in Rooms.ROOMS.keys():
		if only != "" and id != only: continue
		var r: Dictionary = Rooms.ROOMS[id]
		Game.state.bosses = [] if boss else ["abbess", "warden", "ondrel", "cantor", "hymn"]
		w.load_room(id, {})
		w.hud.visible = false
		w.touch.visible = false
		await f(20)
		var W: int = r.size[0] * 16
		var H: int = r.size[1] * 16
		var n: int = clampi(int(ceil(W / 380.0)), 1, 6)
		var ys := [H - 40]
		if H > 300: ys = [H - 40, H / 2, 60]
		var k := 0
		for y in ys:
			for i in n:
				var x: float = 200.0 + (W - 400.0) * (float(i) / max(1, n - 1)) if n > 1 else W / 2.0
				var fy: float = w.floor_below(Vector2(x, y)) - 1
				if fy > H or fy < 0: fy = y
				p.global_position = Vector2(x, fy)
				p.velocity = Vector2.ZERO
				w._cam_pos = w._camera_target()
				await f(25)
				await shot("%s_%d" % [id, k])
				k += 1
		print("room ", id, " ", k)
	print("==== ROOMSHOTS DONE ====")
