extends Node2D
class_name Pickup
## Memories of Eda, relics, Heartstrings and Tuning Pins.

const Story = preload("res://scripts/data/story.gd")
var kind := "memory"
var item_id := ""
var sprite: AnimatedSprite2D
var _t := 0.0
var _taken := false
var _beam: Sprite2D
var _motes: CPUParticles2D
var _near := false

func _ready() -> void:
	var anim: String = {"memory": "memory", "relic": "relic", "heart": "heartstring", "pin": "tuningpin"}[kind]
	sprite = Sprites.make("props16", anim)
	sprite.position.y = -4
	add_child(sprite)
	var light := "light_warm" if kind == "memory" else ("light_red" if kind == "heart" else "light_cool")
	add_child(RoomBuilder.make_light(light, Vector2(0, -12), 0.7, 0.5))
	if kind == "memory":
		# a tall, faint column of light: memories can be spotted from across the room
		_beam = Sprite2D.new()
		_beam.texture = RoomBuilder.light_texture("light_warm")
		_beam.scale = Vector2(0.35, 3.2)
		_beam.position = Vector2(0, -60)
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_beam.material = m
		_beam.modulate.a = 0.35
		_beam.z_index = -1
		add_child(_beam)
		_motes = CPUParticles2D.new()
		_motes.amount = 8
		_motes.lifetime = 2.0
		_motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_motes.emission_rect_extents = Vector2(6, 2)
		_motes.direction = Vector2.UP
		_motes.spread = 15
		_motes.gravity = Vector2.ZERO
		_motes.initial_velocity_min = 8
		_motes.initial_velocity_max = 18
		_motes.color = Color(1, 0.85, 0.45, 0.8)
		_motes.position = Vector2(0, -4)
		add_child(_motes)

func _physics_process(delta: float) -> void:
	_t += delta
	sprite.position.y = -4 + sin(_t * 2.5) * 2.0
	if _taken or Game.world == null:
		return
	var p: Player = Game.world.player
	if p.dead:
		return
	var dist: float = p.global_position.distance_to(global_position)
	if kind == "memory":
		var near := dist < 70
		if near and not _near:
			Audio.sfx("blip", 0.0, -6.0)
			Audio.sfx("ui_move", 0.0, -10.0)
		_near = near
		var k: float = clamp(1.0 - dist / 140.0, 0.0, 1.0)
		_beam.modulate.a = 0.3 + 0.35 * k + 0.08 * sin(_t * 4.0)
		sprite.scale = Vector2.ONE * (1.0 + 0.35 * k)
		if near:
			Game.world.hud.hint("A memory of Eda — walk into the light to remember", 0.5)
		_motes.amount = 8
	if (p.global_position + Vector2(0, -12)).distance_to(global_position + Vector2(0, -10)) < 16:
		_collect(p)

func _collect(p: Player) -> void:
	_taken = true
	Audio.sfx("pickup")
	Fx.burst(global_position + Vector2(0, -10), Color(0.95, 0.85, 0.5), 18, 60, 0.8, -30)
	visible = false
	match kind:
		"memory":
			Game.state.memories.append(item_id)
			Game.world.player.velocity = Vector2.ZERO
			await Game.world.cutscene.memory_vision(item_id)
			if is_instance_valid(Game.world):
				Game.world.hud.toast(tr("Memory kept (%d/8) — see Pause > Memories") % Game.memory_count(), 4.0)
				Game.world.hud.refresh_objective(true)
		"relic":
			Game.state.relics.append(item_id)
			var r: Dictionary = Story.RELICS.get(item_id, {"name": "?", "text": ""})
			Game.world.hud.toast(tr("Relic found: %s") % tr(r.name), 3.0)
		"heart":
			Game.state.items.append(item_id)
			Game.state.hp_max += 1
			p.hp = Game.state.hp_max
			Game.world.hud.toast("Heartstring — your life grows by one note.", 3.5)
		"pin":
			Game.state.items.append(item_id)
			Game.state.res_max += 1
			Game.world.hud.toast("Tuning Pin — you can hold more Resonance.", 3.5)
	Game.world.hud.refresh()
	if kind != "memory":
		Game.world.autosave()
	queue_free()
