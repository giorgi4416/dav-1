extends Node2D
class_name Vigil
## Checkpoint. Opens a small Vigil menu; REST restores life and music-box charges, saves,
## sets the respawn point and returns the dead to their places. The rest sequence is owned by
## the World (which outlives the room reload), so the Vigil being rebuilt can never strand the player.

var interact_range := 30.0
var sprite: AnimatedSprite2D
var light: Sprite2D

func _ready() -> void:
	add_to_group("interactable")
	var lit := Game.is_opened("vigil_" + Game.world.room_id)
	sprite = Sprites.make("props32", "vigil_on" if lit else "vigil_off")
	add_child(sprite)
	light = RoomBuilder.make_light("light_warm", Vector2(0, -26), 1.3, 0.6 if lit else 0.15)
	add_child(light)

func can_interact() -> bool:
	return not Game.world.resting

func prompt() -> String:
	return "Vigil"

func interact(player) -> void:
	var w = Game.world
	if w.resting or w.dialogue.visible:
		return
	player.velocity.x = 0
	var first := not Game.is_opened("vigil_" + w.room_id)
	if first:
		_kindle()
	var idx: int = await w.dialogue.choose(["", "A Vigil candle. Its flame does not move in the wind."],
		[{"text": "Rest  (heal & save)"}, {"text": "Leave"}])
	if idx == 0 and is_instance_valid(w):
		w.rest_at_vigil()

func _kindle() -> void:
	Game.mark_opened("vigil_" + Game.world.room_id)
	sprite.play("vigil_on")
	create_tween().tween_property(light, "modulate:a", 0.6, 0.6)
	Audio.sfx("checkpoint")
	Fx.burst(global_position + Vector2(0, -26), Color(1, 0.8, 0.4), 20, 50, 1.0, -50)
	Game.world.hud.toast("Vigil kindled — your respawn point", 2.5)
