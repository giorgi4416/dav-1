extends CharacterBody2D
class_name Player
## ILYAN. Touch-first platforming and melee: responsive acceleration, coyote time, jump buffer,
## three-hit combo, charged heavy, aerial/up/plunge attacks, roll, air dash, parry + riposte.

enum S { NORMAL, ATTACK, CHARGE, HEAVY, DODGE, DASH, PARRY, RIPOSTE, HURT, HEAL, CAST, DEAD, KNEEL }

# --- movement tuning (pixels, seconds)
const RUN := 124.0
const WALK := 64.0
const ACCEL := 1000.0
const DECEL := 1400.0
const AIR_ACCEL := 1150.0
const GRAV_UP := 900.0
const GRAV_DOWN := 1350.0
const MAX_FALL := 340.0
const JUMP_V := -365.0
const DOUBLE_V := -285.0
const JUMP_CUT := 0.55
const COYOTE := 0.15
const BUFFER := 0.2
const DODGE_T := 0.34
const DODGE_V := 215.0
const DASH_T := 0.2
const DASH_V := 290.0
const PARRY_WINDOW := 0.2
const IFRAMES := 1.0

var state := S.NORMAL
var facing := 1
var hp := 6
var resonance := 0.0
var flasks := 2
var dead := false
var water := 0
var control_locked := false
var auto_move := 0.0         # cutscene-driven horizontal input

var sprite: AnimatedSprite2D
var _fall_speed := 0.0
var _coyote := 0.0
var _buffer := 0.0
var _state_t := 0.0
var _combo := 0
var _combo_window := 0.0
var _invuln := 0.0
var _air_dash_ready := true
var _double_ready := true
var _parry_active := 0.0
var _riposte_window := 0.0
var _dodge_dir := 1
var _plunging := false
var _plunge_box: Hitbox = null
var _attack_queued := false
var _step_t := 0.0
var _was_floor := true
var _hurt_flash := 0.0
var _drop_t := 0.0
var _charge_t := 0.0
var _attack_anim := ""
var _heal_done := false
var _cast_done := false
var _interact_target: Node = null
var _jump_t := 0.0
var _jump_cut_done := true

func _ready() -> void:
	collision_layer = 1 << 1
	collision_mask = 1 | (1 << 8)
	floor_snap_length = 4.0
	floor_max_angle = deg_to_rad(50)
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(10, 26)
	cs.shape = sh
	cs.position = Vector2(0, -13)
	add_child(cs)
	sprite = Sprites.make("ilyan", "idle")
	add_child(sprite)
	var hurt := Area2D.new()
	hurt.collision_layer = 1 << 3
	hurt.collision_mask = 0
	hurt.monitoring = false
	var hcs := CollisionShape2D.new()
	var hsh := RectangleShape2D.new()
	hsh.size = Vector2(8, 22)
	hcs.shape = hsh
	hcs.position = Vector2(0, -12)
	hurt.add_child(hcs)
	add_child(hurt)
	refill()
	sprite.animation_finished.connect(_on_anim_finished)
	sprite.frame_changed.connect(_on_frame)

func refill() -> void:
	hp = Game.state.hp_max
	flasks = Game.state.flasks_max
	resonance = min(resonance, Game.state.res_max)

func revive() -> void:
	dead = false
	control_locked = false
	auto_move = 0.0
	_invuln = 1.5
	state = S.NORMAL
	velocity = Vector2.ZERO
	_invuln = 1.0
	refill()
	_play("idle")

# ================================================================ helpers
func _play(anim: String, restart := false) -> void:
	if sprite.animation != anim or restart:
		sprite.play(anim)
		if restart:
			sprite.frame = 0

func _set_state(s: S) -> void:
	state = s
	_state_t = 0.0

func _input_x() -> float:
	if control_locked:
		return auto_move
	return Input.get_axis("move_left", "move_right")

func _pressed(a: String) -> bool:
	return not control_locked and Input.is_action_just_pressed(a)

func _held(a: String) -> bool:
	return not control_locked and Input.is_action_pressed(a)

func set_water(d: int) -> void:
	var before := water
	water = max(0, water + d)
	if before == 0 and water > 0 and abs(velocity.y) > 60:
		Audio.sfx("splash")
		Fx.burst(global_position, Color(0.6, 0.9, 0.9), 10, 70, 0.5, 300, 50, Vector2.UP)
	if water > 0:
		_double_ready = true

func hud_ref():
	return Game.world.hud if Game.world else null

# ================================================================ main loop
func _physics_process(delta: float) -> void:
	_state_t += delta
	_invuln = max(0.0, _invuln - delta)
	_combo_window = max(0.0, _combo_window - delta)
	_parry_active = max(0.0, _parry_active - delta)
	_riposte_window = max(0.0, _riposte_window - delta)
	_drop_t = max(0.0, _drop_t - delta)
	collision_mask = 1 | (0 if _drop_t > 0 else (1 << 8))
	var on_floor := is_on_floor()
	if on_floor:
		_coyote = COYOTE
		_air_dash_ready = true
		_double_ready = true
	else:
		_coyote = max(0.0, _coyote - delta)
	if _pressed("jump"):
		_buffer = BUFFER
	else:
		_buffer = max(0.0, _buffer - delta)

	match state:
		S.NORMAL: _st_normal(delta, on_floor)
		S.ATTACK: _st_attack(delta, on_floor)
		S.CHARGE: _st_charge(delta)
		S.HEAVY, S.RIPOSTE, S.CAST: _st_locked_move(delta, 0.0)
		S.DODGE: _st_dodge(delta)
		S.DASH: _st_dash(delta)
		S.PARRY: _st_parry(delta, on_floor)
		S.HURT: _st_hurt(delta)
		S.HEAL: _st_heal(delta)
		S.KNEEL: _st_locked_move(delta, 0.0)
		S.DEAD: _st_locked_move(delta, 0.0)
	move_and_slide()
	_ledge_assist()
	# landing feedback
	var now_floor := is_on_floor()
	if now_floor and not _was_floor and state != S.DEAD:
		if velocity.y >= 0:
			Audio.sfx("land", 0.1, -6.0)
			Fx.spawn("dust", global_position + Vector2(0, -12))
			if _fall_speed > 260.0:
				_squash(1.18, 0.84)
			if state == S.NORMAL:
				_play("land", true)
		if _plunging:
			_end_plunge()
	_was_floor = now_floor
	_fall_speed = velocity.y if not now_floor else 0.0
	# invulnerability blink
	if _invuln > 0 and state != S.DODGE and not dead:
		sprite.visible = int(_invuln * 20) % 2 == 0
	else:
		sprite.visible = true
	_hurt_flash = max(0.0, _hurt_flash - delta)
	sprite.modulate = Color(1, 0.5, 0.5) if _hurt_flash > 0 else Color.WHITE
	_update_interact()

## Forgiving ledges: if the pilgrim reaches a ledge just short of its lip while pushing toward it,
## lift him over instead of letting him slide back down (mobile thumbs are imprecise).
func _ledge_assist() -> void:
	if is_on_floor() or not is_on_wall() or state != S.NORMAL or water > 0:
		return
	var ix := _input_x()
	if abs(ix) < 0.2 or velocity.y < -140:
		return
	var dir := 1.0 if ix > 0 else -1.0
	for up in [4.0, 8.0, 12.0]:
		var t := global_transform.translated(Vector2(0, -up))
		if not test_move(t, Vector2(dir * 3, 0)):
			global_position += Vector2(dir * 3, -up)
			velocity.y = min(velocity.y, 0.0)
			return

func _apply_gravity(delta: float, mult := 1.0) -> void:
	var g := GRAV_UP if velocity.y < 0 else GRAV_DOWN
	var maxf := MAX_FALL
	if water > 0:
		g *= 0.28
		maxf = 70.0
	velocity.y = min(velocity.y + g * mult * delta, maxf)

func _horizontal(delta: float, speed_mult := 1.0) -> void:
	var ix := _input_x()
	var target := 0.0
	if abs(ix) > 0.08:
		var spd := RUN if abs(ix) > 0.6 else WALK
		target = sign(ix) * spd * speed_mult
		if water > 0:
			target *= 0.6
	var a := ACCEL if is_on_floor() else AIR_ACCEL
	if target == 0.0:
		a = DECEL if is_on_floor() else AIR_ACCEL * 0.6
	velocity.x = move_toward(velocity.x, target, a * delta)

func _face_input() -> void:
	var ix := _input_x()
	if abs(ix) > 0.2:
		var f := 1 if ix > 0 else -1
		if f != facing:
			facing = f
			Sprites.flip_offset(sprite, "ilyan", facing < 0)

# ================================================================ states
func _st_normal(delta: float, on_floor: bool) -> void:
	_face_input()
	_horizontal(delta)
	_apply_gravity(delta)
	# jump / double jump / swim stroke / drop through platform
	if _buffer > 0:
		if _held("move_down") and on_floor and _standing_on_platform():
			_drop_t = 0.25
			_buffer = 0
			position.y += 2
		elif water > 0:
			velocity.y = -190.0
			_buffer = 0
			Audio.sfx("splash", 0.2, -10.0)
		elif _coyote > 0:
			_jump(JUMP_V)
		elif _double_ready and Game.has_ability("rising_verse"):
			_double_ready = false
			_jump(DOUBLE_V)
			Fx.spawn("parry_ring", global_position + Vector2(0, -4), false, 0, 0.7, true)
			Audio.sfx("dash", 0.05, -4.0)
	# variable jump height; a minimum hold time keeps quick touch taps from feeling stunted
	_jump_t += delta
	if not _held("jump") and velocity.y < -60 and water == 0 and _jump_t > 0.15 and not _jump_cut_done:
		velocity.y *= JUMP_CUT
		_jump_cut_done = true
	# actions
	if _pressed("attack"):
		_start_attack(on_floor)
		return
	if _pressed("dodge"):
		if on_floor or water > 0:
			_start_dodge()
		elif Game.has_ability("echo_step") and _air_dash_ready:
			_start_dash()
		return
	if _pressed("parry"):
		_start_parry()
		return
	if _pressed("special"):
		_start_cast()
		return
	if _pressed("heal"):
		_start_heal()
		return
	if _pressed("interact") and _interact_target:
		_interact_target.interact(self)
		return
	# animation
	if on_floor:
		if sprite.animation == "land" and sprite.is_playing():
			pass
		elif abs(velocity.x) > 70:
			_play("run")
		elif abs(velocity.x) > 8:
			_play("walk")
		else:
			_play("idle")
	else:
		_play("jump" if velocity.y < 0 else "fall")

func _jump(v: float) -> void:
	velocity.y = v
	_jump_t = 0.0
	_jump_cut_done = false
	_buffer = 0
	_coyote = 0
	Audio.sfx("jump", 0.08, -4.0)
	_play("jump", true)
	_squash(0.86, 1.14)
	Fx.spawn("dust", global_position + Vector2(0, -12))

func _standing_on_platform() -> bool:
	var space := get_world_2d().direct_space_state
	var q := PhysicsRayQueryParameters2D.create(global_position + Vector2(0, -2), global_position + Vector2(0, 6), 1)
	var hit_solid := space.intersect_ray(q)
	return hit_solid.is_empty()

# ---------------------------------------------------------------- attacks
const ATTACKS := {
	"attack1": {"t": 0.27, "on": 0.05, "off": 0.15, "c": Vector2(18, -16), "s": Vector2(30, 26), "dmg": 2, "kb": Vector2(110, -40), "sfx": "swing1", "lunge": 70.0},
	"attack2": {"t": 0.27, "on": 0.05, "off": 0.15, "c": Vector2(18, -18), "s": Vector2(30, 30), "dmg": 2, "kb": Vector2(110, -60), "sfx": "swing2", "lunge": 70.0},
	"attack3": {"t": 0.4, "on": 0.12, "off": 0.24, "c": Vector2(20, -14), "s": Vector2(36, 30), "dmg": 3, "kb": Vector2(230, -120), "sfx": "swing3", "lunge": 120.0, "shake": 2.5},
	"air_attack": {"t": 0.26, "on": 0.04, "off": 0.16, "c": Vector2(8, -16), "s": Vector2(42, 34), "dmg": 2, "kb": Vector2(120, -60), "sfx": "swing2", "lunge": 0.0},
	"up_attack": {"t": 0.3, "on": 0.05, "off": 0.17, "c": Vector2(4, -36), "s": Vector2(28, 30), "dmg": 2, "kb": Vector2(40, -160), "sfx": "swing1", "lunge": 0.0},
	"heavy": {"t": 0.36, "on": 0.0, "off": 0.12, "c": Vector2(14, -14), "s": Vector2(50, 30), "dmg": 6, "kb": Vector2(280, -140), "sfx": "heavy", "lunge": 160.0, "shake": 4.0, "heavy": true},
	"riposte": {"t": 0.36, "on": 0.0, "off": 0.1, "c": Vector2(22, -16), "s": Vector2(44, 26), "dmg": 8, "kb": Vector2(260, -100), "sfx": "heavy", "lunge": 220.0, "shake": 4.0, "heavy": true},
}

func _start_attack(on_floor: bool) -> void:
	if _riposte_window > 0:
		_riposte_window = 0
		_do_attack("riposte")
		_set_state(S.RIPOSTE)
		return
	if not on_floor and water == 0:
		if _held("move_down"):
			_start_plunge()
			return
		_do_attack("up_attack" if _held("move_up") else "air_attack")
		_set_state(S.ATTACK)
		return
	if _held("move_up"):
		_do_attack("up_attack")
		_set_state(S.ATTACK)
		return
	_combo = (_combo % 3) + 1 if _combo_window > 0 else 1
	_do_attack("attack%d" % _combo)
	_set_state(S.ATTACK)

func _do_attack(name: String) -> void:
	_face_input()
	var a: Dictionary = ATTACKS[name]
	_attack_anim = name
	_attack_queued = false
	_play(name, true)
	Audio.sfx(a.sfx, 0.08)
	# anticipation: the body gathers before the blade moves (strongest on the big blows)
	if name in ["attack3", "heavy", "riposte"]:
		_squash(0.86, 1.1)
	else:
		_squash(0.94, 1.04)
	if a.lunge > 0 and is_on_floor():
		velocity.x = facing * a.lunge
	if name == "air_attack" and velocity.y > 0:
		velocity.y *= 0.4   # a little hang time on aerial swings
	var box := Hitbox.make("player", a.c, a.s, {"damage": a.dmg, "knockback": a.kb, "heavy": a.get("heavy", false), "source": self, "kind": name}, a.off - a.on + 0.02, facing)
	var tm := get_tree().create_timer(max(0.001, a.on), false)
	tm.timeout.connect(func():
		if is_instance_valid(self) and (state == S.ATTACK or state == S.HEAVY or state == S.RIPOSTE) and _attack_anim == name:
			add_child(box)
			_slash_fx(name, a)
			box.hit_landed.connect(_on_hit_landed.bind(a))
		else:
			box.free())

## 4.2: every blow has its own trail shape, colour and timing, drawn along the arc the frames swing through:
##   [center offset, start deg, end deg, inner r, outer r, colour, sweep s]
const TRAILS := {
	"attack1": [Vector2(2, -18), -150.0, 35.0, 9.0, 22.0, Color(0.8, 0.9, 1.0, 0.9), 0.07],
	"attack2": [Vector2(4, -16), 70.0, -85.0, 9.0, 21.0, Color(0.62, 0.82, 1.0, 0.9), 0.07],
	"attack3": [Vector2(2, -20), -175.0, 55.0, 11.0, 29.0, Color(1.0, 0.94, 0.78, 1.0), 0.1],
	"air_attack": [Vector2(0, -16), -100.0, 250.0, 8.0, 22.0, Color(0.7, 0.95, 1.0, 0.85), 0.12],
	"up_attack": [Vector2(0, -22), 25.0, -205.0, 8.0, 21.0, Color(0.82, 0.92, 1.0, 0.9), 0.08],
	"heavy": [Vector2(2, -18), -165.0, 45.0, 12.0, 34.0, Color(1.0, 0.78, 0.36, 1.0), 0.09],
}
const HITSTOP := {"attack1": 0.04, "attack2": 0.045, "attack3": 0.07, "air_attack": 0.045, "up_attack": 0.045, "heavy": 0.095, "riposte": 0.13}

func _slash_fx(name: String, a: Dictionary) -> void:
	if name == "riposte":
		# a straight crimson-gold thrust, the one blow that is not an arc
		Fx.thrust_trail(global_position + Vector2(facing * 4.0, -17.0), facing, 50.0, Color(1.0, 0.45, 0.32))
		Fx.thrust_trail(global_position + Vector2(facing * 4.0, -15.0), facing, 38.0, Color(1.0, 0.85, 0.5))
		_squash(1.18, 0.86)
		return
	var tr: Array = TRAILS.get(name, [])
	if tr.is_empty():
		return
	var c: Vector2 = tr[0]
	Fx.arc_trail(global_position + Vector2(c.x * facing, c.y), facing, tr[1], tr[2], tr[3], tr[4], tr[5], tr[6], 0.16 if name != "heavy" else 0.24)
	match name:
		"attack3":
			_squash(1.14, 0.88)
			# the finisher bites into the ground in front of the pilgrim
			if is_on_floor():
				var gp := global_position + Vector2(facing * 26.0, -1.0)
				get_tree().create_timer(0.06, false).timeout.connect(func():
					Fx.burst(gp, Color(0.72, 0.68, 0.66, 0.8), 8, 70, 0.45, 260, 40, Vector2(facing, -1.2)))
		"heavy":
			_squash(1.2, 0.84)
			Fx.arc_trail(global_position + Vector2(c.x * facing, c.y), facing, tr[1] + 10.0, tr[2] - 5.0, 6.0, 16.0, Color(1, 1, 0.9, 0.8), tr[6] * 0.9, 0.12)
			if is_on_floor():
				# a low shockwave of dust and light running along the floor
				for k in 3:
					var gp2 := global_position + Vector2(facing * (18.0 + k * 12.0), -1.0)
					get_tree().create_timer(0.03 * k, false).timeout.connect(func():
						Fx.burst(gp2, Color(1.0, 0.82, 0.5, 0.9), 5, 60, 0.4, 200, 30, Vector2(0, -1)))
		_:
			_squash(1.07, 0.95)

func _squash(sx: float, sy: float) -> void:
	sprite.scale = Vector2(sx, sy)
	var tw := create_tween()
	tw.tween_property(sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _on_hit_landed(target, result, a: Dictionary) -> void:
	if result == "blocked":
		Audio.sfx("parry", 0.1, -8.0)
		velocity.x = -facing * 90
		return
	if result != "hit":
		return
	if target.is_in_group("enemy"):
		gain_resonance(0.22 if not a.get("heavy", false) else 0.5)
	Fx.hitstop(HITSTOP.get(_attack_anim, 0.075 if a.get("heavy", false) else 0.045))
	if is_instance_valid(target) and target is Node2D:
		var tp: Vector2 = (target as Node2D).global_position + Vector2(-facing * 4.0, -16.0)
		var heavy: bool = a.get("heavy", false)
		Fx.impact(tp, 1.3 if heavy else 0.9, heavy)
		# sparks fly the way the blade was travelling
		var tr: Array = TRAILS.get(_attack_anim, [])
		var dir := Vector2(facing, -0.3)
		if _attack_anim == "attack1": dir = Vector2(facing, 0.6)
		elif _attack_anim == "attack2" or _attack_anim == "up_attack": dir = Vector2(facing * 0.4, -1.0)
		var col: Color = tr[5] if not tr.is_empty() else Color(1.0, 0.5, 0.35)
		Fx.sparks(tp, dir, col.lightened(0.3), 10 if heavy else 6, 220.0 if heavy else 160.0)
		if _attack_anim == "riposte":
			Fx.flash(Color(1, 0.5, 0.35, 0.25), 0.12)
		Audio.sfx("impact", 0.12, -8.0 if not heavy else -4.0)
	if a.has("shake"):
		Fx.shake(a.shake, 0.18)
	Game.haptic(18)

func _st_attack(delta: float, on_floor: bool) -> void:
	var a: Dictionary = ATTACKS[_attack_anim]
	_apply_gravity(delta, 0.7 if _attack_anim == "air_attack" else 1.0)
	if on_floor:
		velocity.x = move_toward(velocity.x, 0, DECEL * 0.6 * delta)
	else:
		_horizontal(delta, 0.8)
	if _pressed("attack"):
		_attack_queued = true
	if _pressed("dodge") and _state_t > a.off:
		_set_state(S.NORMAL)
		if on_floor: _start_dodge()
		elif Game.has_ability("echo_step") and _air_dash_ready: _start_dash()
		return
	if _pressed("jump") and _state_t > a.off and on_floor:
		_set_state(S.NORMAL)
		_jump(JUMP_V)
		return
	if _state_t >= a.t:
		if _attack_anim == "attack1" and _held("attack") and on_floor and not _attack_queued:
			_set_state(S.CHARGE)
			_charge_t = a.t
			_play("charge")
			return
		_combo_window = 0.32 if _attack_anim.begins_with("attack") else 0.0
		_set_state(S.NORMAL)
		if _attack_queued:
			_start_attack(is_on_floor())

func _st_charge(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0, DECEL * delta)
	_charge_t += delta
	if int(_charge_t * 10) % 3 == 0:
		Fx.burst(global_position + Vector2(-facing * 6, -20), Color(0.93, 0.82, 0.48), 1, 20, 0.3, -40, 180)
	if _charge_t > 0.5 and not sprite.get_meta("charged", false):
		sprite.set_meta("charged", true)
		Audio.sfx("telegraph", 0.0, -8.0)
		Fx.spawn("hit_gold", global_position + Vector2(-facing * 5, -22), false, 0, 0.7, true)
	if not _held("attack"):
		sprite.set_meta("charged", false)
		if _charge_t >= 0.5:
			_do_attack("heavy")
			_set_state(S.HEAVY)
		else:
			_set_state(S.NORMAL)
	elif _pressed("dodge"):
		sprite.set_meta("charged", false)
		_set_state(S.NORMAL)
		_start_dodge()

func _st_locked_move(delta: float, _x: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0, DECEL * 0.5 * delta)
	if state == S.HEAVY or state == S.RIPOSTE:
		var a: Dictionary = ATTACKS[_attack_anim]
		if _state_t >= a.t:
			_set_state(S.NORMAL)
	elif state == S.CAST:
		if not _cast_done and _state_t > 0.12:
			_cast_done = true
			_fire_wave()
		if _state_t > 0.36:
			_set_state(S.NORMAL)
	elif state == S.KNEEL:
		if _state_t > 0.9 and not control_locked:
			_set_state(S.NORMAL)

func _start_plunge() -> void:
	_plunging = true
	_set_state(S.ATTACK)
	_attack_anim = "air_attack"
	_play("down_attack", true)
	velocity = Vector2(0, 330)
	Audio.sfx("swing3")
	_plunge_box = Hitbox.make("player", Vector2(0, 2), Vector2(18, 18), {"damage": 2, "knockback": Vector2(0, 80), "source": self, "kind": "plunge"}, 0, facing)
	add_child(_plunge_box)
	_plunge_box.hit_landed.connect(func(t, r):
		if r == "hit" or r == "blocked":
			velocity.y = -250.0
			_air_dash_ready = true
			_double_ready = true
			if t.is_in_group("enemy"):
				gain_resonance(0.22)
			Fx.hitstop(0.05)
			_end_plunge())
	# the plunge lasts until landing or a bounce
	set_meta("plunge", true)

func _end_plunge() -> void:
	_plunging = false
	if is_instance_valid(_plunge_box):
		_plunge_box.queue_free()
	_plunge_box = null
	if state == S.ATTACK:
		_set_state(S.NORMAL)

# ---------------------------------------------------------------- defence
func _start_dodge() -> void:
	_face_input()
	_dodge_dir = facing
	_set_state(S.DODGE)
	_play("dodge", true)
	Audio.sfx("dodge")
	_invuln = max(_invuln, 0.0)

func _st_dodge(delta: float) -> void:
	var t := _state_t / DODGE_T
	velocity.x = _dodge_dir * DODGE_V * (1.0 - t * 0.55)
	_apply_gravity(delta)
	if int(_state_t * 60) % 4 == 0:
		Fx.afterimage(sprite, Color(0.5, 0.85, 0.95, 0.35), 0.2)
	if _state_t >= DODGE_T:
		_set_state(S.NORMAL)
		if _pressed("attack") or _held("attack"):
			_start_attack(is_on_floor())

func is_invulnerable() -> bool:
	# 4.1: never hurt while a cinematic holds the controls (he cannot defend himself)
	if Game.world and is_instance_valid(Game.world) and Game.world.cutscene and Game.world.cutscene.running:
		return true
	return _invuln > 0 or (state == S.DODGE and _state_t > 0.03 and _state_t < 0.3) or (state == S.DASH) or dead

func _start_dash() -> void:
	_face_input()
	_air_dash_ready = false
	_dodge_dir = facing
	_set_state(S.DASH)
	_play("dash", true)
	Audio.sfx("dash")
	Fx.spawn("parry_ring", global_position + Vector2(-facing * 6, -14), false, 0, 0.8, true)

func _st_dash(_delta: float) -> void:
	velocity = Vector2(_dodge_dir * DASH_V, 0)
	if int(_state_t * 60) % 3 == 0:
		Fx.afterimage(sprite, Color(0.53, 0.93, 0.9, 0.5), 0.25)
	if _state_t >= DASH_T:
		velocity.x *= 0.55
		_set_state(S.NORMAL)

func _start_parry() -> void:
	_face_input()
	_set_state(S.PARRY)
	_parry_active = PARRY_WINDOW
	_play("parry", true)
	sprite.stop()
	sprite.frame = 0
	Audio.sfx("swing1", 0.1, -8.0)

func _st_parry(delta: float, _on_floor: bool) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0, DECEL * delta)
	if _state_t > 0.42:
		_set_state(S.NORMAL)

func _parry_success(info: Dictionary) -> void:
	_parry_active = 0
	_riposte_window = 0.7
	_invuln = 0.35
	_play("parry", true)
	sprite.frame = 1
	sprite.play()
	Audio.sfx("parry", 0.03)
	Fx.spawn("parry_ring", global_position + Vector2(facing * 8, -18), false, 0, 1.0, true)
	Fx.spawn("hit_gold", global_position + Vector2(facing * 10, -18), false, 0, 1.0, true)
	Fx.hitstop(0.14)
	Fx.flash(Color(1, 0.95, 0.75, 0.35), 0.15)
	Fx.shake(2.0, 0.12)
	Game.haptic(40)
	gain_resonance(1.0)
	var src = info.get("source")
	if src and is_instance_valid(src) and src.has_method("on_parried"):
		src.on_parried(self)
	if hud_ref():
		hud_ref().parry_prompt()

# ---------------------------------------------------------------- damage
func take_hit(info: Dictionary) -> String:
	if dead:
		return "ignored"
	if _parry_active > 0 and info.get("parryable", true):
		_parry_success(info)
		return "parried"
	if is_invulnerable():
		return "ignored"
	var dmg: int = int(info.get("damage", 1))
	hp -= dmg
	_hurt_flash = 0.15
	Audio.sfx("hurt")
	Fx.shake(3.5, 0.2)
	Fx.hitstop(0.08)
	Fx.spawn("hit", global_position + Vector2(0, -16))
	Fx.flash(Color(0.7, 0.1, 0.1, 0.25), 0.2)
	Game.haptic(60)
	_end_plunge()
	if hp <= 0:
		hp = 0
		_die()
	else:
		_invuln = IFRAMES
		var kb: Vector2 = info.get("knockback", Vector2(120, -120))
		var dir: float = sign(global_position.x - float(info.get("position", global_position - Vector2(facing, 0)).x))
		if dir == 0: dir = -facing
		velocity = Vector2(dir * max(abs(kb.x), 120.0), -150)
		_set_state(S.HURT)
		_play("hurt", true)
	if hud_ref():
		hud_ref().refresh()
	return "hit"

func take_hazard_damage() -> void:
	if dead or (Game.world and is_instance_valid(Game.world) and Game.world.cutscene and Game.world.cutscene.running):
		return
	hp -= 1
	Audio.sfx("hurt")
	Fx.flash(Color(0.7, 0.1, 0.1, 0.3), 0.25)
	if hp <= 0:
		hp = 0
		_die()
	else:
		_invuln = 1.0
	if hud_ref():
		hud_ref().refresh()

func hazard_hit() -> void:
	if Game.world and not dead:
		Game.world.hazard_respawn()

func _st_hurt(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0, 500 * delta)
	if _pressed("attack"):
		_attack_queued = true
	if _state_t > 0.28:
		_set_state(S.NORMAL)
		if _attack_queued:
			_attack_queued = false
			_start_attack(is_on_floor())

func _die() -> void:
	dead = true
	_set_state(S.DEAD)
	_play("death", true)
	velocity.x = 0
	Audio.sfx("death")
	Engine.time_scale = 0.5
	get_tree().create_timer(0.6, true, false, true).timeout.connect(func(): Engine.time_scale = 1.0)
	if Game.world:
		Game.world.on_player_died()

# ---------------------------------------------------------------- resources & abilities
func gain_resonance(v: float) -> void:
	resonance = min(float(Game.state.res_max), resonance + v)
	if hud_ref():
		hud_ref().refresh()

func _start_heal() -> void:
	if flasks <= 0 or hp >= Game.state.hp_max or not is_on_floor():
		Audio.sfx("ui_back", 0.0, -8.0)
		return
	_set_state(S.HEAL)
	_heal_done = false
	_play("heal", true)
	Audio.sfx("heal")

func _st_heal(delta: float) -> void:
	_apply_gravity(delta)
	velocity.x = move_toward(velocity.x, 0, DECEL * delta)
	if _state_t > 0.55 and not _heal_done:
		_heal_done = true
		flasks -= 1
		hp = min(Game.state.hp_max, hp + 3)
		Fx.burst(global_position + Vector2(0, -16), Color(0.93, 0.82, 0.48), 14, 40, 0.8, -60)
		if hud_ref():
			hud_ref().refresh()
	if _state_t > 0.75:
		_set_state(S.NORMAL)

func _start_cast() -> void:
	if not Game.has_ability("toll_strike"):
		return
	if resonance < 1.0:
		Audio.sfx("ui_back", 0.0, -6.0)
		if hud_ref():
			hud_ref().flash_resonance()
		return
	resonance -= 1.0
	_cast_done = false
	_set_state(S.CAST)
	_play("cast", true)
	Audio.sfx("wave")
	if hud_ref():
		hud_ref().refresh()

func _fire_wave() -> void:
	var p := Projectile.new()
	p.team = "player"
	p.anim = "wave"
	p.velocity = Vector2(facing * 230, 0)
	p.life = 0.9
	p.damage = 4
	p.pierce = true
	p.size = Vector2(16, 26)
	p.is_wave = true
	p.global_position = global_position + Vector2(facing * 20, -16)
	p.flip = facing < 0
	Game.world.entities.add_child(p)
	Fx.shake(1.5, 0.1)

func kneel() -> void:
	_set_state(S.KNEEL)
	velocity.x = 0
	_play("kneel", true)

func rest() -> void:
	_set_state(S.KNEEL)
	velocity.x = 0
	_play("rest" if sprite.sprite_frames.has_animation("rest") else "kneel", true)

func stand() -> void:
	if state == S.KNEEL:
		_set_state(S.NORMAL)
		_play("idle")

func force_anim(a: String) -> void:
	_play(a, true)

# ---------------------------------------------------------------- interaction
func _update_interact() -> void:
	var best: Node = null
	var bd := 9999.0
	if state == S.NORMAL and not control_locked:
		for n in get_tree().get_nodes_in_group("interactable"):
			if not n.has_method("can_interact") or not n.can_interact():
				continue
			var d: float = (n.global_position - global_position).length()
			if d < float(n.get("interact_range")) and d < bd:
				bd = d
				best = n
	if best != _interact_target:
		_interact_target = best
		if hud_ref():
			hud_ref().set_interact(best)

# ---------------------------------------------------------------- animation events
func _on_anim_finished() -> void:
	if state == S.NORMAL and sprite.animation == "land":
		_play("idle")

func _on_frame() -> void:
	if sprite.animation == "run" and sprite.frame % 4 == 1 and is_on_floor():
		Audio.sfx("step", 0.15, -14.0)
