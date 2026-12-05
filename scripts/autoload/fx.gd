extends Node
## Visual feedback helpers: animated effects, hit-stop, camera shake, flashes, particle presets.


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func _layer() -> Node:
	var w = get_node("/root/Game").world
	if w and is_instance_valid(w) and w.has_method("fx_layer"):
		return w.fx_layer()
	return null

## One-shot animated effect from the "fx" atlas.
func spawn(anim: String, pos: Vector2, flip := false, rot := 0.0, scale := 1.0, additive := false) -> AnimatedSprite2D:
	return spawn_from("fx", anim, pos, flip, rot, scale, additive)

## 4.0 effects live in their own sheets ("vfx4" slashes, "impact" rings).
func spawn_from(sheet: String, anim: String, pos: Vector2, flip := false, rot := 0.0, scale := 1.0, additive := false) -> AnimatedSprite2D:
	var layer := _layer()
	if layer == null:
		return null
	var s := AnimatedSprite2D.new()
	s.sprite_frames = Sprites.frames(sheet)
	s.position = pos
	s.flip_h = flip
	if sheet != "fx":
		s.centered = false
		var m := Sprites.meta(sheet)
		s.offset = Vector2(-float(m.origin[0]), -float(m.origin[1]))
		if flip:
			s.offset.x = -(float(m.fw) - float(m.origin[0]))
	s.rotation = rot
	s.scale = Vector2(scale, scale)
	if additive:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		s.material = m
	layer.add_child(s)
	s.play(anim)
	s.animation_finished.connect(s.queue_free)
	return s

## A bright impact ring + spark star where a blow lands (readable at phone size).
func impact(pos: Vector2, scale := 1.0, gold := false) -> void:
	var s := spawn_from("impact", "impact", pos, false, randf() * TAU, scale, true)
	if s and gold:
		s.modulate = Color(1.0, 0.85, 0.5)

## Freeze-frame on impact. Uses an unscaled timer so it is immune to its own time scale.
var _hit_token := 0
var _slow_since := 0

func hitstop(sec := 0.06) -> void:
	_hit_token += 1
	var mine := _hit_token
	Engine.time_scale = 0.03
	await get_tree().create_timer(sec, true, false, true).timeout
	if mine == _hit_token:
		Engine.time_scale = 1.0

func _process(_d: float) -> void:
	# watchdog: never leave the game in slow motion by accident
	if Engine.time_scale < 1.0:
		if _slow_since == 0:
			_slow_since = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - _slow_since > 1500:
			Engine.time_scale = 1.0
			_slow_since = 0
	else:
		_slow_since = 0

func shake(strength := 3.0, time := 0.2) -> void:
	if not get_node("/root/Game").settings.shake:
		strength *= 0.25
	var w = get_node("/root/Game").world
	if w and is_instance_valid(w) and w.has_method("shake"):
		w.shake(strength, time)

func flash(color := Color(1, 1, 1, 0.6), time := 0.15) -> void:
	var w = get_node("/root/Game").world
	if w and is_instance_valid(w) and w.has_method("screen_flash"):
		w.screen_flash(color, time)

## Burst of square pixel particles (CPU particles: cheap and supported on GLES3 compatibility).
func burst(pos: Vector2, color: Color, amount := 10, speed := 80.0, life := 0.5, gravity := 200.0, spread := 180.0, dir := Vector2.UP) -> void:
	var layer := _layer()
	if layer == null:
		return
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = amount
	p.lifetime = life
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = speed * 0.4
	p.initial_velocity_max = speed
	p.gravity = Vector2(0, gravity)
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.0
	p.color = color
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color.r, color.g, color.b, 0.0))
	p.color_ramp = g
	layer.add_child(p)
	p.emitting = true
	get_tree().create_timer(life + 0.2, false).timeout.connect(p.queue_free)

## Afterimage of an AnimatedSprite2D (used by dodge/dash).
func afterimage(src: AnimatedSprite2D, color := Color(0.5, 0.9, 0.9, 0.5), time := 0.25) -> void:
	var layer := _layer()
	if layer == null or src == null:
		return
	var tex: Texture2D = src.sprite_frames.get_frame_texture(src.animation, src.frame)
	if tex == null:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.offset = src.offset
	s.flip_h = src.flip_h
	s.global_position = src.global_position
	s.modulate = color
	layer.add_child(s)
	var t := s.create_tween()
	t.tween_property(s, "modulate:a", 0.0, time)
	t.tween_callback(s.queue_free)

# ---------------------------------------------------------------- 4.2: weapon trails & directional sparks
## A blade trail that sweeps along an arc and then fades: bright leading edge, translucent tail.
## Angles are for a pilgrim facing right (0 = forward, negative = up); they are mirrored for facing left.
class ArcTrail extends Node2D:
	var a0 := 0.0
	var a1 := 0.0
	var r_in := 8.0
	var r_out := 20.0
	var col := Color.WHITE
	var sweep := 0.08
	var fade := 0.16
	var mirror := false
	var line_len := 0.0      # > 0: a straight thrust streak instead of an arc
	var t := 0.0
	func _ready() -> void:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	func _process(d: float) -> void:
		t += d
		if t > sweep + fade:
			queue_free()
			return
		queue_redraw()
	func _ang(a: float) -> float:
		return PI - a if mirror else a
	func _draw() -> void:
		var head: float = clamp(t / sweep, 0.0, 1.0)
		var life: float = 1.0 - clamp((t - sweep) / fade, 0.0, 1.0)
		if line_len > 0.0:
			var L := line_len * head
			var dir := -1.0 if mirror else 1.0
			var pts := PackedVector2Array([Vector2(0, -1.5), Vector2(L * dir, -0.5), Vector2(L * dir, 0.5), Vector2(0, 1.5)])
			var cs := PackedColorArray([Color(col, 0.0), Color(col, life), Color(col, life), Color(col, 0.0)])
			draw_polygon(pts, cs)
			draw_line(Vector2(L * dir * 0.3, 0), Vector2(L * dir, 0), Color(1, 1, 1, life), 1.0)
			return
		var n := 14
		var tail_start := 0.0
		var outer := PackedVector2Array()
		var inner := PackedVector2Array()
		var cols_o := PackedColorArray()
		var cols_i := PackedColorArray()
		for i in n + 1:
			var f: float = tail_start + (head - tail_start) * float(i) / n
			var a: float = _ang(lerp(a0, a1, f))
			var k := float(i) / n
			# the band is thin at the tail and full at the head
			var ro: float = lerp(r_in + (r_out - r_in) * 0.5, r_out, k)
			outer.append(Vector2(cos(a), sin(a)) * ro)
			inner.append(Vector2(cos(a), sin(a)) * r_in)
			cols_o.append(Color(col, (0.15 + 0.85 * k) * life))
			cols_i.append(Color(col, 0.05 * life))
		for i in n:
			var quad := PackedVector2Array([inner[i], outer[i], outer[i + 1], inner[i + 1]])
			var qc := PackedColorArray([cols_i[i], cols_o[i], cols_o[i + 1], cols_i[i + 1]])
			draw_polygon(quad, qc)
		# the cutting edge: a crisp bright line along the outer rim near the head
		for i in range(max(0, n - 5), n):
			draw_line(outer[i], outer[i + 1], Color(1, 1, 1, life * 0.9), 1.0)

func arc_trail(parent_pos: Vector2, facing: int, a0_deg: float, a1_deg: float, r_in: float, r_out: float, color: Color, sweep := 0.08, fade := 0.16) -> void:
	var layer := _layer()
	if layer == null:
		return
	var tr := ArcTrail.new()
	tr.position = parent_pos
	tr.a0 = deg_to_rad(a0_deg)
	tr.a1 = deg_to_rad(a1_deg)
	tr.r_in = r_in
	tr.r_out = r_out
	tr.col = color
	tr.sweep = sweep
	tr.fade = fade
	tr.mirror = facing < 0
	layer.add_child(tr)

func thrust_trail(pos: Vector2, facing: int, length: float, color: Color) -> void:
	var layer := _layer()
	if layer == null:
		return
	var tr := ArcTrail.new()
	tr.position = pos
	tr.line_len = length
	tr.col = color
	tr.sweep = 0.05
	tr.fade = 0.2
	tr.mirror = facing < 0
	layer.add_child(tr)

## Sparks thrown away from the blade along the swing direction (not a uniform puff).
func sparks(pos: Vector2, dir: Vector2, color: Color, amount := 8, speed := 170.0) -> void:
	burst(pos, color, amount, speed, 0.28, 320.0, 28.0, dir.normalized())
