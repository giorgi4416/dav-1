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
func warn(x: float, y: float, delay: float, scale := 1.0) -> void:
	var s := Fx.spawn("warn", Vector2(x, y - 16), false, 0, scale)
	if s:
		s.sprite_frames.set_animation_loop("warn", true)
		get_tree().create_timer(delay, false).timeout.connect(func(): if is_instance_valid(s): s.queue_free())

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
