extends CanvasLayer
class_name Cutscene
## Cinematic director: letterbox, camera moves, captions, title cards, memory visions,
## boss intros/defeats, the final choice and the endings. Sequences are plain async functions.

const Story = preload("res://scripts/data/story.gd")

signal skip_requested

var running := false
var hide_hud := false
var camera_override := false
var camera_point := Vector2.ZERO
var bars: Array = []
var caption: Label
var card_title: Label
var card_sub: Label
var vision: Control
var skip_btn: Button
var _skippable := false
var _skipped := false
var root: Control
var vig: TextureRect             # 4.1: closes in around the subject during in-world cinematics

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.theme()
	add_child(root)
	vision = Control.new()
	vision.set_anchors_preset(Control.PRESET_FULL_RECT)
	vision.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vision.visible = false
	root.add_child(vision)
	vig = TextureRect.new()
	vig.texture = load("res://assets/ui/vignette.png")
	vig.set_anchors_preset(Control.PRESET_FULL_RECT)
	vig.stretch_mode = TextureRect.STRETCH_SCALE
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vig.modulate = Color(0, 0, 0, 0)
	root.add_child(vig)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color(0, 0, 0)
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_right = 1.0
		if i == 0:
			b.anchor_bottom = 0.0; b.offset_bottom = 0
		else:
			b.anchor_top = 1.0; b.anchor_bottom = 1.0; b.offset_top = 0
		root.add_child(b)
		bars.append(b)
	caption = _center_label(0.5, 10)
	card_title = _center_label(0.38, 20)
	card_title.add_theme_color_override("font_color", Color(0.93, 0.82, 0.48))
	card_sub = _center_label(0.52, 10)
	skip_btn = UiTheme.button("Skip >>", func(): _skipped = true; skip_requested.emit())
	skip_btn.custom_minimum_size = Vector2(60, 18)
	skip_btn.anchor_left = 1.0; skip_btn.anchor_right = 1.0
	skip_btn.offset_left = -70; skip_btn.offset_right = -6; skip_btn.offset_top = 4; skip_btn.offset_bottom = 22
	skip_btn.visible = false
	root.add_child(skip_btn)

func _center_label(y: float, size: int) -> Label:
	var l := Label.new()
	l.anchor_left = 0.0; l.anchor_right = 1.0; l.anchor_top = y; l.anchor_bottom = y
	l.offset_top = -20; l.offset_bottom = 20
	l.offset_left = 24; l.offset_right = -24
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", Color(0.95, 0.92, 0.85))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	l.modulate.a = 0.0
	root.add_child(l)
	return l

# ================================================================= primitives
func _alive(n) -> bool:
	if is_instance_valid(n) and n.is_inside_tree():
		return true
	cancel()
	return false

## Abort whatever is playing (room reload, death). Leaves the game controllable.
func cancel() -> void:
	if not running:
		return
	_skipped = true
	W.dialogue.abort()
	_clear_vision()
	end()
var W:
	get: return Game.world

func begin(letterbox := true, hud := true, skippable := false) -> void:
	running = true
	hide_hud = hud
	_skipped = false
	_skippable = skippable
	skip_btn.visible = skippable
	skip_btn.offset_left = -96 if UiTheme.is_ka() else -70
	skip_btn.offset_bottom = 22
	W.player.control_locked = true
	W.player.auto_move = 0.0
	W.touch.release_all()
	if letterbox:
		set_bars(22.0, 0.5)
	W.hud.refresh()

func end() -> void:
	set_bars(0.0, 0.5)
	vignette(0.0, 0.6)
	Engine.time_scale = 1.0
	camera_override = false
	running = false
	hide_hud = false
	skip_btn.visible = false
	W.player.control_locked = false
	W.player.auto_move = 0.0
	W.hud.refresh()

## Darken the frame's edges (a = strength) so the eye goes to the subject.
func vignette(a: float, t := 0.8) -> void:
	create_tween().tween_property(vig, "modulate", Color(0, 0, 0, a), t)

## A short slow-motion beat in real time (e.g. a guardian's last breath); always restores normal speed.
func slowmo(scale_t: float, real_secs: float) -> void:
	Engine.time_scale = scale_t
	await get_tree().create_timer(real_secs, true, false, true).timeout
	Engine.time_scale = 1.0

func set_bars(h: float, t: float) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(bars[0], "offset_bottom", h, t)
	tw.tween_property(bars[1], "offset_top", -h, t)

func wait(t: float) -> void:
	if _skipped:
		return
	await get_tree().create_timer(t).timeout

func cam_to(p: Vector2, t := 1.5) -> void:
	if not camera_override:
		camera_point = W._cam_pos
	camera_override = true
	var tw := create_tween()
	tw.tween_property(self, "camera_point", p, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if not _skipped:
		await tw.finished

func cam_release() -> void:
	camera_override = false

func show_caption(text: String, t := 3.0) -> void:
	if _skipped:
		return
	caption.text = tr(text)
	caption.add_theme_font_size_override("font_size", UiTheme.fs(10))
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.8)
	tw.tween_interval(t)
	tw.tween_property(caption, "modulate:a", 0.0, 0.8)
	await tw.finished

func show_card(title: String, sub: String, t := 2.5) -> void:
	if W and is_instance_valid(W) and W.hud:
		W.hud.clear_overlays()
	card_title.text = tr(title)
	card_sub.text = tr(sub)
	card_title.add_theme_font_size_override("font_size", UiTheme.fs(20) if UiTheme.font().get_string_size(tr(title), HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.fs(20)).x < root.size.x - 40 else UiTheme.fs(10))
	card_sub.add_theme_font_size_override("font_size", UiTheme.fs(10))
	var tw := create_tween().set_parallel()
	tw.tween_property(card_title, "modulate:a", 1.0, 0.6)
	tw.tween_property(card_sub, "modulate:a", 1.0, 1.0).set_delay(0.3)
	await tw.finished
	await get_tree().create_timer(t).timeout
	var tw2 := create_tween().set_parallel()
	tw2.tween_property(card_title, "modulate:a", 0.0, 0.6)
	tw2.tween_property(card_sub, "modulate:a", 0.0, 0.6)
	await tw2.finished

func walk(node: Node2D, to_x: float, speed := 60.0) -> void:
	if node == W.player:
		while abs(W.player.global_position.x - to_x) > 3 and not _skipped:
			W.player.auto_move = sign(to_x - W.player.global_position.x) * (0.5 if speed < 80 else 1.0)
			await get_tree().physics_frame
		W.player.auto_move = 0.0
	else:
		var tw := create_tween()
		tw.tween_property(node, "global_position:x", to_x, abs(node.global_position.x - to_x) / speed)
		await tw.finished

func talk(lines: Array, npc = null) -> void:
	var was_running := running
	if not was_running:
		begin(false, false)
	if npc and is_instance_valid(npc):
		var dir: float = sign(npc.global_position.x - W.player.global_position.x)
		if dir != 0 and int(dir) != W.player.facing:
			W.player.facing = int(dir)
			Sprites.flip_offset(W.player.sprite, "ilyan", dir < 0)
	await W.dialogue.say(lines)
	if not was_running:
		end()

# ================================================================= sequences
func play(name: String) -> void:
	match name:
		"opening": await _opening()

func _opening() -> void:
	# Scene VI of the prologue, inside the game world: the pilgrim wakes in the drowned outskirts.
	begin(true, true, Game.seen("opening"))
	Audio.stop_music(0.1)
	W.fade_rect.color.a = 1.0
	var p: Player = W.player
	p.global_position.x = 70
	p.force_anim("wake")
	p.sprite.pause()
	p.sprite.frame = 0
	camera_point = p.global_position + Vector2(0, -30)
	camera_override = true
	W._cam_pos = camera_point
	await wait(0.6)
	W.fade_in(3.0)
	_rising_motes()
	await wait(2.4)
	Audio.sfx("great_bell", 0.0, -14.0)
	Fx.shake(1.0, 1.0)
	await wait(1.8)
	Audio.music("parish", 4.0)
	p.sprite.play("wake")
	await wait(2.0)
	p.force_anim("idle")
	await wait(0.5)
	p.force_anim("heal")
	Audio.duck(-14, 5.0)
	Audio.sfx("memory")
	await wait(1.6)
	if not _skipped:
		# 4.0: the film already showed what he does not remember; here he only decides to follow the song.
		await W.dialogue.say([["ilyan", "That song... someone sang it to me."], ["ilyan", "I can't remember her face. I can't remember anything."],
			["ilyan", "But the song is still here. I will follow it."]])
	p.force_anim("idle")
	await cam_to(p.global_position + Vector2(160, -60), 2.5)
	Game.mark_seen("opening")
	cam_release()
	end()
	p.force_anim("idle")
	W.hud.refresh_objective(true)

func _rising_motes() -> void:
	# golden memory-motes rising from the rooftops toward the unseen Bell
	for i in 26:
		var m := Sprite2D.new()
		var tex := RoomBuilder.light_texture("light_warm")
		m.texture = tex
		m.scale = Vector2(0.08, 0.08)
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		m.material = mat
		var c: Vector2 = camera_point if camera_override else W._cam_pos
		m.position = c + Vector2(randf_range(-260, 260), randf_range(40, 100))
		W.fx.add_child(m)
		var tw := m.create_tween()
		tw.tween_interval(randf() * 4.0)
		tw.tween_property(m, "position", m.position + Vector2(randf_range(-30, 60), -220), randf_range(4.0, 7.0))
		tw.parallel().tween_property(m, "modulate:a", 0.0, 6.0)
		tw.tween_callback(m.queue_free)

# ----------------------------------------------------------------- memory vision
## 4.1: each memory is a small staged film (MemoryStage): painted parallax setting, animated children,
## a camera that answers each line of dialogue, breathing light, particles, and a dissolve back to the present.
var stage: MemoryStage

func memory_vision(id: String, relive := false) -> void:
	var m: Dictionary = Story.MEMORIES.get(id, {})
	if m.is_empty():
		return
	begin(true, true)
	Audio.music("memory", 2.0)
	Audio.sfx("memory")
	Fx.flash(Color(1, 0.93, 0.78, 0.9), 1.4)
	_build_vision(id)
	vision.visible = true
	vision.modulate = Color(1.6, 1.5, 1.3, 0.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(vision, "modulate", Color(1, 1, 1, 1), 1.6).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await show_card(m.name, "a memory of Eda", 1.4)
	if _skipped:
		return
	var cb := func(i: int, _who: String):
		if is_instance_valid(stage): stage.beat(i)
	W.dialogue.line_started.connect(cb)
	await W.dialogue.say(m.lines)
	W.dialogue.line_started.disconnect(cb)
	if _skipped:            # cancelled (room reload / death): cancel() already cleaned up
		return
	if is_instance_valid(stage):
		stage.dissolve(1.8)
	await wait(1.0)
	var tw2 := create_tween()
	tw2.tween_property(vision, "modulate", Color(1.5, 1.4, 1.2, 0.0), 1.4)
	await tw2.finished
	_clear_vision()
	var mus: String = W.room.music
	Audio.music(W.region if mus == "boss" or mus == "final" else mus, 2.5)
	end()
	if not relive:
		W.hud.toast(tr("Memories of Eda: %d / 8") % Game.memory_count(), 3.0)
		W.autosave()

func _clear_vision() -> void:
	vision.visible = false
	vision.modulate = Color(1, 1, 1, 1)
	for c in vision.get_children():
		c.queue_free()
	stage = null

func _build_vision(id: String) -> void:
	for c in vision.get_children():
		c.queue_free()
	stage = MemoryStage.new()
	vision.add_child(stage)
	stage.setup(id, get_viewport().get_visible_rect().size)

# ----------------------------------------------------------------- the great bell of St. Ulme
func ring_great_bell(bell) -> void:
	begin(true, true)
	var p: Player = W.player
	var side := -1.0 if p.global_position.x < bell.global_position.x else 1.0
	await walk(p, bell.global_position.x + side * 30, 50)
	p.facing = int(-side)
	Sprites.flip_offset(p.sprite, "ilyan", -side < 0)
	vignette(0.7, 1.0)
	await cam_to(bell.global_position + Vector2(0, -50), 1.4)
	if not _alive(bell): return
	# Ilyan hums the fragment he remembers into the bell
	p.force_anim("heal")
	Audio.duck(-18, 6.0)
	Audio.sfx("memory")
	for i in 6:
		var n := Sprite2D.new()
		n.texture = RoomBuilder.light_texture("light_warm")
		n.scale = Vector2(0.06, 0.06)
		n.position = p.global_position + Vector2(-side * -6, -26)
		var mat := CanvasItemMaterial.new(); mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; n.material = mat
		W.fx.add_child(n)
		var tw := n.create_tween()
		tw.tween_interval(i * 0.35)
		tw.tween_property(n, "position", bell.global_position + Vector2(randf_range(-8, 8), -40), 1.2).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(n.queue_free)
	await wait(2.6)
	if not _alive(bell): return
	await W.dialogue.say([["ilyan", "Eda's song. The part I still have."]])
	# the bell answers
	bell.awaken()
	Audio.sfx("door")
	Audio.sfx("toll")
	Game.haptic(80)
	Fx.flash(Color(1, 0.92, 0.7, 0.6), 1.2)
	Fx.shake(5.0, 1.4)
	for k in 5:
		var r := Fx.spawn("parry_ring", bell.global_position + Vector2(0, -34), false, 0, 2.0 + k * 1.6, true)
		if r:
			r.speed_scale = 0.5
	for k in 14:
		Fx.burst(Vector2(randf_range(40, W.room_size.x - 40), randf_range(20, 60)), Color(0.55, 0.5, 0.5), 3, 20, 1.2, 200)
	for l in W.lights:
		if is_instance_valid(l):
			var tw2: Tween = l.create_tween()
			tw2.tween_property(l, "scale", l.scale * 1.5, 0.3)
			tw2.tween_property(l, "scale", l.scale, 1.5)
	await wait(1.6)
	p.force_anim("idle")
	# show what changed: the gate before the Belfry withdraws
	var gate_pos := Vector2(W.room_size.x - 16, 70)
	for g in W.gate_nodes:
		if is_instance_valid(g):
			gate_pos = (Vector2(g.rect.position) + Vector2(g.rect.size) * 0.5) * 16
	await cam_to(gate_pos, 1.6)
	W.open_gates(bell.group)
	await wait(1.4)
	await W.dialogue.say([["", "High above, the gate before the Belfry has opened."]])
	cam_release()
	end()
	W.autosave()
	W.hud.refresh_objective(true)

# ----------------------------------------------------------------- bosses
func boss_intro(boss) -> void:
	var data: Dictionary = Story.BOSSES[boss.boss_id]
	var first := not Game.seen("intro_" + boss.boss_id)
	begin(true, true, not first)
	W.hud.clear_overlays()
	vignette(0.85, 1.2)
	var sig: Color = boss.signature() if boss.has_method("signature") else Color(1, 0.9, 0.75)
	if first:
		# establish the arena first: a slow look across the room before finding its guardian
		var mid := Vector2(W.room_size.x * 0.5, boss.global_position.y - 50)
		await cam_to(mid, 1.3)
		if not _alive(boss): return
		await wait(0.5)
		if not _alive(boss): return
	await cam_to(boss.global_position + Vector2(0, -40), 1.4 if first else 1.0)
	if not _alive(boss): return
	Fx.burst(boss.global_position + Vector2(0, -30), Color(0.9, 0.85, 0.7), 16, 50, 1.4, -20)
	boss.intro_pose()
	if first:
		await W.dialogue.say(data.intro)
	if not _alive(boss): return
	Audio.sfx("roar")
	Fx.shake(3, 0.6)
	# the awakening: the guardian's own light floods the arena, dust shakes loose from the vault
	Fx.flash(Color(sig.r, sig.g, sig.b, 0.35), 0.7)
	var core: Vector2 = boss.global_position + Vector2(0, -36)
	Fx.impact(core, 3.2, true)
	Fx.impact(core, 2.0, false)
	Fx.burst(core, sig, 26, 140, 1.0, 40)
	for k in 10:
		Fx.burst(Vector2(randf_range(30, W.room_size.x - 30), randf_range(10, 40)), Color(0.6, 0.56, 0.54, 0.8), 3, 15, 1.4, 160)
	if not _skipped:
		await show_card(data.title, data.sub, 1.0)
	Game.mark_seen("intro_" + boss.boss_id)
	cam_release()
	end()

func boss_defeat(boss) -> void:
	var bid: String = boss.boss_id
	var data: Dictionary = Story.BOSSES[bid]
	begin(true, true)
	vignette(0.9, 0.5)
	Fx.flash(Color(1, 0.97, 0.9, 0.6), 0.8)
	await slowmo(0.25, 0.9)              # the last blow lands slowly
	await cam_to(boss.global_position + Vector2(0, -40), 1.0)
	if not _alive(boss): return
	if data.death.size() > 0:
		await W.dialogue.say(data.death)
	await wait(0.6)
	if not _alive(boss): return
	boss.dissolve()
	for k in 3:
		Fx.burst(boss.global_position + Vector2(randf_range(-14, 14), -20 - k * 14), Color(0.95, 0.88, 0.65), 14, 40, 1.8, -40)
	Audio.sfx("boss_die")
	Fx.flash(Color(1, 0.95, 0.8, 0.8), 1.5)
	Fx.shake(4, 1.2)
	await wait(1.8)
	var ab: String = data.ability
	if not bid in Game.state.bosses:
		Game.state.bosses.append(bid)
		Game.unlock("bosses", bid)
	Game.state.verses = int(Game.state.verses) + 1
	if ab != "":
		Game.grant_ability(ab)
		var a: Dictionary = Story.ABILITIES[ab]
		Audio.sfx("checkpoint")
		await show_card(a.name, "remembered", 0.8)
		await W.dialogue.say([["", a.text], ["", tr("A Verse of the Bell settles into the blade. (%d of 4)") % Game.state.verses]])
	cam_release()
	end()
	W.unlock_arena()
	Audio.music(W.region, 2.0)
	W.player.refill()
	W.hud.refresh()
	W.autosave()

# ----------------------------------------------------------------- finale
func final_choice(boss) -> void:
	begin(true, true)
	Audio.music("ending", 3.0, false)
	vignette(0.9, 2.0)
	await cam_to(boss.global_position + Vector2(-40, -40), 2.0)
	if not _alive(boss): return
	boss.calm()
	_rising_motes()
	await W.dialogue.say([["hymn", "...Stop. Please."], ["hymn", "If I stop singing, all of it comes back. Every name. Every grave. All at once."],
		["hymn", "I promised. I promised someone I would hold it so he wouldn't have to."], ["ilyan", "You promised me, Eda."],
		["hymn", "...Ilyan?"], ["hymn", "You kept the song."]])
	var full := Game.memory_count() >= 8
	var opts := [
		{"text": "Take her place in the Bell"},
		{"text": "Shatter the Bell"},
		{"text": "Hum the rest of the song" if full else "Hum... (you can't remember the rest)", "enabled": full},
	]
	var idx: int = await W.dialogue.choose(["", "The Bell trembles. What will you do?"], opts)
	var ending: String = ["keeper", "unsung", "lullaby"][idx]
	match ending:
		"keeper":
			await W.dialogue.say([["ilyan", "You held it for thirty years. Let me hold it now."], ["hymn", "You'll forget me."],
				["ilyan", "Then remember me. Just the song. That's enough."]])
		"unsung":
			await W.dialogue.say([["ilyan", "No one should carry this alone. Not you. Not anyone."], ["hymn", "It will hurt them."],
				["ilyan", "It's supposed to."]])
			Audio.sfx("break")
			Fx.flash(Color(1, 1, 1, 1), 2.0)
			Fx.shake(6, 2.0)
		"lullaby":
			W.player.force_anim("heal")
			Audio.sfx("memory")
			await W.dialogue.say([["", "Ilyan opens the music box. He hums the part she always waited for."],
				["hymn", "...You still sing flat."], ["ilyan", "Then sing the high part. Like before."]])
	Game.state.ending = ending
	if not "hymn" in Game.state.bosses:
		Game.state.bosses.append("hymn")
		Game.unlock("bosses", "hymn")
	Game.state.room = Game.state.get("vigil_room", "last_threshold")
	Game.state.spawn = "vigil"
	Game.set_flag("cleared")
	Game.save_game()
	await W.fade_out(2.0)
	end()
	Game.change_scene_to("res://scenes/ending.tscn")
