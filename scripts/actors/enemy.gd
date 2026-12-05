extends CharacterBody2D
class_name Enemy
## Base for Orvela's hollowed creatures: health, hit reactions, stagger, parry stun,
## contact damage, telegraphs and death. Subclasses implement ai(delta).

const FLASH_SHADER = preload("res://assets/shaders/flash.gdshader")

var sprite_name := "parishioner"
var max_hp := 6
var hp := 6
var contact_damage := 1
var body_size := Vector2(12, 22)
var hurt_size := Vector2(14, 24)
var flying := false
var gravity := 900.0
var poise := 1           # hits needed before a light hit staggers (super armor > 1)
var knock_mult := 1.0
var facing := -1
var state := "idle"
var state_t := 0.0
var dead := false
var stun_t := 0.0
var sprite: AnimatedSprite2D
var player: Player
var home := Vector2.ZERO
var _mat: ShaderMaterial
var _flash := 0.0
var _flash_col := Color.WHITE
var _poise_hits := 0
var _contact_cd := 0.0
var hurtbox: Area2D
var contact_enabled := true
var sprite_faces_right := true

func setup() -> void:
	pass  # subclasses configure stats here

func _ready() -> void:
	setup()
	hp = max_hp
	home = position
	add_to_group("enemy")
	collision_layer = 1 << 2
	collision_mask = 0 if flying else (1 | (1 << 8))
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = body_size
	cs.shape = sh
	cs.position = Vector2(0, -body_size.y * 0.5)
	add_child(cs)
	sprite = Sprites.make(sprite_name)
	_mat = ShaderMaterial.new()
	_mat.shader = FLASH_SHADER
	sprite.material = _mat
	add_child(sprite)
	hurtbox = Area2D.new()
	hurtbox.collision_layer = 1 << 4
	hurtbox.collision_mask = 0
	hurtbox.monitoring = false
	var hcs := CollisionShape2D.new()
	var hsh := RectangleShape2D.new()
	hsh.size = hurt_size
	hcs.shape = hsh
	hcs.position = Vector2(0, -hurt_size.y * 0.5)
	hurtbox.add_child(hcs)
	add_child(hurtbox)
	player = Game.world.player if Game.world else null
	_face(facing)
	on_ready()

func on_ready() -> void:
	pass

func _face(f: int) -> void:
	facing = f
	var flip := (f < 0) if sprite_faces_right else (f > 0)
	Sprites.flip_offset(sprite, sprite_name, flip)

func play(anim: String, restart := false) -> void:
	if sprite.sprite_frames.has_animation(anim) and (sprite.animation != anim or restart):
		sprite.play(anim)

func set_state(s: String) -> void:
	state = s
	state_t = 0.0

func to_player() -> Vector2:
	if player == null:
		return Vector2(9999, 9999)
	return player.global_position - global_position

func player_dist() -> float:
	return to_player().length()

func face_player() -> void:
	var dx := to_player().x
	if abs(dx) > 2:
		_face(1 if dx > 0 else -1)

func _physics_process(delta: float) -> void:
	state_t += delta
	_contact_cd = max(0.0, _contact_cd - delta)
	if _flash > 0:
		_flash = max(0.0, _flash - delta * 9.0)
		_mat.set_shader_parameter("flash", _flash)
		_mat.set_shader_parameter("flash_color", _flash_col)
	if dead:
		if not flying:
			velocity.y += gravity * delta
			velocity.x = move_toward(velocity.x, 0, 400 * delta)
			move_and_slide()
		return
	if stun_t > 0:
		stun_t -= delta
		if not flying:
			velocity.y += gravity * delta
		velocity.x = move_toward(velocity.x, 0, 500 * delta)
		if flying:
			velocity.y = move_toward(velocity.y, 0, 400 * delta)
		move_and_slide()
		if stun_t <= 0:
			set_state("idle")
			sprite.modulate = Color.WHITE
		return
	if player and player.dead:
		velocity.x = move_toward(velocity.x, 0, 300 * delta)
		if not flying:
			velocity.y += gravity * delta
		move_and_slide()
		return
	ai(delta)
	if not flying:
		velocity.y = min(velocity.y + gravity * delta, 400)
	move_and_slide()
	_check_contact()

func ai(_delta: float) -> void:
	pass

func _check_contact() -> void:
	if not contact_enabled or contact_damage <= 0 or player == null or _contact_cd > 0:
		return
	var r := Rect2(global_position - Vector2(hurt_size.x * 0.4, hurt_size.y * 0.9), Vector2(hurt_size.x * 0.8, hurt_size.y * 0.85))
	var pr := Rect2(player.global_position - Vector2(4, 22), Vector2(8, 20))
	if r.intersects(pr):
		_contact_cd = 0.5
		player.take_hit({"damage": contact_damage, "knockback": Vector2(140, -100), "parryable": false, "source": self, "position": global_position})

# ---------------------------------------------------------------- combat helpers
func attack_box(center: Vector2, size: Vector2, dmg: int, life: float, parryable := true, kb := Vector2(150, -120)) -> Hitbox:
	var h := Hitbox.make("enemy", center, size, {"damage": dmg, "knockback": kb, "parryable": parryable, "source": self}, life, facing)
	add_child(h)
	return h

func shoot(anim: String, from: Vector2, vel: Vector2, dmg := 1, grav := 0.0, life := 3.0, parryable := true) -> Projectile:
	var p := Projectile.new()
	p.team = "enemy"
	p.anim = anim
	p.velocity = vel
	p.gravity_y = grav
	p.damage = dmg
	p.life = life
	p.parryable = parryable
	p.global_position = from
	Game.world.entities.add_child(p)
	return p

func telegraph(color := Color(1, 0.35, 0.25), sound := true) -> void:
	_flash = 0.7
	_flash_col = color
	if sound:
		Audio.sfx("telegraph", 0.05, -10.0)

## Returns "hit", "blocked" or "ignored".
func take_hit(info: Dictionary) -> String:
	if dead or not is_vulnerable():
		return "ignored"
	if blocks(info):
		_flash = 0.5
		_flash_col = Color(1, 0.9, 0.6)
		Fx.spawn("hit_gold", global_position + Vector2(facing * 10, -hurt_size.y * 0.6), false, 0, 1, true)
		return "blocked"
	var dmg: int = int(info.get("damage", 1))
	hp -= dmg
	_flash = 1.0
	_flash_col = Color.WHITE
	Audio.sfx("hit", 0.1)
	Audio.sfx("enemy_hurt", 0.15, -6.0)
	var hp_pos := global_position + Vector2(0, -hurt_size.y * 0.6)
	Fx.spawn("hit", hp_pos, randf() < 0.5, randf() * TAU)
	# 4.2: the body reacts: a squash punch and a small shove away from the blade, motes thrown the same way
	var away := 1.0
	var src = info.get("source")
	if src is Node2D and is_instance_valid(src):
		away = signf(global_position.x - (src as Node2D).global_position.x)
		if away == 0.0: away = 1.0
	Fx.burst(hp_pos, blood_color(), 7, 110, 0.4, 260, 50.0, Vector2(away, -0.6))
	if sprite:
		var heavy_hit: bool = info.get("heavy", false)
		var big := poise >= 999   # guardians only shudder; they do not get shoved
		var amp := 0.25 if big else 1.0
		sprite.scale = Vector2.ONE + (Vector2(-0.2, 0.14) if heavy_hit else Vector2(-0.12, 0.08)) * amp
		sprite.position.x = away * (3.0 if heavy_hit else 1.5) * amp
		var tw := create_tween()
		tw.tween_property(sprite, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sprite, "position:x", 0.0, 0.12)
	on_damaged(info)
	if hp <= 0:
		die(info)
		return "hit"
	_poise_hits += 1
	if _poise_hits >= poise or info.get("heavy", false):
		_poise_hits = 0
		var kb: Vector2 = info.get("knockback", Vector2.ZERO) * knock_mult
		velocity = Vector2(kb.x, kb.y if not flying else kb.y * 0.3)
		stagger(0.22 if not info.get("heavy", false) else 0.45)
	return "hit"

func blood_color() -> Color:
	return Color(0.92, 0.86, 0.7)  # wax/ash/memory motes rather than blood

func is_vulnerable() -> bool:
	return true

func blocks(_info: Dictionary) -> bool:
	return false

func on_damaged(_info: Dictionary) -> void:
	pass

func stagger(t: float) -> void:
	stun_t = t
	set_state("stagger")
	play("hurt", true)

func on_parried(_by) -> void:
	# a parried enemy is left open for a riposte
	stun_t = 1.1
	set_state("stagger")
	play("hurt", true)
	sprite.modulate = Color(1.2, 1.1, 0.7)
	velocity.x = -facing * 80

func die(_info: Dictionary) -> void:
	dead = true
	contact_enabled = false
	hurtbox.set_deferred("monitorable", false)
	collision_layer = 0
	play("death", true)
	Audio.sfx("break", 0.1, -6.0)
	Fx.burst(global_position + Vector2(0, -hurt_size.y * 0.5), Color(0.93, 0.82, 0.48), 16, 70, 0.9, -40)
	if player:
		player.gain_resonance(0.3)
	sprite.animation_finished.connect(func():
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.3)
		t.tween_callback(queue_free))

# ---------------------------------------------------------------- terrain probes
func ground_ahead(dist := 10.0) -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(facing * dist, -4)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0, 20), 1 | (1 << 8))
	return not space.intersect_ray(q).is_empty()

func wall_ahead(dist := 10.0) -> bool:
	var space := get_world_2d().direct_space_state
	var from := global_position + Vector2(0, -8)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(facing * dist, 0), 1)
	return not space.intersect_ray(q).is_empty()

func patrol(speed: float, delta: float) -> void:
	if wall_ahead() or not ground_ahead():
		_face(-facing)
	velocity.x = move_toward(velocity.x, facing * speed, 600 * delta)
