extends Node2D
class_name Npc
## A survivor of Orvela. Dialogue advances with the story (see data/story.gd NPCS).

const Story = preload("res://scripts/data/story.gd")
var npc_id := "maud"
var interact_range := 30.0
var sprite: AnimatedSprite2D
var _bob := 0.0

func _ready() -> void:
	add_to_group("interactable")
	sprite = Sprites.make("npcs", npc_id)
	add_child(sprite)
	if npc_id == "maud":
		add_child(RoomBuilder.make_light("light_warm", Vector2(7, -42), 0.9, 0.5))
	elif npc_id == "osk":
		add_child(RoomBuilder.make_light("light_cool", Vector2(0, -38), 0.7, 0.4))

func _process(_d: float) -> void:
	var p = Game.world.player if Game.world else null
	if p:
		sprite.flip_h = p.global_position.x < global_position.x

func can_interact() -> bool:
	return true

func prompt() -> String:
	return "Speak"

func interact(player) -> void:
	var data: Dictionary = Story.NPCS.get(npc_id, {})
	for e in data.get("entries", []):
		if _cond(e.get("if", "always")):
			if e.has("set"):
				Game.set_flag(e.set)
			player.velocity.x = 0
			await Game.world.cutscene.talk(e.lines, self)
			return

func _cond(c: String) -> bool:
	if c == "always":
		return true
	var p := c.split(":")
	match p[0]:
		"flag": return Game.flag(p[1])
		"boss": return Game.boss_defeated(p[1])
		"has": return Game.has_item(p[1])
		"ability": return Game.has_ability(p[1])
	if c.begins_with("mem>="):
		return Game.memory_count() >= int(c.substr(5))
	return false
