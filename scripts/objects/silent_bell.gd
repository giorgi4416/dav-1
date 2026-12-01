extends Node2D
class_name SilentBell
## A bell that has forgotten how to ring. Struck by a Toll Strike (or rung through the interact
## button once Toll Strike is known) it opens this room's resonance gates. Before then, it explains
## exactly what is missing so the player is never left guessing.

var group := ""
var interact_range := 36.0
var sprite: AnimatedSprite2D
var rung := false

func _ready() -> void:
	add_to_group("interactable")
	sprite = Sprites.make("props32", "bell_idle")
	add_child(sprite)
	add_child(RoomBuilder.make_shadow(Vector2.ZERO, 26))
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
		sprite.modulate = Color(1.15, 1.05, 0.8)
		add_child(RoomBuilder.make_light("light_cool", Vector2(0, -24), 1.0, 0.3))

func can_interact() -> bool:
	return not Game.world.cutscene.running

func prompt() -> String:
	return "Bell"

func interact(player) -> void:
	var w = Game.world
	if not Game.has_ability("toll_strike"):
		Audio.sfx("hit", 0.2, -8.0)
		await w.cutscene.talk([["", "A Silent Bell. It has forgotten its own voice."],
			["", "Only a TOLL STRIKE can wake it — a power held by a guardian you have not yet faced."],
			["", "Remember this place. Return when the blade can sing."]], self)
		Game.set_flag("seen_silent_bell")
		return
	# the pilgrim performs the Toll Strike for free when ringing deliberately
	var dir: float = sign(global_position.x - player.global_position.x)
	if dir != 0:
		player.facing = int(dir)
		Sprites.flip_offset(player.sprite, "ilyan", dir < 0)
	player.force_anim("cast")
	Audio.sfx("wave")
	await get_tree().create_timer(0.25).timeout
	if is_instance_valid(self):
		take_hit({"kind": "wave"})

func take_hit(info: Dictionary) -> String:
	if info.get("kind", "") == "wave":
		sprite.play("bell_ring")
		Audio.sfx("toll")
		Fx.shake(2.5, 0.3)
		Fx.spawn("parry_ring", global_position + Vector2(0, -24), false, 0, 2.0, true)
		Fx.spawn("parry_ring", global_position + Vector2(0, -24), false, 0, 3.5, true)
		Game.haptic(30)
		if not rung:
			rung = true
			Game.world.hud.toast("The bell remembers. A gate answers it.", 3.0)
			Game.world.open_gates(group)
			Game.world.autosave()
			Game.world.hud.refresh_objective(true)
		get_tree().create_timer(1.0).timeout.connect(func(): if is_instance_valid(sprite): sprite.play("bell_idle"))
		return "hit"
	Audio.sfx("hit", 0.2, -10.0)
	if not get_meta("hinted", false):
		set_meta("hinted", true)
		Game.world.hud.toast("A blade cannot wake it. Tap the eye button to examine.", 2.5)
	return "blocked"
