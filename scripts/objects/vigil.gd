extends Node2D
class_name Vigil
## Checkpoint. Opens a small Vigil menu; REST restores life and music-box charges, saves,
## sets the respawn point and returns the dead to their places. The rest sequence is owned by
## the World (which outlives the room reload), so the Vigil being rebuilt can never strand the player.

var interact_range := 30.0
var sprite: AnimatedSprite2D
var light: Sprite2D

var halo: Sprite2D
var motes: CPUParticles2D
var _t := 0.0

## 4.0 shrine: a gothic reliquary with a small bell in its niche. DORMANT = cold, grey stone and a blue
## ember; LIT = candle flame, warm light, orbiting motes; the CURRENT respawn Vigil also breathes a halo.
func _ready() -> void:
	add_to_group("interactable")
	var lit := Game.is_opened("vigil_" + Game.world.room_id)
	sprite = Sprites.make("shrine", "lit" if lit else "dormant")
	add_child(sprite)
	if _headroom() < 4:
		sprite.scale = Vector2(0.75, 0.75)       # low ceilings: a smaller shrine, never clipping the stone
	light = RoomBuilder.make_light("light_warm", Vector2(0, -24) * sprite.scale.y, 1.5, 0.65 if lit else 0.0)
	add_child(light)
	var cold := RoomBuilder.make_light("light_pale", Vector2(0, -24) * sprite.scale.y, 0.7, 0.0 if lit else 0.22)
	cold.name = "Cold"
	add_child(cold)
	halo = RoomBuilder.make_light("light_warm", Vector2(0, -34) * sprite.scale.y, 2.6, 0.0)
	add_child(halo)
	motes = CPUParticles2D.new()
	motes.amount = 8
	motes.lifetime = 2.4
	motes.position = Vector2(0, -20) * sprite.scale.y
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(10, 4)
	motes.direction = Vector2(0, -1)
	motes.spread = 15
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 6
	motes.initial_velocity_max = 14
	motes.color = Color(1.0, 0.82, 0.45, 0.9)
	motes.emitting = lit
	add_child(motes)
	# A Vigil inside a guardian's arena lights itself the moment the pilgrim enters, so a death in the
	# fight always returns him right here — never rooms away.
	var mus: String = Game.world.room.music
	if (mus == "boss" or mus == "final") and Game.state.get("vigil_room", "") != Game.world.room_id:
		_kindle.call_deferred()

func _headroom() -> int:
	var w = Game.world
	var x := int(global_position.x / 16.0)
	var y := int((global_position.y - 1.0) / 16.0)
	var h := 0
	while y >= 0 and x >= 0 and x < w.room.rows[0].length() and not "#=".contains(w.room.rows[y][x]):
		h += 1
		y -= 1
	return h

func _process(delta: float) -> void:
	_t += delta
	var current: bool = Game.state.get("vigil_room", "") == Game.world.room_id and Game.is_opened("vigil_" + Game.world.room_id)
	halo.modulate.a = (0.14 + 0.07 * sin(_t * 2.0)) if current else 0.0
	if Game.is_opened("vigil_" + Game.world.room_id):
		light.modulate.a = 0.6 + 0.06 * sin(_t * 9.0) + randf() * 0.04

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
	sprite.play("kindle")
	sprite.animation_finished.connect(func(): if is_instance_valid(sprite): sprite.play("lit"), CONNECT_ONE_SHOT)
	create_tween().tween_property(light, "modulate:a", 0.6, 0.6)
	create_tween().tween_property(get_node("Cold"), "modulate:a", 0.0, 0.4)
	motes.emitting = true
	Audio.sfx("kindle")
	Game.haptic(40)
	Fx.burst(global_position + Vector2(0, -26), Color(1, 0.8, 0.4), 28, 60, 1.2, -50)
	Fx.spawn("parry_ring", global_position + Vector2(0, -26), false, 0, 2.5, true)
	Fx.spawn("parry_ring", global_position + Vector2(0, -26), false, 0, 4.0, true)
	Fx.flash(Color(1, 0.85, 0.55, 0.25), 0.5)
	w.autosave()
	w.hud.save_indicator()
	w.hud.toast("Vigil kindled — you will return here", 3.0)
