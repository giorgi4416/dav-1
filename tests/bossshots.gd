extends Node
## Each guardian awake and fighting (pilgrim kept alive), captured every 0.4 s. xvfb: -- bossshots out=DIR/ [only=id]
var out := "user://bossshots/"
var only := ""
var step := 0.4
const ROOMS := {"abbess": "abbess_sanctum", "warden": "warden_garden", "ondrel": "glass_basin", "cantor": "cantor_apse", "hymn": "bell_heart"}

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("only="): only = a.substr(5)
		if a.begins_with("step="): step = float(a.substr(5))
	DirAccess.make_dir_recursive_absolute(out)
	get_window().size = Vector2i(2340, 1080)
	Game.reset_state()
	Game.sandbox = true
	Game.state.abilities = ["echo_step", "toll_strike", "rising_verse", "edas_melody"]
	Game.state.seen_cutscenes = ["prologue", "opening"]
	Game.state.hp_max = 999
	get_tree().change_scene_to_file("res://scenes/world.tscn")
	await get_tree().create_timer(0.5).timeout
	await _run()
	Game.quit_game()

func _process(_d: float) -> void:
	var w = Game.world
	if w and is_instance_valid(w) and w.dialogue.visible and Engine.get_process_frames() % 6 == 0:
		if w.dialogue._wait_choice: w.dialogue.chosen.emit(0)
		else: w.dialogue.advanced.emit()

func shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")

func _run() -> void:
	var w = Game.world
	for id in ROOMS:
		if only != "" and id != only: continue
		Game.state.bosses = []
		if id == "hymn":
			Game.state.bosses = ["abbess", "warden", "ondrel", "cantor"]
		w.load_room(ROOMS[id], {})
		w.touch.visible = false
		await get_tree().create_timer(0.3).timeout
		var b = w.active_boss
		if b == null:
			print("no boss ", id); continue
		w.player.global_position = b.global_position + Vector2(-90, 0)
		w.player.global_position.y = w.floor_below(w.player.global_position + Vector2(0, -20)) - 1
		var n := 0
		var t0 := Time.get_ticks_msec()
		var intro_shot := false
		while Time.get_ticks_msec() - t0 < 26000 and n < 30:
			w.player.hp = 999
			await get_tree().create_timer(step).timeout
			if w.cutscene.running and not intro_shot and Time.get_ticks_msec() - t0 > 1500:
				intro_shot = true
				await shot("%s_intro" % id)
			if b.fighting:
				await shot("%s_%02d" % [id, n])
				n += 1
				# keep the pilgrim in the fight at a readable distance
				var dx: float = w.player.global_position.x - b.global_position.x
				if absf(dx) > 140 or absf(dx) < 40:
					w.player.global_position.x = b.global_position.x + (-90 if dx < 0 else 90)
		print("boss ", id, " shots ", n)
	print("==== BOSSSHOTS DONE ====")
