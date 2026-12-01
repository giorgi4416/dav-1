extends StaticBody2D
class_name Gate
## Resonance gate: bronze bars that withdraw when this room's Silent Bell is rung.

var rect := Rect2i()
var group := ""
var _tiles: TileMapLayer

func _ready() -> void:
	if Game.is_opened("gate_" + group):
		# already opened: never build it (a queued-for-free body still collides for a frame)
		collision_layer = 0
		queue_free()
		return
	collision_layer = 1
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(rect.size) * 16
	cs.shape = sh
	cs.position = (Vector2(rect.position) + Vector2(rect.size) * 0.5) * 16
	add_child(cs)
	_tiles = TileMapLayer.new()
	_tiles.tile_set = RoomBuilder.tileset(Game.world.room.region)
	for y in rect.size.y:
		for x in rect.size.x:
			_tiles.set_cell(rect.position + Vector2i(x, y), 0, Vector2i(14, 1))
	add_child(_tiles)

func open() -> void:
	Audio.sfx("gate")
	collision_layer = 0
	var t := create_tween()
	t.tween_property(_tiles, "position:y", -float(rect.size.y * 16), 1.2).set_ease(Tween.EASE_IN)
	t.parallel().tween_property(_tiles, "modulate:a", 0.0, 1.2)
	t.tween_callback(queue_free)
