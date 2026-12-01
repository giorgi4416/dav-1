extends StaticBody2D
class_name SealDoor
## The Seal of the Last Bell, beneath the Crypt of Names. It opens for one who carries four Verses.

var interact_range := 40.0
var sprite: AnimatedSprite2D
var _open := false

func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(40, 96)
	cs.shape = sh
	cs.position = Vector2(0, -48)
	add_child(cs)
	sprite = Sprites.make("seal")
	sprite.z_index = -1
	add_child(sprite)
	_open = Game.is_opened("seal")
	if _open:
		collision_layer = 0
		sprite.play("open")
		sprite.frame = 5
		sprite.pause()
	else:
		sprite.play("state")
		sprite.pause()
		sprite.frame = clamp(int(Game.state.verses), 0, 4)
	add_child(RoomBuilder.make_light("light_pale", Vector2(0, -50), 1.6, 0.35))

func can_interact() -> bool:
	return not _open

func prompt() -> String:
	return "Examine"

func interact(player) -> void:
	var v := int(Game.state.verses)
	if v < 4:
		await Game.world.cutscene.talk([["", "A seal of black bronze. Four empty sockets, shaped like notes of a hymn."],
			["", tr("Verses of the Bell: %d of 4.") % v], ["ilyan", "Something is singing behind it."]], self)
		return
	_open = true
	Game.mark_opened("seal")
	player.control_locked = true
	await Game.world.cutscene.talk([["", "The four Verses rise from Ilyan's blade and settle into the seal."]], self)
	Audio.sfx("door")
	Fx.shake(3, 1.2)
	sprite.play("open")
	await sprite.animation_finished
	collision_layer = 0
	Game.world.autosave()
	player.control_locked = false
