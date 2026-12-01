extends Area2D
class_name Hitbox
## Short-lived damage area. Team "player" hits enemy hurtboxes; team "enemy" hits the player.
## info: {damage, knockback(Vector2 for facing right), parryable, heavy, source, kind}

signal hit_landed(target, result)

var team := "player"
var info := {}
var life := 0.1
var facing := 1
var _hit := {}

static func make(team_: String, center: Vector2, size: Vector2, info_: Dictionary, life_: float, facing_ := 1) -> Hitbox:
	var h := Hitbox.new()
	h.team = team_
	h.info = info_
	h.life = life_
	h.facing = facing_
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = size
	cs.shape = sh
	cs.position = Vector2(center.x * facing_, center.y)
	h.add_child(cs)
	return h

func _ready() -> void:
	monitorable = false
	if team == "player":
		collision_layer = 1 << 5
		collision_mask = 1 << 4
	else:
		collision_layer = 1 << 6
		collision_mask = 1 << 3
	area_entered.connect(_on_area)
	if life > 0:
		get_tree().create_timer(life, false).timeout.connect(queue_free)

func _on_area(a: Area2D) -> void:
	var target := a.get_parent()
	if target == null or _hit.has(target) or target == info.get("source"):
		return
	if not target.has_method("take_hit"):
		return
	_hit[target] = true
	var i := info.duplicate()
	var kb: Vector2 = i.get("knockback", Vector2(120, -60))
	i.knockback = Vector2(kb.x * facing, kb.y)
	i.dir = facing
	i.position = global_position
	var r = target.take_hit(i)
	hit_landed.emit(target, r)
