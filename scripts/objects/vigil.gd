extends Node2D
class_name Vigil
## Checkpoint. Kneel to restore health and music-box charges, save, and set the respawn point.

var interact_range := 26.0
var sprite: AnimatedSprite2D
var light: Sprite2D

func _ready() -> void:
	add_to_group("interactable")
	var lit := Game.is_opened("vigil_" + Game.world.room_id)
	sprite = Sprites.make("props32", "vigil_on" if lit else "vigil_off")
	add_child(sprite)
	light = RoomBuilder.make_light("light_warm", Vector2(0, -26), 1.3, 0.6 if lit else 0.0)
	add_child(light)

func can_interact() -> bool:
	return true

func prompt() -> String:
	return "Rest"

func interact(player) -> void:
	var first := not Game.is_opened("vigil_" + Game.world.room_id)
	Game.mark_opened("vigil_" + Game.world.room_id)
	player.kneel()
	player.control_locked = true
	sprite.play("vigil_on")
	create_tween().tween_property(light, "modulate:a", 0.6, 0.6)
	Audio.sfx("checkpoint")
	Fx.burst(global_position + Vector2(0, -26), Color(1, 0.8, 0.4), 20, 50, 1.0, -50)
	if first:
		Game.world.hud.toast("Vigil kindled", 2.0)
	await get_tree().create_timer(0.9).timeout
	await Game.world.rest_at_vigil(self)
	player.control_locked = false
	player.stand()
