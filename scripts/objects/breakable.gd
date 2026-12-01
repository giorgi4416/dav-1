extends StaticBody2D
class_name Breakable
## Cracked masonry hiding secrets. Any strong blow (or three light ones) breaks it.

var tile := Vector2i.ZERO
var block_id := ""
var region := "parish"
var hp := 3
var _tiles: TileMapLayer

func _ready() -> void:
	collision_layer = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(16, 16)
	cs.shape = sh
	cs.position = Vector2(tile) * 16 + Vector2(8, 8)
	add_child(cs)
	_tiles = TileMapLayer.new()
	_tiles.tile_set = RoomBuilder.tileset(region)
	_tiles.set_cell(tile, 0, Vector2i(12, 1))
	add_child(_tiles)
	var hb := Area2D.new()
	hb.collision_layer = 1 << 4
	hb.collision_mask = 0
	hb.monitoring = false
	var hcs := CollisionShape2D.new()
	var hsh := RectangleShape2D.new()
	hsh.size = Vector2(18, 18)
	hcs.shape = hsh
	hcs.position = cs.position
	hb.add_child(hcs)
	add_child(hb)

func take_hit(info: Dictionary) -> String:
	hp -= 3 if info.get("heavy", false) else 1
	var c := Vector2(tile) * 16 + Vector2(8, 8)
	Fx.spawn("hit", c)
	Audio.sfx("hit", 0.2, -6.0)
	_tiles.position = Vector2(randf_range(-1, 1), 0)
	if hp <= 0:
		Game.mark_opened(block_id)
		Audio.sfx("break")
		Fx.burst(c, Color(0.5, 0.47, 0.5), 16, 90, 0.7, 400)
		Fx.shake(2, 0.15)
		queue_free()
	return "hit"
