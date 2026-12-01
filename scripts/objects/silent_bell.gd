extends Node2D
class_name SilentBell
## A bell that has forgotten how to ring. A Toll Strike wakes it and opens this room's resonance gates.

var group := ""
var sprite: AnimatedSprite2D
var rung := false

func _ready() -> void:
	sprite = Sprites.make("props32", "bell_idle")
	add_child(sprite)
	var hb := Area2D.new()
	hb.collision_layer = 1 << 4
	hb.collision_mask = 0
	hb.monitoring = false
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(20, 30)
	cs.shape = sh
	cs.position = Vector2(0, -22)
	hb.add_child(cs)
	add_child(hb)
	rung = Game.is_opened("gate_" + group)
	if rung:
		sprite.modulate = Color(1.1, 1.0, 0.8)

func take_hit(info: Dictionary) -> String:
	if info.get("kind", "") == "wave":
		sprite.play("bell_ring")
		Audio.sfx("toll")
		Fx.shake(2.5, 0.3)
		Fx.spawn("parry_ring", global_position + Vector2(0, -24), false, 0, 2.0, true)
		if not rung:
			rung = true
			Game.world.hud.toast("A gate answers the bell.", 2.5)
			Game.world.open_gates(group)
			Game.world.autosave()
		get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(sprite): sprite.play("bell_idle"))
		return "hit"
	# ordinary blades make only a dull clank
	Audio.sfx("hit", 0.2, -10.0)
	if not Game.has_ability("toll_strike"):
		Game.world.hud.toast("The bell is silent. A blade cannot wake it.", 2.0)
	else:
		Game.world.hud.toast("It needs a Toll Strike (SPECIAL).", 2.0)
	return "blocked"
