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
	# A Vigil inside a guardian's arena lights itself the moment the pilgrim enters, so a death in the
	# fight always returns him right here — never rooms away.
	var mus: String = Game.world.room.music
	if (mus == "boss" or mus == "final") and Game.state.get("vigil_room", "") != Game.world.room_id:
		_kindle.call_deferred()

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
	if first or Game.state.get("vigil_room", "") != w.room_id:
		_kindle()
	var idx: int = await w.dialogue.choose(["", "A Vigil candle. Its flame does not move in the wind."],
		[{"text": "Rest  (heal & save)"}, {"text": "Leave"}])
	if idx == 0 and is_instance_valid(w):
		w.rest_at_vigil()

func _kindle() -> void:
	## Kindling activates the Vigil permanently: it becomes the respawn point and is saved at once.
	var w = Game.world
	Game.mark_opened("vigil_" + w.room_id)
	Game.state.vigil_room = w.room_id
	Game.state.spawn = "vigil"
	sprite.play("vigil_on")
	create_tween().tween_property(light, "modulate:a", 0.6, 0.6)
	Audio.sfx("checkpoint")
	Game.haptic(40)
	Fx.burst(global_position + Vector2(0, -26), Color(1, 0.8, 0.4), 28, 60, 1.2, -50)
	Fx.spawn("parry_ring", global_position + Vector2(0, -26), false, 0, 2.5, true)
	Fx.spawn("parry_ring", global_position + Vector2(0, -26), false, 0, 4.0, true)
	Fx.flash(Color(1, 0.85, 0.55, 0.25), 0.5)
	w.autosave()
	w.hud.save_indicator()
	w.hud.toast("Vigil kindled — you will return here", 3.0)
