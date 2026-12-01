extends Node2D
class_name Pickup
## Memories of Eda, relics, Heartstrings and Tuning Pins.

const Story = preload("res://scripts/data/story.gd")
var kind := "memory"
var item_id := ""
var sprite: AnimatedSprite2D
var _t := 0.0
var _taken := false

func _ready() -> void:
	var anim: String = {"memory": "memory", "relic": "relic", "heart": "heartstring", "pin": "tuningpin"}[kind]
	sprite = Sprites.make("props16", anim)
	sprite.position.y = -4
	add_child(sprite)
	var light := "light_warm" if kind == "memory" else ("light_red" if kind == "heart" else "light_cool")
	add_child(RoomBuilder.make_light(light, Vector2(0, -12), 0.7, 0.5))

func _physics_process(delta: float) -> void:
	_t += delta
	sprite.position.y = -4 + sin(_t * 2.5) * 2.0
	if _taken or Game.world == null:
		return
	var p: Player = Game.world.player
	if p.dead:
		return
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
			await Game.world.cutscene.memory_vision(item_id)
		"relic":
			Game.state.relics.append(item_id)
			var r: Dictionary = Story.RELICS.get(item_id, {"name": "?", "text": ""})
			Game.world.hud.toast("Relic found: " + r.name, 3.0)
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
