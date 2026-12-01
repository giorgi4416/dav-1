extends Area2D
class_name Hazard
## Spikes / black water: damages the player and returns them to the last safe ground.

var rect := Rect2()

func _ready() -> void:
	collision_layer = 1 << 7
	collision_mask = 1 << 1
	monitorable = false
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = rect.size
	cs.shape = sh
	cs.position = rect.get_center()
	add_child(cs)
	body_entered.connect(_on_body)

func _on_body(b: Node) -> void:
	if b.has_method("hazard_hit"):
		b.hazard_hit()
