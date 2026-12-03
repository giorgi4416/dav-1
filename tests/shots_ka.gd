extends Node
## Georgian UI screenshots + untranslated-text detector. Run under xvfb: -- shots_ka out=DIR
var out := "user://shots/"
var latin := RegEx.new()
var found := {}

func _ready() -> void:
	call_deferred("_start")

func _start() -> void:
	reparent(get_tree().root)
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="): out = a.substr(4)
	DirAccess.make_dir_recursive_absolute(out)
	latin.compile("[A-Za-z]{3,}")
	await _run()
	print("UNTRANSLATED TOTAL: ", found.size())
	for k in found.keys(): print("UNTRANSLATED: ", k)
	get_tree().quit()

func f(n: int) -> void:
	for i in n: await get_tree().process_frame

## every visible Control's on-screen text must be Georgian (Latin allowed only for FPS/ALPHA/version tags)
func scan() -> void:
	for n in get_tree().root.find_children("*", "Control", true, false):
		var c: Control = n
		if not c.is_visible_in_tree(): continue
		var t := ""
		if c is Label: t = c.text
		elif c is Button: t = c.text
		elif c is RichTextLabel: t = c.text
		if t == "": continue
		var shown := t if c.auto_translate_mode == Node.AUTO_TRANSLATE_MODE_DISABLED else c.tr(t)
		var cleaned := shown.replace("ALPHA", "").replace("FPS", "").replace("Godot", "").replace("Engine", "").replace("Unifont", "").replace("GNU", "").replace("Vigil", "").replace("tools/art", "").replace("tools/audio", "").replace("English", "").replace("SIL", "").replace("OFL", "").replace("MIT", "")
		if latin.search(cleaned) and not found.has(shown):
			found[shown] = true

func shot(name: String) -> void:
	scan()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + name + ".png")
	print("shot ", name)

func _run() -> void:
	Game.delete_save()
	Game.set_setting("lang", "ka")
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	await get_tree().create_timer(5.0).timeout
	var mm = get_tree().current_scene
	print("TITLE menu children=", mm.menu.get_child_count(), " modulate=", mm.menu.modulate.a, " visible=", mm.menu.visible, " rect=", mm.menu.get_global_rect())
	await shot("k01_title")
	if "titleonly" in OS.get_cmdline_user_args():
		return
	get_tree().current_scene._settings()
	await f(20)
	await shot("k02_settings")
	Game.new_game()
	await f(10)
	var pro = get_tree().current_scene
	while pro.now() < 19.5: await f(2)
	await shot("k03_opening_caption")
	while pro.now() < 74.0: await f(2)
	await shot("k04_opening_title")
	pro.skip()
	while Game.world == null: await f(5)
	var w = Game.world
	while w.cutscene.running:
		if w.dialogue.visible and not get_meta("dlg_shot", false):
			await f(40)
			set_meta("dlg_shot", true)
			await shot("k05_dialogue")
		if w.dialogue.visible: w.dialogue.advanced.emit()
		await f(6)
	await f(40)
	await shot("k06_hud_hint")
	w.load_room("parish_square", {})
	for n in w.entities.get_children():
		if n is Npc:
			w.player.global_position = n.global_position + Vector2(-20, 0)
			n.interact(w.player)
			await f(70)
			await shot("k07_npc")
			while w.dialogue.visible:
				w.dialogue.advanced.emit(); await f(4)
	for n in w.entities.get_children():
		if n is Vigil:
			w.player.global_position = n.global_position + Vector2(12, 0)
			n.interact(w.player)
			await f(60)
			await shot("k08_vigil_menu")
			w.dialogue.chosen.emit(0)
	await f(200)
	await shot("k09_after_rest_toast")
	while w.resting or w.transitioning: await f(5)
	w.pause_menu.open(); await f(10)
	await shot("k10_pause_map")
	w.pause_menu._show("journal"); await f(10)
	await shot("k11_memories")
	w.pause_menu._show("abilities"); await f(10)
	await shot("k12_abilities")
	w.pause_menu._show("settings"); await f(10)
	await shot("k13_pause_settings")
	# switch language live, then back
	Game.set_setting("lang", "en"); await f(10)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "k14_switched_to_en.png")
	Game.set_setting("lang", "ka"); await f(10)
	w.pause_menu.close(); await f(5)
	# boss intro + bar
	Game.state.bosses = []
	w.load_room("abbess_sanctum", {})
	var boss = w.active_boss
	w.player.global_position = Vector2(boss.global_position.x - 120, boss.global_position.y - 2)
	var shotc := false
	while is_instance_valid(boss) and not boss.fighting:
		if w.cutscene.card_title.modulate.a > 0.8 and not shotc:
			shotc = true; await shot("k15_boss_card")
		if w.dialogue.visible: w.dialogue.advanced.emit()
		await f(3)
	for i in 120:
		w.player.hp = 99; await f(1)
	await shot("k16_boss_bar")
	# memory vision
	Game.state.bosses = ["abbess"]
	w.load_room("parish_outskirts", {})
	w.cutscene.memory_vision("mem_lullaby")
	await f(160)
	await shot("k17_memory_card")
	while w.cutscene.running:
		if w.dialogue.visible and not get_meta("mv", false):
			set_meta("mv", true); await f(60); await shot("k18_memory_dialogue")
		if w.dialogue.visible: w.dialogue.advanced.emit()
		await f(5)
	Game.state.ending = "lullaby"
	get_tree().change_scene_to_file("res://scenes/ending.tscn")
	await f(560)
	await shot("k19_ending")
