extends Node2D
class_name GreatBell
## The great bell of St. Ulme. It will not sound for a blade — only for a remembered song.
## Region I's central progression beat: find the first memory of Eda, return, hum, and the
## bell opens the way to the Belfry.

var group := ""
var interact_range := 44.0
var sprite: AnimatedSprite2D
var glow: Sprite2D
var rung := false
var _t := 0.0

func _ready() -> void:
	add_to_group("interactable")
	z_index = -1
	rung = Game.is_opened("gate_" + group)
	sprite = Sprites.make("props48", "great_bell_awake" if rung else "great_bell_idle")
	add_child(sprite)
	add_child(RoomBuilder.make_shadow(Vector2.ZERO, 44))
	glow = RoomBuilder.make_light("light_warm", Vector2(0, -34), 2.2, 0.35 if rung else 0.0)
	add_child(glow)

func _process(delta: float) -> void:
	_t += delta
	# once the song is known, the bell faintly answers when the pilgrim comes near
	if not rung and Game.has_item("mem_lullaby") and Game.world:
		var d: float = Game.world.player.global_position.distance_to(global_position)
		glow.modulate.a = clamp(1.0 - d / 160.0, 0.0, 1.0) * (0.25 + 0.1 * sin(_t * 3.0))

func can_interact() -> bool:
	return not Game.world.cutscene.running

func prompt() -> String:
	return "Ring" if not rung else "Bell"

func interact(player) -> void:
	var w = Game.world
	if rung:
		Audio.sfx("toll", 0.05, -12.0)
		await w.cutscene.talk([["", "The great bell hums, long after it was struck."]], self)
		return
	if not Game.has_item("mem_lullaby"):
		Audio.sfx("hit", 0.1, -6.0)
		Fx.shake(1.0, 0.15)
		Game.set_flag("bell_hint")
		await w.cutscene.talk([["ilyan", "A bell this size... and not a sound."],
			["", "It will not ring for a blade. It answers only to a song someone still remembers."],
			["", "You remember only a fragment. Find a memory of Eda — it glows gold, back on the road through the Parish Square."]], self)
		w.hud.refresh_objective(true)
		return
	await w.cutscene.ring_great_bell(self)

func awaken() -> void:
	rung = true
	sprite.play("great_bell_ring")
	sprite.animation_finished.connect(func(): if is_instance_valid(sprite): sprite.play("great_bell_awake"), CONNECT_ONE_SHOT)
	create_tween().tween_property(glow, "modulate:a", 0.4, 1.0)
