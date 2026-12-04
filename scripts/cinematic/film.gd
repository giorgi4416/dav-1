extends Node
class_name Film
## Shared machinery for 4.0 cinematics: a "shot" system on a 2.5D stage (parallax layers moved by a
## virtual camera), letterbox, captions, a Skip button, dips/cuts, and a clock locked to the score.
## Every beat waits on the score's playback position so pictures and music never drift on slow devices.

var music: AudioStreamPlayer
var stage: Node2D               # everything visible in the current shot
var tint: CanvasModulate
var ui: Control
var caption: Label
var bars: Array = []
var fade: ColorRect
var flash_rect: ColorRect
var skip_btn: Button
var vs := Vector2(468, 216)
var cam := Vector2.ZERO         # virtual camera (shot space); layers read it each frame
var zoom := 1.0
var _layers: Array = []         # [{node, depth}]
var _skipped := false
var _done := false
var _elapsed := 0.0
var _shake := 0.0

func setup_film(score: String) -> void:
	Game.in_gameplay = false
	Game.world = null
	get_tree().paused = false
	Engine.time_scale = 1.0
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
			b.offset_bottom = 20
		else:
			b.anchor_top = 1.0; b.anchor_bottom = 1.0; b.offset_top = -24
		ui.add_child(b)
		bars.append(b)
	caption = Label.new()
	caption.anchor_right = 1.0; caption.anchor_top = 1.0; caption.anchor_bottom = 1.0
	caption.offset_top = -22; caption.offset_bottom = -3; caption.offset_left = 10; caption.offset_right = -10
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.add_theme_color_override("font_color", Color(0.93, 0.89, 0.8))
	caption.modulate.a = 0
	ui.add_child(caption)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 0.95, 0.85, 0)
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(flash_rect)
	fade = ColorRect.new()
	fade.color = Color.BLACK
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(fade)
	skip_btn = UiTheme.button("Skip  >>", skip)
	skip_btn.custom_minimum_size = Vector2(64, 18)
	skip_btn.anchor_left = 1.0; skip_btn.anchor_right = 1.0
	skip_btn.offset_left = -104 if UiTheme.is_ka() else -76
	skip_btn.offset_right = -6; skip_btn.offset_top = 1; skip_btn.offset_bottom = 19
	skip_btn.modulate.a = 0.0
	skip_btn.focus_mode = Control.FOCUS_NONE
	ui.add_child(skip_btn)
	create_tween().tween_property(skip_btn, "modulate:a", 0.75, 1.0).set_delay(0.8)
	Audio.stop_music(0.4)
	music = AudioStreamPlayer.new()
	music.stream = load(score)
	music.bus = "Music"
	add_child(music)

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		skip()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		skip()

# ------------------------------------------------------------------ clock
func _process(delta: float) -> void:
	_elapsed += delta
	if _shake > 0:
		_shake = max(0.0, _shake - delta * 6.0)
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	_layers = _layers.filter(func(L): return is_instance_valid(L.node))
	for L in _layers:
		if not is_instance_valid(L.node):
			continue
		var n: Node2D = L.node
		var d: float = L.depth
		# parallax: deeper layers move less; zoom scales around the screen centre with depth too
		var z: float = 1.0 + (zoom - 1.0) * d
		n.scale = Vector2(z, z) * L.base_scale
		n.position = (vs * 0.5) + (L.anchor - cam * d - vs * 0.5) * z + sh * d
	film_process(delta)

## Override for per-frame shot animation.
func film_process(_delta: float) -> void:
	pass

func now() -> float:
	# the score's clock keeps pictures in sync; frame time (minus a small margin) is a floor, so a stalled
	# or missing audio clock on some device can delay a beat by a fraction of a second but never freeze the film
	var pos := music.get_playback_position() if music.playing else 0.0
	if pos > 0.05:
		return max(pos + AudioServer.get_time_since_last_mix(), _elapsed - 0.35)
	return _elapsed

## Once skipped, at() returns at once and every film script returns right after it ("if _skipped: return"),
## so no coroutine is left waiting on a scene that is being replaced.
func at(t: float) -> void:
	while not _skipped and now() < t:
		await get_tree().process_frame

# ------------------------------------------------------------------ stage
func clear_stage() -> void:
	for c in stage.get_children():
		stage.remove_child(c)
		c.queue_free()
	_layers.clear()
	cam = Vector2.ZERO
	zoom = 1.0

## A picture placed in shot space. depth 1 = moves with the camera, 0 = fixed to the screen, >1 = foreground.
func add_layer(node: Node2D, anchor: Vector2, depth := 1.0, base_scale := 1.0, z := 0) -> Node2D:
	node.z_index = z
	stage.add_child(node)
	_layers.append({"node": node, "anchor": anchor, "depth": depth, "base_scale": base_scale})
	return node

func pic(path: String, anchor: Vector2, depth := 1.0, base_scale := 1.0, z := 0, centered := true) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	s.centered = centered
	add_layer(s, anchor, depth, base_scale, z)
	return s

func anim(sheet: String, an: String, anchor: Vector2, depth := 1.0, base_scale := 1.0, z := 0) -> AnimatedSprite2D:
	var s := Sprites.make(sheet, an)
	add_layer(s, anchor, depth, base_scale, z)
	return s

func light(name: String, anchor: Vector2, sc: float, a: float, depth := 1.0, z := 4) -> Sprite2D:
	var l := RoomBuilder.make_light(name, Vector2.ZERO, 1.0, a)
	add_layer(l, anchor, depth, sc, z)
	return l

func solid(c: Color, z := -20) -> ColorRect:
	var r := ColorRect.new()
	r.color = c
	r.position = Vector2(-40, -40)
	r.size = vs + Vector2(80, 80)
	r.z_index = z
	stage.add_child(r)
	return r

func gradient_bg(top: Color, bottom: Color, z := -20) -> TextureRect:
	var g := Gradient.new()
	g.set_color(0, top); g.set_color(1, bottom)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0); gt.fill_to = Vector2(0, 1)
	gt.width = 8; gt.height = 64
	var r := TextureRect.new()
	r.texture = gt
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.position = Vector2(-40, -40)
	r.size = vs + Vector2(80, 80)
	r.z_index = z
	stage.add_child(r)
	return r

## Drifting dust / ash / embers in screen space.
func motes(color: Color, amount: int, up := false, z := 8, speed := 8.0) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.amount = amount
	p.lifetime = 7.0
	p.preprocess = 7.0
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = vs * 0.6
	p.position = vs * 0.5
	p.direction = Vector2(0.3, -1.0 if up else 1.0)
	p.spread = 40
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.2, Color(1, 1, 1, 1)); ramp.add_point(0.8, Color(1, 1, 1, 1)); ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	p.z_index = z
	stage.add_child(p)
	return p

func tween_cam(to: Vector2, z: float, t: float, ease_type := Tween.EASE_IN_OUT) -> Tween:
	var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(ease_type)
	tw.tween_property(self, "cam", to, t)
	tw.tween_property(self, "zoom", z, t)
	return tw

func set_layer_anchor(node: Node2D, anchor: Vector2) -> void:
	for L in _layers:
		if L.node == node:
			L.anchor = anchor

func tween_anchor(node: Node2D, to: Vector2, t: float) -> void:
	var from := Vector2.ZERO
	for L in _layers:
		if L.node == node:
			from = L.anchor
	# bound to the node, so the tween dies with it when the shot is cleared
	var tw := node.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(v: Vector2): set_layer_anchor(node, v), from, to, t)

# ------------------------------------------------------------------ editing
func say(text: String, hold := 3.0) -> void:
	caption.text = tr(text)
	caption.add_theme_font_size_override("font_size", UiTheme.fs(10))
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.7)
	tw.tween_interval(hold)
	tw.tween_property(caption, "modulate:a", 0.0, 0.7)

func fade_to(a: float, t: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, t)
	await tw.finished

## A quick dip through black: builds the next shot while the screen is dark.
func cut(build: Callable, dip := 0.3) -> void:
	if _skipped:
		return
	await fade_to(1.0, dip)
	if _skipped:
		return
	clear_stage()
	build.call()
	await fade_to(0.0, dip)

func flash(c: Color, t: float) -> void:
	flash_rect.color = c
	create_tween().tween_property(flash_rect, "color:a", 0.0, t)

func shake(s: float) -> void:
	_shake = max(_shake, s)

func set_tint(c: Color, t: float) -> void:
	create_tween().tween_property(tint, "color", c, t)

func skip() -> void:
	if _skipped or _done:
		return
	_skipped = true
	Audio.sfx("ui_back")
	await fade_to(1.0, 0.35)
	finish()

## Override: where the film hands over.
func finish() -> void:
	pass
