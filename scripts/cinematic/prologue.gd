extends Node
## THE LAST HYMN — "THE GREAT SILENCE", the revelation film (~80 s). Until 4.0 this was the opening;
## it explains how Orvela (and Ilyan) lost their memories, so it now plays late in the story, at the
## Threshold of the Last Bell, and can be replayed from CHAPTER REPLAY once seen. Every beat is synced to the prologue score's
## playback position, so pictures and music never drift apart on slow devices.
##   S1 0–15  Orvela before the Silence      S4 46–66 Ilyan and Eda
##   S2 15–28 the Great Silence              S5 66–78 the last memory
##   S3 28–46 the Mourning Bell              S6 78–   the pilgrim (continues in the World)

const T_S2 := 15.0
const T_S3 := 28.0
const T_RING := 40.0
const T_S4 := 46.0
const T_S5 := 66.0
const T_END := 78.5

var replay := false
var _return_to_world := false
var music: AudioStreamPlayer
var stage: Node2D
var tint: CanvasModulate
var ui: Control
var caption: Label
var bars: Array = []
var fade: ColorRect
var skip_btn: Button
var _skipped := false
var _done := false
var vs := Vector2(468, 216)
var _t0 := 0
var _elapsed := 0.0

func _ready() -> void:
	Game.in_gameplay = false
	Game.world = null
	replay = Game.flag("_replay_prologue") or Game.flag("_replay_film")
	Game.state.flags.erase("_replay_prologue")
	Game.state.flags.erase("_replay_film")
	_return_to_world = Game.flag("_revelation_return")
	Game.state.flags.erase("_revelation_return")
	vs = get_viewport().get_visible_rect().size
	tint = CanvasModulate.new()
	add_child(tint)
	stage = Node2D.new()
	add_child(stage)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UiTheme.theme()
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	for i in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.anchor_right = 1.0
		if i == 0:
			b.offset_bottom = 24
		else:
			b.anchor_top = 1.0; b.anchor_bottom = 1.0; b.offset_top = -24
		ui.add_child(b)
		bars.append(b)
	caption = Label.new()
	caption.anchor_right = 1.0; caption.anchor_top = 1.0; caption.anchor_bottom = 1.0
	caption.offset_top = -22; caption.offset_bottom = -4
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_color_override("font_color", Color(0.93, 0.89, 0.8))
	caption.modulate.a = 0
	ui.add_child(caption)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	skip_btn = UiTheme.button("Skip  >>", _skip)
	if UiTheme.is_ka():
		bars[1].offset_top = -28
		caption.offset_top = -26
		caption.offset_bottom = -2
		caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		caption.offset_left = 10; caption.offset_right = -10
	skip_btn.custom_minimum_size = Vector2(72, 22)
	skip_btn.anchor_left = 1.0; skip_btn.anchor_right = 1.0
	skip_btn.offset_left = -80; skip_btn.offset_right = -8; skip_btn.offset_top = 2; skip_btn.offset_bottom = 24
	skip_btn.modulate.a = 0.8
	if UiTheme.is_ka():
		skip_btn.offset_left = -104
	ui.add_child(skip_btn)
	Audio.stop_music(0.5)
	music = AudioStreamPlayer.new()
	music.stream = load("res://assets/audio/music/prologue.ogg")
	music.bus = "Music"
	add_child(music)
	_run()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_skip()

# ------------------------------------------------------------------ timing
func _process(delta: float) -> void:
	_elapsed += delta

## Score time. Uses the audio clock when it runs; falls back to frame time if the device's audio
## clock does not advance (e.g. audio unavailable), so the film can never stall.
func now() -> float:
	# the score's clock keeps pictures in sync; frame time (minus a small margin) is a floor, so a stalled
	# or missing audio clock on some device can delay a beat by a fraction of a second but never freeze the film
	var pos := music.get_playback_position() if music.playing else 0.0
	if pos > 0.05:
		return max(pos + AudioServer.get_time_since_last_mix(), _elapsed - 0.35)
	return _elapsed

## Wait until the score reaches time t (or the player skips).
func at(t: float) -> void:
	while not _skipped and now() < t:
		await get_tree().process_frame

func say(text: String, hold := 3.0) -> void:
	caption.text = tr(text)
	caption.add_theme_font_size_override("font_size", UiTheme.fs(10))
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.8)
	tw.tween_interval(hold)
	tw.tween_property(caption, "modulate:a", 0.0, 0.8)

func fade_to(a: float, t: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, t)
	await tw.finished

func set_tint(c: Color, t: float) -> void:
	create_tween().tween_property(tint, "color", c, t)

func clear_stage() -> void:
	for c in stage.get_children():
		c.queue_free()
	stage.position = Vector2.ZERO
	stage.scale = Vector2.ONE

# ------------------------------------------------------------------ building blocks
func layer(tex_path: String, y_from_bottom := 0.0, mod := Color.WHITE, z := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(tex_path)
	s.centered = false
	s.region_enabled = true
	s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	s.region_rect = Rect2(0, 0, vs.x + 200, s.texture.get_height())
	s.position = Vector2(-100, vs.y - s.texture.get_height() - y_from_bottom)
	s.modulate = mod
	s.z_index = z
	stage.add_child(s)
	return s

func sky(top: Color, bottom: Color) -> void:
	var g := Gradient.new()
	g.set_color(0, top); g.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	gt.width = 8; gt.height = 64
	var r := TextureRect.new()
	r.texture = gt
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = Vector2(-120, -40)
	r.size = vs + Vector2(240, 80)
	r.z_index = -10
	stage.add_child(r)

func ground(color: Color, y := 0.0) -> void:
	var r := ColorRect.new()
	r.color = color
	r.position = Vector2(-120, vs.y - 30 + y)
	r.size = Vector2(vs.x + 240, 60)
	r.z_index = 1
	stage.add_child(r)

func actor(sheet: String, anim: String, pos: Vector2, flip := false, z := 2) -> AnimatedSprite2D:
	var s := Sprites.make(sheet, anim)
	s.position = pos
	if flip:
		Sprites.flip_offset(s, sheet, true)
	s.z_index = z
	stage.add_child(s)
	return s

func glow(name: String, pos: Vector2, scale: float, a: float, z := 3) -> Sprite2D:
	var l := RoomBuilder.make_light(name, pos, scale, a)
	l.z_index = z
	stage.add_child(l)
	return l

func particles(kind: String) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(vs.x * 0.7, 4)
	p.position = Vector2(vs.x * 0.5, -10)
	p.z_index = 6
	match kind:
		"petals":
			p.amount = 26; p.lifetime = 9.0; p.direction = Vector2(0.4, 1); p.spread = 30
			p.gravity = Vector2(0, 5); p.initial_velocity_min = 8; p.initial_velocity_max = 18
			p.color = Color(1.0, 0.85, 0.7, 0.8)
		"rain":
			p.amount = 120; p.lifetime = 1.0; p.direction = Vector2(-0.15, 1); p.spread = 2
			p.gravity = Vector2.ZERO; p.initial_velocity_min = 260; p.initial_velocity_max = 320
			p.color = Color(0.6, 0.66, 0.8, 0.5)
			var img := Image.create(1, 4, false, Image.FORMAT_RGBA8); img.fill(Color.WHITE)
			p.texture = ImageTexture.create_from_image(img)
		"dust":
			p.amount = 30; p.lifetime = 6.0; p.direction = Vector2(0.2, 1); p.spread = 40
			p.gravity = Vector2(0, 3); p.initial_velocity_min = 4; p.initial_velocity_max = 10
			p.color = Color(0.85, 0.8, 0.7, 0.5)
	stage.add_child(p)
	return p

func pan(by: Vector2, t: float, zoom := 1.0) -> void:
	var tw := create_tween().set_parallel()
	tw.tween_property(stage, "position", stage.position + by, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if zoom != 1.0:
		tw.tween_property(stage, "scale", Vector2(zoom, zoom), t).set_trans(Tween.TRANS_SINE)

func shake(strength: float, t: float) -> void:
	var base := stage.position
	var steps := int(t * 30)
	for i in steps:
		if _skipped: break
		var k := 1.0 - float(i) / steps
		stage.position = base + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * strength * k
		await get_tree().create_timer(1.0 / 30.0).timeout
	stage.position = base

# A ring of sound rolling out from the bell
class Wave extends Node2D:
	var r := 4.0
	var a := 1.0
	var col := Color(0.93, 0.82, 0.48)
	func _process(d: float) -> void:
		r += d * 260.0
		a = max(0.0, a - d * 0.45)
		queue_redraw()
		if a <= 0.0: queue_free()
	func _draw() -> void:
		for k in 3:
			var rr := r - k * 7.0
			if rr > 0:
				draw_arc(Vector2.ZERO, rr, 0, TAU, 64, Color(col, a * (1.0 - k * 0.3)), 2.0 - k * 0.5)

func wave(pos: Vector2, color := Color(0.93, 0.82, 0.48)) -> void:
	var w := Wave.new()
	w.position = pos
	w.col = color
	w.z_index = 8
	stage.add_child(w)

# ------------------------------------------------------------------ the film
func _run() -> void:
	await get_tree().process_frame
	_t0 = Time.get_ticks_msec()
	music.play()
	# ---------- S1: Orvela, before
	set_tint(Color(1.08, 0.96, 0.86), 0.01)
	sky(Color(0.32, 0.22, 0.3), Color(0.85, 0.55, 0.4))
	layer("res://assets/bg/parish_0.png", 8, Color(1.0, 0.85, 0.75))
	var mid := layer("res://assets/bg/parish_1.png", 6, Color(0.9, 0.8, 0.75))
	ground(Color(0.16, 0.12, 0.12))
	for i in 10:
		glow("light_warm", Vector2(randf_range(0, vs.x + 80), vs.y - randf_range(40, 80)), 0.35, 0.5, 2)
	particles("petals")
	var folk := [["man", 0.0, 22.0], ["woman", -40.0, 18.0], ["child", -64.0, 30.0], ["elder", vs.x + 40.0, -12.0], ["woman", vs.x + 90.0, -16.0]]
	for f in folk:
		var a := actor("townsfolk", f[0] + "_walk", Vector2(f[1], vs.y - 30), f[2] < 0)
		create_tween().tween_property(a, "position:x", a.position.x + f[2] * 15.0, 15.0)
	actor("townsfolk", "elder_stand", Vector2(vs.x * 0.62, vs.y - 30))
	await at(1.5)
	if _skipped: return
	fade_to(0.0, 3.0)
	pan(Vector2(-70, 0), 13.0)
	create_tween().tween_property(mid, "position:x", mid.position.x - 50, 13.0)
	await at(4.0)
	if _skipped: return
	say("Orvela, before the Silence.", 3.5)
	await at(T_S2 - 1.0)
	if _skipped: return
	await fade_to(1.0, 0.9)
	if _skipped: return
	# ---------- S2: the Great Silence
	clear_stage()
	set_tint(Color(0.6, 0.66, 0.82), 0.01)
	sky(Color(0.06, 0.07, 0.1), Color(0.2, 0.22, 0.28))
	layer("res://assets/bg/parish_0.png", 8)
	layer("res://assets/bg/parish_1.png", 6)
	ground(Color(0.08, 0.07, 0.09))
	particles("rain")
	var mourners := [["woman", "weep", 0.28], ["elder", "kneel", 0.38], ["man", "weep", 0.52], ["child", "stand", 0.6], ["woman", "kneel", 0.7]]
	for m in mourners:
		actor("townsfolk", m[0] + "_" + m[1], Vector2(vs.x * m[2], vs.y - 30), m[2] > 0.5)
	for x in [0.33, 0.47, 0.65]:
		actor("props16", "candles", Vector2(vs.x * x, vs.y - 30), false, 3)
		glow("light_warm", Vector2(vs.x * x, vs.y - 40), 0.9, 0.55)
	fade_to(0.0, 1.0)
	pan(Vector2(-vs.x * 0.04, -vs.y * 0.04), 12.0, 1.08)
	await at(T_S2 + 1.5)
	if _skipped: return
	say("Then the Great Silence came. Every house lost someone.", 5.0)
	await at(T_S3 - 0.9)
	if _skipped: return
	await fade_to(1.0, 0.8)
	if _skipped: return
	# ---------- S3: the Mourning Bell
	clear_stage()
	set_tint(Color(0.85, 0.82, 0.86), 0.01)
	sky(Color(0.04, 0.03, 0.06), Color(0.24, 0.18, 0.22))
	layer("res://assets/bg/parish_0.png", 8, Color(0.7, 0.65, 0.7))
	ground(Color(0.07, 0.06, 0.08))
	var bell := Sprite2D.new()
	bell.texture = load("res://assets/cinematic/mourning_bell.png")
	bell.position = Vector2(vs.x * 0.5, vs.y * 0.82)
	bell.z_index = 3
	stage.add_child(bell)
	var ropes := Line2D.new()
	ropes.width = 1
	ropes.default_color = Color(0.3, 0.22, 0.14)
	ropes.z_index = 2
	stage.add_child(ropes)
	var workers := []
	for i in 6:
		var x := vs.x * (0.12 + i * 0.15) if i < 3 else vs.x * (0.88 - (i - 3) * 0.15)
		workers.append(actor("townsfolk", "worker_pull", Vector2(x, vs.y - 30), i >= 3))
	var bell_glow := glow("light_warm", Vector2(vs.x * 0.5, vs.y * 0.4), 3.5, 0.0, 1)
	particles("dust")
	fade_to(0.0, 1.0)
	create_tween().tween_property(bell, "position:y", vs.y * 0.36, T_RING - T_S3 - 1.0).set_trans(Tween.TRANS_SINE)
	await at(T_S3 + 1.5)
	if _skipped: return
	say("So we built a bell, to carry our grief away.", 5.0)
	while now() < T_RING and not _skipped:
		ropes.points = PackedVector2Array([Vector2(vs.x * 0.1, vs.y - 40), bell.position + Vector2(-40, -50), Vector2(vs.x * 0.5, -20), bell.position + Vector2(40, -50), Vector2(vs.x * 0.9, vs.y - 40)])
		await get_tree().process_frame
	# THE FIRST RING
	Audio.sfx("great_bell", 0.0, -4.0)
	var flash := create_tween()
	fade.color = Color(1, 0.95, 0.85, 0.9)
	flash.tween_property(fade, "color", Color(1, 0.95, 0.85, 0.0), 1.2)
	for k in 4:
		get_tree().create_timer(k * 0.35).timeout.connect(wave.bind(bell.position + Vector2(0, 20)))
	bell_glow.modulate.a = 0.6
	create_tween().tween_property(bell_glow, "modulate:a", 0.15, 3.0)
	shake(4.0, 1.2)
	ropes.visible = false
	await at(T_RING + 1.0)
	if _skipped: return
	# colour drains out of the world; the grieving stop grieving
	set_tint(Color(0.62, 0.62, 0.66), 2.5)
	for w in workers:
		w.play("worker_blank")
	var mother := actor("townsfolk", "woman_stand", Vector2(vs.x * 0.42, vs.y - 30), false, 4)
	var child := actor("townsfolk", "child_reach", Vector2(vs.x * 0.36, vs.y - 30), false, 4)
	await at(T_RING + 2.4)
	if _skipped: return
	mother.play("woman_blank")
	Sprites.flip_offset(mother, "townsfolk", true)
	create_tween().tween_property(mother, "position:x", mother.position.x + 60, 3.5)
	say("It worked. We forgot what we had lost.", 2.0)
	await at(T_RING + 4.8)
	if _skipped: return
	say("Then, whom.", 1.2)
	await at(T_S4 - 0.6)
	if _skipped: return
	await fade_to(1.0, 0.6)
	if _skipped: return
	# ---------- S4: Ilyan and Eda
	clear_stage()
	set_tint(Color(1.06, 0.95, 0.84), 0.01)
	var home := Sprite2D.new()
	home.texture = load("res://assets/cinematic/home.png")
	home.centered = false
	home.position = Vector2((vs.x - 512) * 0.5, vs.y - 216)
	home.z_index = -5
	stage.add_child(home)
	var floor_y := home.position.y + 174
	var eda := actor("kids", "eda_hum", Vector2(vs.x * 0.57, floor_y), true, 3)
	var boy := actor("kids", "ilyan_listen", Vector2(vs.x * 0.43, floor_y), false, 3)
	eda.scale = Vector2(2, 2)
	boy.scale = Vector2(2, 2)
	var candle := glow("light_warm", Vector2(vs.x * 0.5 + 135, vs.y - 92), 1.6, 0.55)
	glow("light_pale", Vector2(vs.x * 0.5 + 0, vs.y * 0.35), 3.0, 0.18)
	fade_to(0.0, 1.4)
	pan(Vector2(-vs.x * 0.06, -vs.y * 0.08), 18.0, 1.15)
	await at(T_S4 + 3.0)
	if _skipped: return
	say("Eda:  \"It's the song for when the rain is too loud.\"", 3.5)
	await at(T_S4 + 9.0)
	if _skipped: return
	say("\"I hum it, and you hum it back.\"", 3.0)
	await at(T_S4 + 12.5)
	if _skipped: return
	eda.play("eda_give")
	boy.play("ilyan_reach")
	await at(T_S4 + 14.0)
	if _skipped: return
	boy.play("ilyan_hold")
	eda.play("eda_hum")
	Audio.sfx("pickup", 0.0, -10.0)
	var sparkle := glow("light_warm", boy.position + Vector2(4, -28), 0.6, 0.8, 5)
	create_tween().tween_property(sparkle, "modulate:a", 0.2, 3.0)
	say("\"Keep it. Then you'll always have the song.\"", 3.5)
	# ---------- S5: the last memory
	await at(T_S5)
	if _skipped: return
	Audio.sfx("great_bell", 0.0, -8.0)
	wave(Vector2(vs.x * 1.2, vs.y * 0.3), Color(0.8, 0.85, 1.0))
	set_tint(Color(0.55, 0.58, 0.68), 4.0)
	create_tween().tween_property(candle, "modulate:a", 0.08, 3.0)
	# Eda fades — not all at once; she flickers like something being forgotten
	var tw := create_tween()
	for i in 12:
		tw.tween_property(eda, "modulate:a", 0.25 + 0.5 * (1.0 - i / 12.0), 0.25)
		tw.tween_property(eda, "modulate:a", 0.9 * (1.0 - i / 12.0), 0.25)
	tw.tween_property(eda, "modulate:a", 0.0, 0.6)
	await at(T_S5 + 3.0)
	if _skipped: return
	boy.play("ilyan_reach")
	await at(T_S5 + 7.0)
	if _skipped: return
	boy.play("ilyan_hold")
	say("Only the song remained.", 3.5)
	await at(T_END - 1.2)
	if _skipped: return
	await fade_to(1.0, 1.2)
	if _skipped: return
	_finish()

func _skip() -> void:
	if _skipped or _done:
		return
	_skipped = true
	Audio.sfx("ui_back")
	await fade_to(1.0, 0.35)
	_finish()

func _finish() -> void:
	if _done:
		return
	_done = true
	Game.mark_seen("prologue")
	music.stop()
	if replay:
		Game.to_title()
	else:
		# shown once in the story (Threshold of the Last Bell): the World resumes from memory
		Game.change_scene_to("res://scenes/world.tscn")
