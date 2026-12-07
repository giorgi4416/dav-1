extends Node
## Cinematic capture: plays a film in the real engine and saves a frame every `every` seconds, so a whole
## sequence can be watched frame by frame (and assembled into video with ffmpeg).
## Run under xvfb:  -- filmshots film=opening|revelation|keeper|unsung|lullaby out=DIR [every=0.5] [lang=ka] [limit=S]
## ("opening" starts a New Game and records the in-world awakening.)
var out := "user://film/"
var film := "opening"
var every := 0.5
var lang := "en"
var limit := 200.0

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
		if a.begins_with("film="): film = a.substr(5)
		if a.begins_with("every="): every = float(a.substr(6))
		if a.begins_with("lang="): lang = a.substr(5)
		if a.begins_with("limit="): limit = float(a.substr(6))
	DirAccess.make_dir_recursive_absolute(out)
	Game.set_setting("lang", lang)
	Game.reset_state()
	var path := "res://scenes/opening.tscn"
	match film:
		"revelation":
			Game.set_flag("_replay_film")
			path = "res://scenes/prologue.tscn"
		"opening":
			path = "res://scenes/world.tscn"
		_:
			Game.state["ending"] = film
			path = "res://scenes/ending.tscn"
	get_tree().change_scene_to_file(path)
	await get_tree().process_frame
	await get_tree().process_frame
	var scene := get_tree().current_scene
	var t := 0.0
	var n := 0
	while t < limit:
		await get_tree().create_timer(every).timeout
		t += every
		var cur := get_tree().current_scene
		if cur != scene or cur == null:
			break
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out + "%s_%04d.png" % [film, n])
		n += 1
	print("==== FILMSHOTS DONE: %s %d frames (%.1f s) ====" % [film, n, t])
	Game.set_setting("lang", "en")
	Game.quit_game()
