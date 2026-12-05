extends Enemy
class_name Boss
## Guardian base: dormant until approached → arena locks → intro → phased attack patterns → defeat cinematic.
## Every attack is telegraphed (flash + sound + ground warnings). Parrying a parryable attack stuns briefly.

const Story = preload("res://scripts/data/story.gd")

var boss_id := ""
var fighting := false
var awake := false
var phase := 1
var floor_y := 0.0
var attack_cd := 1.2
var _queue: Array = []
var _invuln_t := 0.0
var wake_range := 150.0
var music_name := "boss"
var final_boss := false

func setup() -> void:
	flying = true
	poise = 999
	knock_mult = 0.0
	contact_damage = 1

func on_ready() -> void:
	floor_y = Game.world.floor_below(position)
	position.y = floor_y
	play("idle")
	_face(-1)
	add_child(RoomBuilder.make_light(light_name(), Vector2(0, -50), 2.4, 0.35))

func light_name() -> String:
	return "light_warm"

## 4.2: each guardian's attacks share one signature colour (warnings, auras, impacts).
const SIGNATURE := {
	"abbess": Color(1.0, 0.66, 0.28), "warden": Color(0.72, 0.85, 0.55), "ondrel": Color(0.45, 0.95, 0.95),
	"cantor": Color(1.0, 0.32, 0.3), "hymn": Color(0.86, 0.84, 1.0),
}
## Attacks that cannot be parried (roll or jump instead). Everything else telegraphed by a guardian can be.
const UNPARRYABLE := {
	"abbess": ["pillars", "slam"], "warden": ["leap", "roots", "rain"], "ondrel": ["beam", "rain", "descend"],
	"cantor": ["bells", "slam", "choir", "teleport"], "hymn": ["pillars", "roots", "beam_low", "tolls"],
}
func signature() -> Color:
	return SIGNATURE.get(boss_id, Color(1, 0.8, 0.5))

## Wind-up: the guardian flashes, light gathers into it, and a glint flares at its head:
## gold = this blow can be parried, red = it cannot (roll instead).
func telegraph(color := Color(1, 0.35, 0.25), sound := true) -> void:
	super.telegraph(color, sound)
	if not is_inside_tree():
		return
	var head := global_position + Vector2(facing * hurt_size.x * 0.25, -hurt_size.y * 0.85)
	var parryable: bool = not (state in UNPARRYABLE.get(boss_id, []))
	_glint(head, Color(1.0, 0.88, 0.45) if parryable else Color(1.0, 0.22, 0.18))
	_gather(signature())

## A four-point star that pops at the guardian's head (big enough to read on a phone mid-fight).
func _glint(pos: Vector2, col: Color) -> void:
	var layer: Node = Game.world.fx if Game.world else null
	if layer == null:
		return
	var star := Polygon2D.new()
	var pts := PackedVector2Array()
	for k in 8:
		var a := k * PI / 4.0
		var r := 11.0 if k % 2 == 0 else 2.0
		pts.append(Vector2(cos(a), sin(a)) * r)
	star.polygon = pts
	star.color = col
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	star.material = m
	star.position = pos
	star.scale = Vector2(0.2, 0.2)
	layer.add_child(star)
	var core := Polygon2D.new()
	core.polygon = PackedVector2Array([Vector2(-2, 0), Vector2(0, -2), Vector2(2, 0), Vector2(0, 2)])
	core.color = Color(1, 1, 1)
	star.add_child(core)
	var t := star.create_tween()
	t.tween_property(star, "scale", Vector2(1.5, 1.5), 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(star, "rotation", PI / 4.0, 0.4)
	t.tween_property(star, "scale", Vector2(0.9, 0.9), 0.12)
	t.tween_property(star, "modulate:a", 0.0, 0.2)
	t.tween_callback(star.queue_free)

func _gather(col: Color) -> void:
	var layer: Node = Game.world.fx if Game.world else null
	if layer == null:
		return
	var p := CPUParticles2D.new()
	p.position = global_position + Vector2(0, -hurt_size.y * 0.5)
	p.one_shot = true
	p.explosiveness = 0.6
	p.amount = 18
	p.lifetime = 0.45
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE_SURFACE
	p.emission_sphere_radius = hurt_size.y * 0.9
	p.gravity = Vector2.ZERO
	p.radial_accel_min = -260
	p.radial_accel_max = -200
	p.initial_velocity_min = 0
	p.initial_velocity_max = 5
	p.scale_amount_min = 1
	p.scale_amount_max = 2
	p.color = col
	var g := Gradient.new()
	g.set_color(0, Color(col, 0.0))
	g.set_color(1, Color(col, 1.0))
	p.color_ramp = g
	layer.add_child(p)
	p.emitting = true
	get_tree().create_timer(0.8, false).timeout.connect(p.queue_free)

func is_vulnerable() -> bool:
	return fighting and _invuln_t <= 0

func _physics_process(delta: float) -> void:
	if not awake:
		if player and abs(to_player().x) < wake_range and abs(to_player().y) < 120 and not player.dead:
			awake = true
			_begin()
		return
	if not fighting:
		return
	_invuln_t = max(0.0, _invuln_t - delta)
	super._physics_process(delta)

func _begin() -> void:
	Game.world.lock_arena()
	var cs: Cutscene = Game.world.cutscene
	await cs.boss_intro(self)
	if not is_instance_valid(self) or not is_inside_tree():
		return
	fighting = true
	Audio.music(music_name, 0.8)
	_update_bar()
	set_state("idle")

func intro_pose() -> void:
	face_player()
	var anims := sprite.sprite_frames.get_animation_names()
	play(anims[1] if anims.size() > 1 else "idle", true)
	get_tree().create_timer(1.0).timeout.connect(play.bind("idle", false))

func _update_bar() -> void:
	var d: Dictionary = Story.BOSSES[boss_id]
	Game.world.hud.boss_bar(d.title, clamp(float(hp) / max_hp, 0.0, 1.0), fighting and not dead)

func take_hit(info: Dictionary) -> String:
	var r := super.take_hit(info)
	if r == "hit":
		_update_bar()
		var frac := float(hp) / max_hp
		var new_phase := 1 if frac > 0.66 else (2 if frac > 0.33 else 3)
		if new_phase > phase and hp > 0:
			phase = new_phase
			_invuln_t = 0.8
			_queue.clear()
			on_phase(phase)
	return r

func on_phase(_p: int) -> void:
	Audio.sfx("roar")
	# a phase change is announced by the arena itself: a ring of force, dust from above, a beat of slow time
	var c := global_position + Vector2(0, -hurt_size.y * 0.5)
	Fx.impact(c, 3.5, true)
	Fx.impact(c, 2.2, false)
	Fx.burst(c, Color(1, 0.85, 0.6), 24, 120, 0.9, 80)
	Fx.hitstop(0.12)
	Fx.shake(4, 0.5)
	Fx.flash(Color(1, 0.9, 0.7, 0.4), 0.4)
	telegraph(Color(1, 0.95, 0.8), false)

func stagger(_t: float) -> void:
	pass  # guardians do not flinch from ordinary blows

func on_parried(_by) -> void:
	stun_t = 0.9
	set_state("stagger")
	play("hurt", true)
	_queue.clear()
	attack_cd = 1.0

func die(_info: Dictionary) -> void:
	if final_boss:
		hp = 1
		_finale()
		return
	dead = true
	fighting = false
	contact_enabled = false
	var c := global_position + Vector2(0, -hurt_size.y * 0.5)
	for i in 3:
		get_tree().create_timer(0.25 * i).timeout.connect(Fx.impact.bind(c, 2.0 + i * 1.5, i % 2 == 0))
	_update_bar()
	Game.world.hud.boss_bar("", 0, false)
	play("hurt", true)
	Engine.time_scale = 0.3
	get_tree().create_timer(0.8, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	await get_tree().create_timer(0.9, true, false, true).timeout
	# clear stray projectiles
	for n in Game.world.entities.get_children():
		if n is Projectile:
			n.queue_free()
	var w = Game.world
	await w.cutscene.boss_defeat(self)
	w.unlock_arena()
	Audio.music(w.region, 2.0)

func _finale() -> void:
	fighting = false
	dead = true
	contact_enabled = false
	Game.world.hud.boss_bar("", 0, false)
	for n in Game.world.entities.get_children():
		if n is Projectile:
			n.queue_free()
	await Game.world.cutscene.final_choice(self)

func dissolve() -> void:
	play("death", true)
	await sprite.animation_finished
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 0.6)
	t.tween_callback(queue_free)

func calm() -> void:
	play("idle")

# ---------------------------------------------------------------- pattern driver
func ai(delta: float) -> void:
	if state == "idle":
		attack_cd -= delta
		idle_move(delta)
		if attack_cd <= 0:
			if _queue.is_empty():
				_queue = choose_attacks()
			var a: String = _queue.pop_front()
			set_state(a)
			start_attack(a)
	else:
		run_attack(state, delta)

func idle_move(_delta: float) -> void:
	pass

func choose_attacks() -> Array:
	return []

func start_attack(_a: String) -> void:
	pass

func run_attack(_a: String, _delta: float) -> void:
	pass

func finish(cd := 1.0) -> void:
	set_state("idle")
	attack_cd = cd * (0.75 if phase >= 3 else (0.88 if phase == 2 else 1.0))
	play("idle")

# ---------------------------------------------------------------- shared attack helpers
## A column of the guardian's light rises from the floor where something will strike; it pulses faster and
## brightens as the moment comes, so the timing can be read, not only the place.
func warn(x: float, y: float, delay: float, scale := 1.0) -> void:
	var layer: Node = Game.world.fx if Game.world else null
	if layer == null:
		return
	var col := signature()
	var col_node := Node2D.new()
	col_node.position = Vector2(x, y)
	layer.add_child(col_node)
	var beam := Polygon2D.new()
	var w := 9.0 * scale
	beam.polygon = PackedVector2Array([Vector2(-w, 0), Vector2(w, 0), Vector2(w * 0.4, -70), Vector2(-w * 0.4, -70)])
	beam.vertex_colors = PackedColorArray([Color(col, 0.55), Color(col, 0.55), Color(col, 0.0), Color(col, 0.0)])
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	beam.material = m
	col_node.add_child(beam)
	var glyph := Line2D.new()
	glyph.width = 2
	glyph.default_color = Color(col, 0.9)
	glyph.points = PackedVector2Array([Vector2(-w - 3, -1), Vector2(w + 3, -1)])
	glyph.material = m
	col_node.add_child(glyph)
	var sparks := CPUParticles2D.new()
	sparks.amount = 6
	sparks.lifetime = 0.5
	sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	sparks.emission_rect_extents = Vector2(w, 1)
	sparks.direction = Vector2.UP
	sparks.spread = 10
	sparks.gravity = Vector2.ZERO
	sparks.initial_velocity_min = 20
	sparks.initial_velocity_max = 50
	sparks.color = col
	col_node.add_child(sparks)
	col_node.modulate.a = 0.0
	var t := col_node.create_tween()
	# fade in, then three quickening pulses ending at the strike
	t.tween_property(col_node, "modulate:a", 0.7, delay * 0.3)
	var rest := delay * 0.7
	for k in 3:
		var d: float = rest * [0.45, 0.33, 0.22][k]
		t.tween_property(col_node, "modulate:a", 0.35, d * 0.5)
		t.tween_property(col_node, "modulate:a", 1.0, d * 0.5)
	t.tween_property(col_node, "modulate:a", 0.0, 0.15)
	t.tween_callback(col_node.queue_free)

## Ground eruption (flame pillar / root): warned, then a vertical hitbox. Not parryable.
func eruption(x: float, delay: float, anim := "flame_pillar", dmg := 1, height := 44.0) -> void:
	warn(x, floor_y, delay)
	# bound-method callbacks are dropped automatically if this guardian is freed (room reload)
	get_tree().create_timer(delay, false).timeout.connect(_erupt.bind(x, anim, dmg, height))

func _erupt(x: float, anim: String, dmg: int, height: float) -> void:
	if dead or not is_inside_tree():
		return
	var s := Fx.spawn(anim, Vector2(x, floor_y - 16), false, 0, 1.0, anim == "flame_pillar")
	if s:
		s.scale = Vector2(1.0, height / 32.0)
		s.position.y = floor_y - height * 0.5
	Audio.sfx("flame" if anim == "flame_pillar" else "break", 0.1, -6.0)
	# the strike bursts from the floor in the guardian's colour and throws grit sideways
	var col := signature()
	Fx.burst(Vector2(x, floor_y - 2), col, 10, 120, 0.5, 260, 50, Vector2.UP)
	Fx.burst(Vector2(x, floor_y - 1), Color(0.6, 0.56, 0.54, 0.8), 6, 80, 0.4, 300, 30, Vector2(1, -0.4))
	Fx.burst(Vector2(x, floor_y - 1), Color(0.6, 0.56, 0.54, 0.8), 6, 80, 0.4, 300, 30, Vector2(-1, -0.4))
	Fx.shake(1.5, 0.12)
	var h := Hitbox.make("enemy", Vector2.ZERO, Vector2(14, height), {"damage": dmg, "knockback": Vector2(80, -200), "parryable": false, "source": self}, 0.35)
	h.global_position = Vector2(x, floor_y - height * 0.5)
	Game.world.entities.add_child(h)

## Something falls from the ceiling at x (glass shard, bell). Warned on the floor first.
func falling(x: float, delay: float, anim := "glass", dmg := 1) -> void:
	warn(x, floor_y, delay)
	get_tree().create_timer(max(0.0, delay - 0.45), false).timeout.connect(_fall.bind(x, anim, dmg))

func _fall(x: float, anim: String, dmg: int) -> void:
	if dead or not is_inside_tree():
		return
	var p := shoot(anim, Vector2(x, floor_y - 200), Vector2(0, 420), dmg, 0.0, 0.7, false)
	p.hits_walls = false
	p.size = Vector2(10, 14)

func ring_shot(center: Vector2, n: int, speed: float, anim := "note", offset := 0.0, parryable := true) -> void:
	for i in n:
		var a := offset + i * TAU / n
		shoot(anim, center, Vector2(cos(a), sin(a)) * speed, 1, 0.0, 4.0, parryable)

func aimed(from: Vector2, speed: float, anim := "glass", spread := 0.0) -> void:
	var dir := (player.global_position + Vector2(0, -14) - from).normalized().rotated(spread)
	shoot(anim, from, dir * speed, 1, 0.0, 4.0, true)

func arena_x(frac: float) -> float:
	return Game.world.room_size.x * frac
