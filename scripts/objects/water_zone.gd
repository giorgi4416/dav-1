extends Area2D
class_name WaterZone
## Shallow/deep water: the pilgrim wades and swims slowly, gravity is softened.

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
	body_entered.connect(func(b): if b.has_method("set_water"): b.set_water(1))
	body_exited.connect(func(b): if b.has_method("set_water"): b.set_water(-1))
