extends Area2D
class_name Projectile
## Generic projectile. Enemy shots can be parried, which reflects them back with double damage.

var team := "enemy"
var anim := "wax"
var velocity := Vector2.ZERO
var gravity_y := 0.0
var life := 3.0
var damage := 1
var pierce := false
var parryable := true
var size := Vector2(8, 8)
var is_wave := false
var flip := false
var hits_walls := true
var _hit := {}
var _sprite: AnimatedSprite2D
var _t := 0.0

func _ready() -> void:
	z_index = 6
	monitorable = false
	_apply_team()
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	add_child(cs)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = Sprites.frames("fx")
	_sprite.play(anim)
	_sprite.flip_h = flip
	if is_wave or anim in ["light", "glass", "note"]:
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_sprite.material = m
	add_child(_sprite)
	area_entered.connect(_on_area)
	body_entered.connect(_on_body)

func _apply_team() -> void:
	if team == "player":
		collision_layer = 1 << 5
		collision_mask = (1 << 4) | (1 if hits_walls else 0)
	else:
		collision_layer = 1 << 6
		collision_mask = (1 << 3) | (1 if hits_walls else 0)

func _physics_process(delta: float) -> void:
	_t += delta
	velocity.y += gravity_y * delta
	position += velocity * delta
	if not is_wave and anim != "wax":
		_sprite.rotation = velocity.angle()
	elif anim == "wax":
		_sprite.rotation = velocity.angle()
	if _t >= life:
		_pop()

func _on_body(_b: Node) -> void:
	if not hits_walls:
		return
	if is_wave:
		Fx.spawn("parry_ring", global_position, false, 0, 0.8, true)
	_pop()

func _on_area(a: Area2D) -> void:
	var target := a.get_parent()
	if target == null or _hit.has(target) or not target.has_method("take_hit"):
		return
	_hit[target] = true
	var info := {"damage": damage, "knockback": Vector2(sign(velocity.x) * 120, -80), "parryable": parryable,
		"source": self, "kind": "wave" if is_wave else "projectile", "position": global_position, "heavy": is_wave}
	var r = target.take_hit(info)
	if r == "parried":
		return  # on_parried handles the reflection
	if r == "hit" and team == "player" and target.is_in_group("enemy"):
		Fx.hitstop(0.04)
	if not pierce or r == "blocked":
		_pop()

func on_parried(_by) -> void:
	# reflect back toward where it came from, now dangerous to enemies
	team = "player"
	_apply_team()
	velocity = -velocity * 1.4
	gravity_y = 0.0
	damage *= 3
	life = _t + 1.5
	_hit.clear()
	_sprite.modulate = Color(1.0, 0.9, 0.6)

func _pop() -> void:
	if is_queued_for_deletion():
		return
	Fx.spawn("hit" if team == "enemy" else "hit_gold", global_position, false, 0, 0.5, true)
	queue_free()
