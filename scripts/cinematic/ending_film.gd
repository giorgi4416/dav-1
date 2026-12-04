extends Film
## THE LAST HYMN — the final film (4.1). One film, three endings, chosen in the Heart of the Bell.
##   I    0–23  THE HEART   the inside of the Bell; Eda singing alone; Ilyan; two hands reaching across the dark
##   II  23–57  THE CHOICE  keeper: the mask falls, he walks into the light, she is let go
##                          unsung: the blade, the Bell breaks, her voice goes out like a candle
##                          lullaby: the music box, she remembers and sings the high part, the Bell turns
##   III 57–84  THE DAWN    keeper: a girl on the Parish steps, Maud's candle, the Bell with a different voice
##                          unsung: the city weeping, sixty-two names, forty days, a new song — and one kept
##                          lullaby: the Belfry roof at sunrise, brother and sister, the first name given back
##   84  title · 90 credits roll over the living final scene, then the title screen.
## Captions are Story.ENDINGS[ending].lines, in order. Times are mirrored in tools/audio/gen_audio.py v41().

const Story = preload("res://scripts/data/story.gd")
const T_FACE := 7.0
const T_HIM := 13.0
const T_HANDS := 18.0
const T_ACT2 := 23.0
const T_DAWN := 57.0
const T_TITLE := 84.0
const T_CREDITS := 90.0

var ending := "unsung"
var lines: Array = []
var shot := ""
var rings: Sprite2D               # the Bell's song, slowly turning
var ring_turn := 0.0              # extra turn of the Bell's song (Lullaby: the Bell turns)
var living: Array = []            # close-up sprites that breathe
var credits: Label
var _credits_on := false
var _credits_t := 0.0
var _exiting := false
# shot handles (set from inside cut() builders, so they must be members, not captured locals)
var face: AnimatedSprite2D
var hands: AnimatedSprite2D
var box: AnimatedSprite2D
var back: AnimatedSprite2D
var big: Sprite2D
var hy: AnimatedSprite2D
var flame: Sprite2D
var h := {}
var r := {}

func _ready() -> void:
	ending = String(Game.state.get("ending", "unsung"))
	if not Story.ENDINGS.has(ending):
		ending = "unsung"
	lines = Story.ENDINGS[ending].lines
	setup_film("res://assets/audio/music/ending_%s.ogg" % ending)
	# taller lower bar: the epilogue captions are long (and longer in Georgian)
	bars[1].offset_top = -36
	caption.offset_top = -35
	caption.offset_bottom = -2
	fade.color.a = 1.0
	_run()

func C(x: float, y: float) -> Vector2:
	return vs * 0.5 + Vector2(x, y)

## A point in a 560x240 painting whose centre sits 30px above the screen's centre.
func L(lx: float, ly: float) -> Vector2:
	return C(lx - 280.0, ly - 150.0)

func film_process(delta: float) -> void:
	if is_instance_valid(rings):
		# a slow sway; the layer is drawn oversized so a turn never shows its edges
		rings.rotation = sin(_elapsed * 0.17) * 0.05 + ring_turn
	var t := _elapsed
	for s in living:
		if is_instance_valid(s):
			var k: float = s.get_meta("k", 0.0)
			s.offset.y = s.get_meta("oy") + sin(t * 1.3 + k) * 0.8
			s.skew = sin(t * 0.7 + k) * 0.004
	if _credits_on and credits:
		_credits_t += delta
		credits.position.y -= delta * 15.0
		if credits.position.y + credits.size.y < 10:
			_exit()

func _input(e: InputEvent) -> void:
	if not _credits_on or _credits_t < 1.0:
		return
	if (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("attack") or e.is_action_pressed("ui_accept"):
		_exit()

# ------------------------------------------------------------------ building blocks
func still(sheet: String, an: String, frame: int, anchor: Vector2, sc: float, z := 5) -> AnimatedSprite2D:
	var s := anim(sheet, an, anchor, 1.0, sc, z)
	s.stop()
	s.frame = frame
	s.set_meta("oy", s.offset.y)
	s.set_meta("k", randf() * TAU)
	living.append(s)
	return s

func cut_white(build: Callable, t := 1.4) -> void:
	if _skipped:
		return
	fade.color = Color(1, 0.97, 0.9, 0)
	await fade_to(1.0, t)
	if _skipped:
		return
	clear_stage()
	build.call()
	await fade_to(0.0, t)
	fade.color = Color(0, 0, 0, 0)

func clear_stage() -> void:
	super.clear_stage()
	living.clear()
	rings = null
	ring_turn = 0.0

func _layers3(prefix: String, y := -30.0) -> void:
	var far := pic("res://assets/v41/%s_0.png" % prefix, C(0, y), 0.35, 1.7 if prefix == "heart" else 1.0, -10)
	if prefix == "heart":
		rings = far
	pic("res://assets/v41/%s_1.png" % prefix, C(0, y), 1.0, 1.0, 0)
	pic("res://assets/v41/%s_2.png" % prefix, C(0, y), 1.5, 1.0, 20)

func _heart() -> Dictionary:
	shot = "heart"
	solid(Color(0.03, 0.02, 0.07))
	_layers3("heart", -20)
	light("light_pale", C(0, -40), 4.5, 0.35, 0.5, 2)
	motes(Color(0.7, 0.75, 1.0, 0.8), 40, true, 8, 6.0)
	var hy := anim("hymn", "sing", C(40, 40), 1.0, 1.0, 6)
	light("light_pale", C(40, 0), 1.8, 0.5, 1.0, 5)
	var il := anim("ilyan", "idle", C(-90, 62), 1.0, 1.0, 7)
	return {"hymn": hy, "ilyan": il}

func _closeup(sheet: String, an: String, frame: int, cool := true) -> AnimatedSprite2D:
	shot = "close"
	gradient_bg(Color(0.05, 0.04, 0.12) if cool else Color(0.16, 0.1, 0.07), Color(0.01, 0.01, 0.03))
	light("light_pale" if cool else "light_warm", C(24, -14), 3.2, 0.35, 0.6, 1)
	motes(Color(0.75, 0.8, 1.0, 0.7) if cool else Color(1, 0.85, 0.6, 0.7), 26, true, 8, 5.0)
	var s := still(sheet, an, frame, C(0, 6), 1.6, 5)
	tween_cam(Vector2(0, -2), 1.08, 6.0)
	return s

func _hands(frame: int) -> AnimatedSprite2D:
	shot = "hands"
	gradient_bg(Color(0.04, 0.03, 0.1), Color(0.0, 0.0, 0.02))
	motes(Color(0.8, 0.82, 1.0, 0.6), 24, true, 8, 4.0)
	var s := still("hands2", "meet", frame, C(0, 0), 1.8, 5)
	tween_cam(Vector2(0, 0), 1.1, 5.0)
	return s

func _dawn() -> Dictionary:
	shot = "dawn"
	solid(Color(0.24, 0.22, 0.3))
	_layers3("dawn")
	motes(Color(1, 0.9, 0.7, 0.7), 30, true, 8, 4.0)
	light("light_warm", L(300, 176), 5.0, 0.35, 0.35, 2)
	return {}

func _rooftop() -> Dictionary:
	shot = "roof"
	solid(Color(0.3, 0.2, 0.22))
	for i in 3:
		pic("res://assets/v41/mem_rooftop_%d.png" % i, C(0, -30), [0.35, 1.0, 1.5][i], 1.0, [-10, 0, 20][i])
	light("light_warm", L(380, 150), 6.0, 0.4, 0.35, 2)
	motes(Color(1, 0.9, 0.7, 0.7), 30, true, 8, 4.0)
	var e := anim("edagrown", "sing", L(302, 190), 1.0, 1.0, 6)
	var i2 := anim("ilyan", "idle", L(262, 190), 1.0, 1.0, 6)
	return {"eda": e, "ilyan": i2}

func _notes_from(node: Node2D, n: int, col := Color(1, 0.87, 0.55), spread := 40.0) -> void:
	for i in n:
		var m := RoomBuilder.make_light("light_warm", node.position + Vector2(randf_range(-6, 6), -30), 0.08, 0.0)
		m.modulate = col
		m.z_index = 12
		stage.add_child(m)
		var tw := m.create_tween()
		tw.tween_interval(i * 0.45)
		tw.tween_property(m, "modulate:a", 0.95, 0.3)
		tw.parallel().tween_property(m, "position", m.position + Vector2(randf_range(-spread, spread), randf_range(-60, -90)), 3.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(m, "modulate:a", 0.0, 0.8)
		tw.tween_callback(m.queue_free)

func _keeper_light_shot() -> void:
	shot = "heart"
	solid(Color(0.03, 0.02, 0.07))
	_layers3("heart", -20)
	big = light("light_pale", C(0, -10), 4.0, 0.45, 0.5, 2)
	motes(Color(0.75, 0.8, 1.0, 0.8), 50, true, 8, 7.0)
	hy = anim("hymn", "idle", C(0, 20), 1.0, 1.0, 5)
	back = anim("v4back", "walk", C(0, 96), 1.0, 1.6, 10)

func _candle_shot() -> void:
	shot = "candle"
	solid(Color(0.01, 0.01, 0.02))
	var c := anim("props16", "candles", C(0, 40), 1.0, 2.0, 5)
	c.modulate = Color(0.7, 0.65, 0.6)
	flame = light("light_warm", C(0, 18), 1.2, 0.8, 1.0, 6)
	motes(Color(0.6, 0.6, 0.65, 0.4), 10, true, 8, 3.0)

func _box_shot() -> void:
	shot = "box"
	gradient_bg(Color(0.14, 0.09, 0.07), Color(0.02, 0.01, 0.02))
	light("light_warm", C(0, -10), 3.0, 0.4, 0.6, 1)
	motes(Color(1, 0.85, 0.6, 0.7), 26, true, 8, 4.0)
	box = still("v4hands", "hands", 0, C(0, 10), 1.6, 5)
	tween_cam(Vector2(0, -6), 1.12, 7.0)

## A cut that cannot overwrite the credits scene if Skip lands while the screen is dark.
func cut(build: Callable, dip := 0.3) -> void:
	if _skipped:
		return
	await fade_to(1.0, dip)
	if _skipped:
		return
	clear_stage()
	build.call()
	await fade_to(0.0, dip)

# ------------------------------------------------------------------ the film
func _run() -> void:
	await get_tree().process_frame
	music.play()
	# ======================================================== I. THE HEART
	h = _heart()
	cam = Vector2(-10, -14); zoom = 1.0
	fade_to(0.0, 2.6)
	tween_cam(Vector2(20, -6), 1.18, 7.5)
	await at(T_FACE)
	if _skipped: return
	await cut(func(): face = _closeup("edaface", "face", 0), 0.5)
	if _skipped: return
	await at(11.5)
	if _skipped: return
	face.frame = 1                                  # she senses him
	await at(T_HIM)
	if _skipped: return
	await cut(func(): face = _closeup("v4film", "face", 4), 0.35)
	if _skipped: return
	await at(15.8)
	if _skipped: return
	face.frame = 5
	await at(T_HANDS)
	if _skipped: return
	await cut(func(): hands = _hands(0), 0.35)
	if _skipped: return
	await at(19.5)
	if _skipped: return
	hands.frame = 1
	await at(21.0)
	if _skipped: return
	hands.frame = 2
	flash(Color(1, 0.95, 0.85, 0.35), 1.2)
	await at(T_ACT2)
	if _skipped: return
	match ending:
		"keeper": await _keeper()
		"unsung": await _unsung()
		_: await _lullaby()
	# ======================================================== title, then credits
	await at(T_TITLE)
	if _skipped: return
	_title()
	await at(T_CREDITS)
	if _skipped: return
	_roll_credits()

# ------------------------------------------------------------------ THE KEEPER'S SILENCE
func _keeper() -> void:
	await cut(func(): h = _heart(), 0.4)
	if _skipped: return
	cam = Vector2(-30, 0); zoom = 1.1
	h.hymn.play("reach")
	h.ilyan.play("walk")
	tween_anchor(h.ilyan, C(-30, 62), 4.5)
	tween_cam(Vector2(0, -10), 1.3, 5.0)
	await at(25.0)
	if _skipped: return
	say(lines[0], 4.5)
	await at(27.5)
	if _skipped: return
	h.ilyan.play("idle")
	await cut(func(): face = _closeup("v4film", "face", 1), 0.35)
	if _skipped: return
	await at(29.5)
	if _skipped: return
	# the mask comes away: the face beneath is his own
	face.queue_free()
	living.erase(face)
	face = still("ilyanbare", "face", 0, C(0, 6), 1.6, 4)
	var mask := pic("res://assets/v41/mask.png", C(14, -2), 1.0, 1.6, 9)
	var mtw := mask.create_tween().set_parallel(true)
	mtw.tween_property(mask, "rotation", 1.9, 1.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	mtw.tween_property(mask, "modulate:a", 0.0, 1.4).set_delay(0.5)
	tween_anchor(mask, C(40, 150), 1.4)
	await at(32.0)
	if _skipped: return
	face.frame = 1
	await at(35.0)
	if _skipped: return
	face.frame = 2
	await at(37.5)
	if _skipped: return
	# he walks into the light; she is let go
	await cut(_keeper_light_shot, 0.4)
	if _skipped: return
	cam = Vector2(0, 10); zoom = 1.0
	tween_cam(Vector2(0, -6), 1.15, 9.0)
	tween_anchor(back, C(0, 58), 8.0)
	back.create_tween().tween_property(back, "scale", Vector2.ONE * 0.9, 8.0)
	big.create_tween().tween_property(big, "scale", Vector2.ONE * 9.0, 8.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await at(42.0)
	if _skipped: return
	# she comes loose from the Bell: the spectral figure thins into one small warm light that falls toward the city
	hy.create_tween().tween_property(hy, "modulate:a", 0.0, 3.5)
	var spark := light("light_warm", C(0, -10), 0.4, 0.9, 1.0, 12)
	spark.modulate.a = 0.0
	var stw := spark.create_tween()
	stw.tween_property(spark, "modulate:a", 0.95, 1.5)
	stw.tween_interval(0.5)
	tween_anchor(spark, C(-60, 160), 4.0)
	await at(46.0)
	if _skipped: return
	flash(Color(1, 1, 1, 1), 2.6)
	shake(3.0)
	back.visible = false
	await at(48.0)
	if _skipped: return
	await cut(func(): face = _closeup("edaface", "face", 2), 0.4)
	if _skipped: return
	await at(52.0)
	if _skipped: return
	face.frame = 3
	await at(55.6)
	if _skipped: return
	await cut_white(func(): _keeper_dawn(), 0.7)
	if _skipped: return
	# ---------------------------------------------- dawn on the Parish steps
	await at(59.0)
	if _skipped: return
	say(lines[1], 5.0)
	await at(64.5)
	if _skipped: return
	var girl: AnimatedSprite2D = stage.get_meta("girl")
	var candle: Sprite2D = stage.get_meta("candle")
	tween_anchor(candle, L(298, 170), 1.6)
	await at(66.0)
	if _skipped: return
	girl.play("eda_hold")
	say(lines[2], 5.0)
	await at(68.0)
	if _skipped: return
	girl.play("eda_hum")
	_notes_from(girl, 6)
	await at(72.0)
	if _skipped: return
	# the Bell rings — with a different voice
	tween_cam(Vector2(60, -40), 1.25, 3.0)
	var bl: Sprite2D = stage.get_meta("bell_light")
	var btw := bl.create_tween()
	btw.tween_property(bl, "modulate:a", 0.9, 0.3)
	btw.tween_property(bl, "modulate:a", 0.25, 4.0)
	flash(Color(1, 0.95, 0.8, 0.35), 1.6)
	shake(1.2)
	say(lines[3], 5.0)
	await at(78.5)
	if _skipped: return
	tween_cam(Vector2(10, 0), 1.05, 5.0)
	say(lines[4], 4.0)

func _keeper_dawn() -> void:
	_dawn()
	var girl := anim("kids", "eda_idle", L(300, 194), 1.0, 1.0, 6)
	var maud := anim("npcs", "maud", L(250, 202), 1.0, 1.0, 6)
	var candle := light("light_warm", L(258, 176), 0.7, 0.8, 1.0, 8)
	var bell_light := light("light_pale", L(432, 80), 1.6, 0.2, 0.35, 3)
	stage.set_meta("girl", girl)
	stage.set_meta("candle", candle)
	stage.set_meta("bell_light", bell_light)
	cam = Vector2(10, 6); zoom = 1.35
	tween_cam(Vector2(0, 0), 1.18, 9.0)
	set_tint(Color(1, 0.96, 0.9), 2.0)

# ------------------------------------------------------------------ THE UNSUNG DAWN
func _unsung() -> void:
	await cut(func(): face = _closeup("edaface", "face", 2), 0.4)
	if _skipped: return
	await at(27.0)
	if _skipped: return
	await cut(func(): h = _heart(), 0.3)
	if _skipped: return
	h.hymn.play("idle")
	h.ilyan.play("charge")
	set_layer_anchor(h.ilyan, C(-60, 62))
	cam = Vector2(-20, 0); zoom = 1.15
	tween_cam(Vector2(-6, -6), 1.3, 5.0)
	await at(31.2)
	if _skipped: return
	h.ilyan.play("heavy")
	await at(32.0)
	if _skipped: return
	# the strike: the Bell breaks
	flash(Color(1, 1, 1, 1), 1.8)
	shake(9.0)
	Game.haptic(120)
	h.hymn.play("hurt")
	var mid: Sprite2D
	for L2 in _layers:
		if L2.node is Sprite2D and L2.node.texture and L2.node.texture.resource_path.ends_with("heart_1.png"):
			mid = L2.node
	if mid:
		for side in [-1, 1]:
			var half := Sprite2D.new()
			half.texture = mid.texture
			half.region_enabled = true
			half.region_rect = Rect2(0 if side < 0 else 280, 0, 280, 240)
			half.offset = Vector2(-140 if side < 0 else 140, 0)
			add_layer(half, C(0, -20), 1.0, 1.0, 1)
			var tw := half.create_tween().set_parallel(true)
			tw.tween_property(half, "rotation", side * 0.25, 5.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_property(half, "modulate", Color(0.6, 0.4, 0.45, 0.0), 5.5)
			tween_anchor(half, C(side * 80, -10), 5.0)
		mid.visible = false
	var shards := CPUParticles2D.new()
	shards.amount = 90
	shards.one_shot = true
	shards.explosiveness = 0.95
	shards.lifetime = 3.0
	shards.position = C(30, 10)
	shards.direction = Vector2(0, -1)
	shards.spread = 180
	shards.initial_velocity_min = 40
	shards.initial_velocity_max = 160
	shards.gravity = Vector2(0, 40)
	shards.damping_min = 10; shards.damping_max = 30
	shards.scale_amount_min = 1.0; shards.scale_amount_max = 3.0
	shards.color = Color(0.86, 0.7, 0.42)
	shards.z_index = 15
	stage.add_child(shards)
	shards.emitting = true
	set_tint(Color(0.85, 0.75, 0.85), 3.0)
	await at(33.0)
	if _skipped: return
	say(lines[0], 4.5)
	await at(38.0)
	if _skipped: return
	set_tint(Color(1, 1, 1), 0.1)
	await cut(func(): face = _closeup("edaface", "face", 0), 0.5)
	if _skipped: return
	await at(42.5)
	if _skipped: return
	face.frame = 5
	face.create_tween().tween_property(face, "modulate:a", 0.0, 3.5).set_delay(0.5)
	await at(46.5)
	if _skipped: return
	# one candle in the dark; it goes out
	await cut(_candle_shot, 0.6)
	if _skipped: return
	cam = Vector2(0, 0); zoom = 1.0
	tween_cam(Vector2(0, 6), 1.2, 9.0)
	await at(51.5)
	if _skipped: return
	var ftw := flame.create_tween()
	ftw.tween_property(flame, "scale", Vector2.ONE * 0.2, 2.0)
	ftw.parallel().tween_property(flame, "modulate:a", 0.0, 2.0)
	await at(55.0)
	if _skipped: return
	await cut(func(): _unsung_dawn(), 1.0)
	if _skipped: return
	# ---------------------------------------------- the city on its knees
	await at(57.5)
	if _skipped: return
	say(lines[1], 5.0)
	await at(64.0)
	if _skipped: return
	tween_cam(Vector2(40, 4), 1.35, 4.0)
	say(lines[2], 5.0)
	_notes_from(stage.get_meta("maud"), 8, Color(1, 0.9, 0.65), 50.0)
	await at(70.0)
	if _skipped: return
	var cl: Sprite2D = stage.get_meta("candle")
	tween_cam(Vector2(20, 6), 1.5, 3.0)
	var ctw := cl.create_tween()
	ctw.tween_property(cl, "modulate:a", 0.0, 4.0)
	say(lines[3], 4.5)
	await at(76.0)
	if _skipped: return
	# forty days later: the same street, standing, singing again
	await cut(func(): _unsung_dawn(true), 0.8)
	if _skipped: return
	say(lines[4], 4.0)
	for p in stage.get_meta("folk"):
		_notes_from(p, 3, Color(1, 0.92, 0.7), 20.0)
	await at(81.0)
	if _skipped: return
	tween_cam(Vector2(-50, 2), 1.45, 3.0)
	say(lines[5], 3.0)

func _unsung_dawn(after := false) -> void:
	_dawn()
	var folk: Array = []
	var spots := [[150, 214, "woman"], [196, 208, "elder"], [372, 208, "man"], [416, 214, "child"], [444, 214, "worker"]]
	for sp in spots:
		var an: String = sp[2] + ("_stand" if after else ("_weep" if sp[2] != "worker" else "_kneel"))
		var p := anim("townsfolk", an, L(sp[0], sp[1]), 1.0, 1.0, 6)
		p.flip_h = sp[0] > 300
		folk.append(p)
	var maud := anim("npcs", "maud", L(318, 196), 1.0, 1.0, 6)
	var tob := anim("npcs", "tobiah", L(346, 196), 1.0, 1.0, 6)
	tob.flip_h = true
	var il := anim("ilyan", "heal" if after else "kneel", L(236, 202), 1.0, 1.0, 6)
	if not after:
		il.stop(); il.frame = 1
	var candle := light("light_warm", L(300, 186), 0.6, 0.85, 1.0, 8)
	if after:
		candle.visible = false
	stage.set_meta("folk", folk)
	stage.set_meta("maud", maud)
	stage.set_meta("candle", candle)
	cam = Vector2(0, 0); zoom = 1.12
	tween_cam(Vector2(0, -4), 1.05, 6.0)
	set_tint(Color(1, 0.97, 0.92) if after else Color(0.82, 0.8, 0.9), 1.0)

# ------------------------------------------------------------------ LULLABY
func _lullaby() -> void:
	await cut(_box_shot, 0.4)
	if _skipped: return
	await at(24.0)
	if _skipped: return
	say(lines[0], 5.0)
	await at(24.6)
	if _skipped: return
	box.frame = 1
	await at(26.0)
	if _skipped: return
	box.frame = 2
	await at(27.5)
	if _skipped: return
	box.frame = 3
	_notes_from(box, 6)
	await at(30.0)
	if _skipped: return
	await cut(func(): face = _closeup("edaface", "face", 0), 0.4)
	if _skipped: return
	await at(31.2)
	if _skipped: return
	face.frame = 1
	await at(33.5)
	if _skipped: return
	face.frame = 3
	await at(34.0)
	if _skipped: return
	say(lines[1], 4.0)
	await at(36.0)
	if _skipped: return
	face.frame = 4
	await at(40.0)
	if _skipped: return
	await cut(func(): h = _heart(), 0.4)
	if _skipped: return
	h.ilyan.play("heal")
	set_layer_anchor(h.ilyan, C(-50, 62))
	set_layer_anchor(h.hymn, C(30, 40))
	cam = Vector2(0, -4); zoom = 1.15
	tween_cam(Vector2(-6, -20), 1.0, 9.0)
	create_tween().tween_property(self, "ring_turn", -0.4, 9.0).set_trans(Tween.TRANS_SINE)   # the Bell turns
	set_tint(Color(1.08, 0.98, 0.85), 8.0)        # violet warming to gold
	await at(42.0)
	if _skipped: return
	say(lines[2], 5.5)
	for k in 10:
		var m := RoomBuilder.make_light("light_warm", C(randf_range(-150, 150), 70), 0.1, 0.0)
		m.z_index = 12
		stage.add_child(m)
		var tw := m.create_tween()
		tw.tween_interval(k * 0.6)
		tw.tween_property(m, "modulate:a", 0.95, 0.4)
		tw.parallel().tween_property(m, "position", m.position + Vector2(randf_range(-20, 20), -170), 5.0).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(m.queue_free)
	await at(50.0)
	if _skipped: return
	set_tint(Color(1, 1, 1), 0.2)
	await cut(func(): hands = _hands(1), 0.4)
	if _skipped: return
	await at(50.5)
	if _skipped: return
	say(lines[3], 4.0)
	await at(51.6)
	if _skipped: return
	hands.frame = 2
	await at(53.2)
	if _skipped: return
	hands.frame = 3
	flash(Color(1, 0.95, 0.8, 0.4), 1.5)
	await at(55.6)
	if _skipped: return
	await cut_white(func(): r = _rooftop(), 0.7)
	if _skipped: return
	# ---------------------------------------------- the Belfry roof at sunrise
	cam = Vector2(10, 10); zoom = 1.4
	tween_cam(Vector2(20, -2), 1.15, 10.0)
	await at(60.0)
	if _skipped: return
	_notes_from(r.eda, 8)
	await at(63.0)
	if _skipped: return
	say(lines[4], 5.0)
	await at(70.0)
	if _skipped: return
	_notes_from(r.eda, 6)
	_notes_from(r.ilyan, 3, Color(0.75, 0.85, 1.0))
	tween_cam(Vector2(34, -10), 1.08, 12.0)
	await at(74.0)
	if _skipped: return
	say(lines[5], 4.0)

# ------------------------------------------------------------------ title + credits
func _title() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.modulate.a = 0.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo := TextureRect.new()
	logo.texture = load("res://assets/v4/title_small_%s.png" % ("ka" if UiTheme.is_ka() else "en"))
	logo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	box.add_child(logo)
	var t := Label.new()
	t.text = tr(Story.ENDINGS[ending].title)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", UiTheme.fs(14))
	t.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	box.add_child(t)
	ui.add_child(box)
	ui.move_child(box, caption.get_index())
	box.name = "TitleBox"
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 2.0)
	tw.tween_interval(2.5)
	tw.tween_property(box, "modulate:a", 0.0, 1.5)
	tw.tween_callback(box.queue_free)

func _roll_credits() -> void:
	if _credits_on:
		return
	_credits_on = true
	skip_btn.visible = false
	set_tint(Color(0.55, 0.55, 0.62), 3.0)
	tween_cam(cam + Vector2(0, -10), zoom * 0.97, 60.0)
	if not music.playing or music.get_playback_position() > 95.0:
		Audio.music("ending", 3.0)
	else:
		var tw := create_tween()
		tw.tween_interval(max(0.5, 96.0 - music.get_playback_position()))
		tw.tween_callback(func(): Audio.music("ending", 4.0))
	credits = Label.new()
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.size = Vector2(vs.x, 0)
	credits.position = Vector2(0, vs.y)
	credits.add_theme_font_size_override("font_size", UiTheme.fs(10))
	credits.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	var ec := {"keeper": "The Keeper's Silence", "unsung": "The Unsung Dawn", "lullaby": "Lullaby"}
	var others: String = "\n\n" + (tr("There are three endings.\nEach is a different way to love someone you have lost.") if ending != "lullaby" else tr("You remembered everything."))
	credits.text = tr("THE LAST HYMN\n\nEnding: %s%s\n\n\nIlyan, a pilgrim\nEda, who sang\n\nMaud, the Lamplighter\nTobiah, Keeper of the Slate\nOsk, the Ferryman\nSister Wren\nAurel, the Bellwright\n\nSister Vessane\nMaelor\nSaint Ondrel\nThe Thousand-Voiced Cantor\n\n\nStory, art, music and code\nmade for this game\n\nBuilt with Godot Engine\n\n\nMemories found: %d / 8\nTime: %s\n\n\nThank you for remembering.") % [tr(ec.get(ending, "")), others, Game.memory_count(), _fmt_time(Game.playtime)]
	ui.add_child(credits)
	ui.move_child(credits, fade.get_index())

func _fmt_time(s: float) -> String:
	var m := int(s) / 60
	return "%d:%02d:%02d" % [m / 60, m % 60, int(s) % 60]

## Skip: from the film, go straight to the credits over the final scene; from the credits, to the title.
func finish() -> void:
	if _credits_on:
		_exit()
		return
	fade.color = Color(0, 0, 0, 1)
	clear_stage()
	match ending:
		"keeper": _keeper_dawn()
		"unsung": _unsung_dawn(true)
		_: _rooftop()
	caption.modulate.a = 0.0
	music.stop()
	Audio.music("ending", 2.0)
	_roll_credits()
	await fade_to(0.0, 1.0)

func _exit() -> void:
	if _exiting:
		return
	_exiting = true
	_done = true
	await fade_to(1.0, 1.2)
	Game.save_game()
	Game.to_title()
