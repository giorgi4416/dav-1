extends Node2D
class_name MemoryStage
## 4.1 — the memories of Eda as small staged films.
## Each memory is a painted three-layer setting (far / mid / near) moved by a slow virtual camera (2.5D parallax),
## with the children played by animated sprites, warm light that breathes, particles (rain, dust, petals, sparks),
## and a choreography that follows the dialogue: beat(i) is called as line i begins, so the picture answers the words.
## Nothing here invents new story: every gesture illustrates a line that already exists in Story.MEMORIES.

const DEPTH_FAR := 0.45
const DEPTH_MID := 1.0
const DEPTH_NEAR := 1.25
const LAYER_Y := 60.0           # the layers' centre on screen (ground line y=190 in the painting lands at y=130)

var id := ""
var vs := Vector2(468, 216)
var cam := Vector2.ZERO
var zoom := 1.0
var _layers: Array = []          # {node, anchor, depth, base_scale}
var _t := 0.0
var actors := {}                 # name -> AnimatedSprite2D
var lights: Array = []           # breathing lights
var fx := {}                     # named particle systems / extras
var _cam_tw: Tween
var fill: ColorRect
## Story-frame mode (the default since the cinematic redesign): the memory is one composed, still picture —
## no camera drift, no choreography, no motes; only weather that belongs to the place (rain) still falls.
var still := true

func setup(mem_id: String, view: Vector2) -> void:
	id = mem_id
	vs = view
	var tex: Texture2D = load("res://assets/v41/mem_%s_0.png" % id.trim_prefix("mem_"))
	fill = ColorRect.new()
	fill.position = Vector2(-60, -60)
	fill.size = vs + Vector2(120, 120)
	fill.z_index = -30
	var img := tex.get_image()
	fill.color = img.get_pixel(280, 236) if img else Color(0.1, 0.07, 0.05)
	add_child(fill)
	var key := id.trim_prefix("mem_")
	_pic("res://assets/v41/mem_%s_0.png" % key, DEPTH_FAR, -10)
	_pic("res://assets/v41/mem_%s_1.png" % key, DEPTH_MID, 0)
	_pic("res://assets/v41/mem_%s_2.png" % key, DEPTH_NEAR, 20)
	match id:
		"mem_lullaby": _build_lullaby()
		"mem_rooftop": _build_rooftop()
		"mem_names": _build_names()
		"mem_garden": _build_garden()
		"mem_tears": _build_tears()
		"mem_river": _build_river()
		"mem_choir": _build_choir()
		"mem_bell": _build_bell()
	# the "remembered" grade: warm, a little faded at the edges
	var vig := Sprite2D.new()
	vig.texture = load("res://assets/ui/vignette.png")
	vig.centered = false
	vig.scale = vs / vig.texture.get_size()
	vig.z_index = 40
	vig.modulate = Color(1, 1, 1, 0.32)
	add_child(vig)
	_apply()

# ------------------------------------------------------------------ stage primitives
func _pic(path: String, depth: float, z: int) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	_add(s, Vector2(vs.x * 0.5, LAYER_Y), depth, 1.0, z)
	return s

func _add(n: Node2D, anchor: Vector2, depth := DEPTH_MID, base_scale := 1.0, z := 0) -> Node2D:
	n.z_index = z
	add_child(n)
	_layers.append({"node": n, "anchor": anchor, "depth": depth, "base_scale": base_scale})
	return n

## Painting coordinates (560x240, ground at y=190) -> stage anchor for the mid plane.
func P(lx: float, ly: float) -> Vector2:
	return Vector2(vs.x * 0.5 - 280.0 + lx, LAYER_Y - 120.0 + ly)

func actor(name: String, sheet: String, an: String, lx: float, ly := 190.0, flip := false, z := 5) -> AnimatedSprite2D:
	var s := Sprites.make(sheet, an)
	if flip:
		Sprites.flip_offset(s, sheet, true)
	s.set_meta("sheet", sheet)
	_add(s, P(lx, ly), DEPTH_MID, 1.0, z)
	s.speed_scale = 1.0
	actors[name] = s
	return s

func pose(name: String, an: String) -> void:
	var s: AnimatedSprite2D = actors.get(name)
	if s and s.sprite_frames.has_animation(an) and s.animation != an:
		s.play(an)

func face(name: String, left: bool) -> void:
	var s: AnimatedSprite2D = actors.get(name)
	if s:
		Sprites.flip_offset(s, s.get_meta("sheet"), left)

func move(name: String, lx: float, t: float) -> void:
	var s: AnimatedSprite2D = actors.get(name)
	if not s:
		return
	for L in _layers:
		if L.node == s:
			var from: Vector2 = L.anchor
			var to := Vector2(P(lx, 0).x, from.y)
			var tw := s.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
			tw.tween_method(func(v: Vector2): L.anchor = v, from, to, t)

func glow(lx: float, ly: float, sc: float, a: float, tex := "light_warm", z := 15, depth := DEPTH_MID) -> Sprite2D:
	var l := RoomBuilder.make_light(tex, Vector2.ZERO, 1.0, a)
	l.set_meta("base_alpha", a)
	l.set_meta("phase", randf() * TAU)
	_add(l, P(lx, ly), depth, sc, z)
	lights.append(l)
	return l

func particles(name: String, color: Color, amount: int, rect: Rect2, dir: Vector2, speed: float, z := 25, life := 6.0, grav := Vector2.ZERO) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	if still and name != "rain":
		p.emitting = false
		p.visible = false
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = rect.size * 0.5
	p.direction = dir
	p.spread = 18
	p.gravity = grav
	p.initial_velocity_min = speed * 0.6
	p.initial_velocity_max = speed
	p.color = color
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0)); ramp.add_point(0.15, Color(1, 1, 1, 1)); ramp.add_point(0.8, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	p.color_ramp = ramp
	_add(p, P(rect.position.x + rect.size.x * 0.5, rect.position.y + rect.size.y * 0.5), DEPTH_MID, 1.0, z)
	fx[name] = p
	return p

## Frame painting point (lx, ly) at screen (vs.x*0.5 + dx, 92) with zoom z, over t seconds.
func focus(lx: float, ly: float, z: float, t: float, dx := 0.0) -> void:
	var c := vs * 0.5
	var target := Vector2(c.x + dx, 92.0)
	var to := P(lx, ly) - c - (target - c) / z
	var lim: float = max(0.0, (280.0 * z - vs.x * 0.5) / (DEPTH_NEAR * z) - 2.0)
	to.x = clamp(to.x, -lim, lim)
	to.y = clamp(to.y, -30.0, 40.0)
	if _cam_tw and _cam_tw.is_valid():
		_cam_tw.kill()
	if still and _t > 0.0:
		return                      # the picture's composition is set once, when it is built
	if t <= 0.0:
		cam = to; zoom = z
		return
	_cam_tw = create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_cam_tw.tween_property(self, "cam", to, t)
	_cam_tw.tween_property(self, "zoom", z, t)

func notes(from_actor: String, n := 5, col := Color(1, 0.87, 0.55)) -> void:
	# small golden notes rising from a singer
	var s: AnimatedSprite2D = actors.get(from_actor)
	if not s:
		return
	for i in n:
		var m := RoomBuilder.make_light("light_warm", s.position + Vector2(randf_range(-4, 8), -40), 0.07, 0.9)
		m.modulate = col
		m.z_index = 30
		add_child(m)
		var tw := m.create_tween()
		tw.tween_interval(i * 0.35)
		tw.tween_property(m, "position", m.position + Vector2(randf_range(10, 40), randf_range(-50, -70)), 2.6).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(m, "modulate:a", 0.0, 2.6).set_delay(0.6)
		tw.tween_callback(m.queue_free)

# ------------------------------------------------------------------ per-frame
func _process(delta: float) -> void:
	_t += delta
	_apply()

func _apply() -> void:
	# a tiny hand-held breath on top of the authored moves keeps every shot alive
	var breath := Vector2.ZERO if still else Vector2(sin(_t * 0.37) * 1.2, sin(_t * 0.23 + 1.0) * 0.8)
	var c := vs * 0.5
	for L in _layers:
		if not is_instance_valid(L.node):
			continue
		var n: Node2D = L.node
		var d: float = L.depth
		var z: float = 1.0 + (zoom - 1.0) * d
		n.scale = Vector2(z, z) * L.base_scale
		n.position = c + (L.anchor - (cam + breath) * d - c) * z
	for l in lights:
		if is_instance_valid(l):
			var a: float = l.get_meta("base_alpha")
			l.modulate.a = a * (0.9 if still else (0.82 + 0.18 * sin(_t * 2.3 + l.get_meta("phase")) * (0.7 + 0.3 * sin(_t * 7.1))))
	if id == "mem_river" and fx.has("boat") and not still:
		var bob := sin(_t * 1.4) * 1.5
		for k in ["boat", "ferry", "eda", "ilyan"]:
			var nd = actors.get(k, fx.get(k))
			if nd and is_instance_valid(nd):
				nd.rotation = sin(_t * 1.4 + 0.5) * 0.015
				nd.position.y += bob

# ------------------------------------------------------------------ the eight settings
func _build_lullaby() -> void:
	# an attic at night; rain on the round window; two children sitting on the bed; one candle
	actor("eda", "kids", "eda_idle", 196, 152, true)
	actor("ilyan", "kids", "ilyan_listen", 160, 152)
	glow(402, 146, 2.6, 0.55)
	glow(300, 86, 2.2, 0.25, "light_cool", 12, DEPTH_FAR)
	particles("rain", Color(0.62, 0.7, 0.9, 0.85), 70, Rect2(258, 30, 84, 20), Vector2(-0.1, 1), 90, 3, 1.1)
	fx.rain.z_index = -5
	for L in _layers:
		if L.node == fx.rain: L.depth = DEPTH_FAR
	particles("dust", Color(1, 0.85, 0.6, 0.6), 18, Rect2(80, 40, 400, 140), Vector2(0.2, -1), 4, 25, 8.0)
	focus(180, 130, 1.1, 0.0)

func _build_rooftop() -> void:
	actor("eda", "kidst", "eda_stand", 290)
	actor("ilyan", "kidst", "ilyan_stand", 250)
	glow(380, 150, 4.5, 0.45, "light_warm", 12, DEPTH_FAR)
	particles("motes", Color(1, 0.9, 0.7, 0.7), 26, Rect2(40, 20, 480, 160), Vector2(0.4, -1), 5)
	focus(250, 160, 1.0, 0.0)

func _build_names() -> void:
	for i in 5:
		var m := actor("m%d" % i, "memfolk", "mourner", 210 + i * 34 + (i % 2) * 6, 190, i > 2)
		m.speed_scale = 0.5 + i * 0.1
		m.modulate = Color(0.75, 0.75, 0.8)
		m.z_index = 3
	actor("grave", "memfolk", "grave", 320, 186)
	actors.grave.z_index = 2
	actor("eda", "kidst", "eda_stand", 268, 196, false, 6)
	actor("ilyan", "kidst", "ilyan_stand", 238, 196, false, 6)
	particles("rain", Color(0.8, 0.82, 0.9, 0.6), 120, Rect2(0, -20, 560, 20), Vector2(-0.15, 1), 150, 35, 1.8)
	focus(280, 150, 1.0, 0.0)

func _build_garden() -> void:
	actor("eda", "kidst", "eda_plant", 300)
	actor("ilyan", "kidst", "ilyan_stand", 250)
	glow(280, 40, 5.0, 0.35, "light_warm", 12, DEPTH_FAR)
	particles("petals", Color(0.96, 0.94, 0.9, 0.9), 22, Rect2(60, 120, 440, 60), Vector2(0.5, -1), 7, 25, 7.0)
	particles("dust", Color(1, 0.92, 0.7, 0.5), 20, Rect2(40, 20, 480, 160), Vector2(0.3, -1), 4)
	focus(280, 160, 1.12, 0.0)

func _build_tears() -> void:
	actor("ilyan", "kidst", "ilyan_cry", 200)
	actor("eda", "kidst", "eda_jar", 90)
	glow(370, 90, 3.5, 0.5)
	glow(230, 186, 2.5, 0.25)
	particles("dust", Color(1, 0.88, 0.6, 0.7), 30, Rect2(220, 60, 160, 120), Vector2(0.3, -1), 3, 25, 9.0)
	focus(160, 160, 1.1, 0.0)

func _build_river() -> void:
	var b := Sprite2D.new()
	b.texture = load("res://assets/v41/boat.png")
	_add(b, P(270, 208), DEPTH_MID, 1.0, 4)
	fx["boat"] = b
	actor("ferry", "memfolk", "ferryman", 318, 200, false, 3)
	actor("eda", "kids", "eda_idle", 268, 204, false, 5)
	actor("ilyan", "kids", "ilyan_idle", 240, 204, false, 5)
	glow(300, 120, 5.0, 0.4, "light_warm", 12, DEPTH_FAR)
	glow(320, 196, 0.9, 0.7)
	particles("glints", Color(1, 0.9, 0.6, 0.9), 24, Rect2(160, 210, 260, 20), Vector2(1, 0), 3, 2, 3.0)
	particles("motes", Color(1, 0.8, 0.6, 0.5), 18, Rect2(40, 20, 480, 160), Vector2(0.3, -1), 4)
	focus(280, 168, 1.05, 0.0)

func _build_choir() -> void:
	actor("redman", "memfolk", "redman", 380, 190, false, 3)
	actors.redman.modulate = Color(0.85, 0.75, 0.75)
	actor("eda", "kidst", "eda_stand", 280)
	actor("ilyan", "kidst", "ilyan_stand", 150)
	glow(280, 70, 4.0, 0.4, "light_warm", 12, DEPTH_FAR)
	for i in 16:
		glow(21 + i * 34, 118 + (i % 3) * 10, 0.35, 0.6)
	particles("dust", Color(1, 0.85, 0.6, 0.7), 30, Rect2(220, 0, 120, 190), Vector2(0.1, 1), 3, 25, 9.0)
	focus(260, 160, 1.0, 0.0)

func _build_bell() -> void:
	actor("father", "memfolk", "father", 230, 190, false, 3)
	actor("ilyan", "kidst", "ilyan_cry", 160)
	actor("eda", "kidst", "eda_stand", 360, 190, true)
	glow(280, 90, 6.0, 0.35, "light_warm", 12, DEPTH_FAR)
	glow(280, 100, 2.5, 0.3)
	particles("sparks", Color(1, 0.95, 0.8, 0.9), 30, Rect2(60, 40, 440, 150), Vector2(0.2, -1), 6)
	focus(230, 160, 1.0, 0.0)

# ------------------------------------------------------------------ choreography, one beat per line
func beat(i: int) -> void:
	if still:
		return
	match id:
		"mem_lullaby":
			match i:
				0: pose("eda", "eda_hum"); focus(196, 128, 1.3, 4.0, 10); notes("eda", 4)
				1: pose("ilyan", "ilyan_listen"); focus(178, 130, 1.22, 4.0)
				2: pose("ilyan", "ilyan_reach"); pose("eda", "eda_listen"); focus(160, 130, 1.3, 3.0, -10)
				3:
					pose("eda", "eda_hum"); pose("ilyan", "ilyan_hold"); notes("eda", 6); notes("ilyan", 3, Color(0.7, 0.85, 1.0))
					_fade_rain(5.0)
					focus(240, 120, 1.0, 6.0)
		"mem_rooftop":
			match i:
				0: pose("eda", "eda_sing"); notes("eda", 6); focus(300, 150, 1.2, 4.0)
				1: pose("ilyan", "ilyan_speak"); face("eda", true); pose("eda", "eda_stand"); focus(268, 150, 1.25, 3.0)
				2: face("eda", false); pose("eda", "eda_sing"); notes("eda", 8); pose("ilyan", "ilyan_lookup"); focus(340, 130, 1.1, 4.0)
				3:
					pose("ilyan", "ilyan_stand")
					var g: Sprite2D = glow(380, 150, 7.0, 0.0, "light_warm", 30, DEPTH_FAR)
					g.create_tween().tween_method(func(v: float): g.set_meta("base_alpha", v), 0.0, 0.6, 4.0)
					focus(380, 110, 1.0, 6.0)
		"mem_names":
			match i:
				0: focus(280, 150, 1.08, 5.0)
				1:
					pose("eda", "eda_speak"); focus(268, 160, 1.35, 4.0, 20)
					_rise_names(4)
				2: face("ilyan", false); pose("ilyan", "ilyan_lookup"); focus(250, 160, 1.3, 3.0)
				3: pose("eda", "eda_speak"); pose("ilyan", "ilyan_stand"); _rise_names(8); _slow_rain(5.0); focus(270, 140, 1.05, 6.0)
		"mem_garden":
			match i:
				0: focus(300, 168, 1.35, 4.0, 14)
				1: pose("ilyan", "ilyan_speak"); focus(270, 160, 1.25, 3.0)
				2:
					pose("eda", "eda_speak"); face("eda", true); focus(285, 160, 1.3, 3.0)
					if fx.has("petals"): fx.petals.amount = 40
				3: pose("eda", "eda_plant"); pose("ilyan", "ilyan_stand"); focus(420, 170, 1.15, 7.0)
		"mem_tears":
			match i:
				0: move("eda", 170, 4.0); pose("eda", "eda_walk"); _later(4.0, func(): pose("eda", "eda_jar")); focus(185, 160, 1.2, 4.5)
				1: face("ilyan", true); pose("ilyan", "ilyan_speak"); focus(195, 160, 1.3, 3.0, -10)
				2: pose("eda", "eda_jar"); pose("ilyan", "ilyan_cry"); focus(172, 150, 1.38, 4.0, 10)
				3:
					pose("ilyan", "ilyan_stand"); face("ilyan", true); pose("eda", "eda_stand")
					var g: Sprite2D = glow(190, 160, 3.0, 0.0)
					g.create_tween().tween_method(func(v: float): g.set_meta("base_alpha", v), 0.0, 0.55, 3.0)
					focus(190, 150, 1.15, 5.0)
		"mem_river":
			match i:
				0: focus(318, 160, 1.25, 4.0, -10)
				1: pose("eda", "eda_give"); focus(264, 170, 1.3, 3.0)
				2: pose("ilyan", "ilyan_listen"); focus(240, 170, 1.32, 3.0)
				3:
					pose("eda", "eda_hum"); notes("eda", 8)
					actors.ferry.pause()                         # the ferryman stops rowing to listen
					focus(285, 150, 1.05, 6.0)
		"mem_choir":
			match i:
				0: pose("eda", "eda_sing"); notes("eda", 6); focus(330, 150, 1.12, 5.0)
				1: focus(380, 140, 1.38, 4.0)
				2: pose("eda", "eda_stand"); face("eda", false); focus(300, 160, 1.3, 3.0)
				3:
					# he does not answer: the candles dip, the light cools a little, we drift back to the boy watching
					for l in lights:
						if is_instance_valid(l):
							var a: float = l.get_meta("base_alpha")
							l.create_tween().tween_method(func(v: float): l.set_meta("base_alpha", v), a, a * 0.55, 4.0)
					var tw := create_tween()
					tw.tween_property(actors.redman, "modulate", Color(0.55, 0.42, 0.45), 4.0)
					focus(170, 160, 1.22, 6.0)
		"mem_bell":
			match i:
				0: pose("ilyan", "ilyan_cry"); focus(180, 160, 1.3, 4.0)
				1: focus(260, 120, 1.15, 4.0)
				2:
					pose("eda", "eda_walk"); move("eda", 300, 3.0); face("eda", true)
					_later(3.0, func(): pose("eda", "eda_reach"))
					focus(310, 150, 1.25, 4.0)
				3:
					# the first dawn: the Bell rings; everything goes white; she is already part of the light
					var tw := create_tween()
					tw.tween_property(actors.eda, "modulate", Color(0.75, 0.82, 1.3, 0.9), 3.0)
					var g: Sprite2D = glow(280, 100, 6.0, 0.0, "light_pale", 30)
					g.create_tween().tween_method(func(v: float): g.set_meta("base_alpha", v), 0.0, 0.45, 3.5)
					pose("ilyan", "ilyan_stand")
					focus(260, 130, 1.0, 6.0)

## When the memory ends: the picture brightens and comes apart into motes.
func dissolve(t: float) -> void:
	if still:
		return                      # the picture simply fades with the vision
	particles("end", Color(1, 0.92, 0.75, 1.0), 60, Rect2(100, 60, 360, 140), Vector2(0.1, -1), 20, 35, 2.5)
	var tw := create_tween().set_parallel(true)
	for k in actors:
		tw.tween_property(actors[k], "modulate:a", 0.0, t)
	tw.tween_property(self, "zoom", zoom + 0.06, t)

func _later(t: float, f: Callable) -> void:
	var tw := create_tween()
	tw.tween_interval(t)
	tw.tween_callback(f)

func _fade_rain(t: float) -> void:
	if fx.has("rain"):
		var p: CPUParticles2D = fx.rain
		create_tween().tween_property(p, "modulate:a", 0.15, t)

func _slow_rain(t: float) -> void:
	if fx.has("rain"):
		var p: CPUParticles2D = fx.rain
		create_tween().tween_property(p, "speed_scale", 0.35, t)
		create_tween().tween_property(p, "modulate:a", 0.4, t)

func _rise_names(n: int) -> void:
	# each name she says becomes a small warm light lifting out of the grey
	var s: AnimatedSprite2D = actors.get("eda")
	for i in n:
		var m := RoomBuilder.make_light("light_warm", s.position + Vector2(randf_range(-6, 6), -34), 0.09, 0.0)
		m.z_index = 30
		add_child(m)
		var tw := m.create_tween()
		tw.tween_interval(i * 0.6)
		tw.tween_property(m, "modulate:a", 0.95, 0.4)
		tw.parallel().tween_property(m, "position", m.position + Vector2(randf_range(-60, 60), randf_range(-60, -90)), 4.0).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "modulate:a", 0.0, 1.0)
		tw.tween_callback(m.queue_free)
