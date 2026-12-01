extends StaticBody2D
class_name Veil
## Memory Veil: a curtain of half-remembered faces. Only Eda's Melody parts it.

var rect := Rect2i()
var _sprites := []
var _cs: CollisionShape2D
var _opened := false

func _ready() -> void:
	collision_layer = 1
	_cs = CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	sh.size = Vector2(rect.size) * 16
	_cs.shape = sh
	_cs.position = (Vector2(rect.position) + Vector2(rect.size) * 0.5) * 16
	add_child(_cs)
	if Game.has_ability("edas_melody"):
		collision_layer = 0   # the song is known: the veil only lingers visually until approached
	for y in rect.size.y:
		for x in rect.size.x:
			var s := Sprites.make("props16", "veil")
			s.position = Vector2((rect.position.x + x) * 16 + 8, (rect.position.y + y + 1) * 16)
			s.frame = (x + y) % 4
			add_child(s)
			_sprites.append(s)
	z_index = 4

func _physics_process(_d: float) -> void:
	if _opened or Game.world == null:
		return
	var p: Player = Game.world.player
	var c := _cs.position
	if p.global_position.distance_to(c) < 44:
		if Game.has_ability("edas_melody"):
			_open()
		elif not get_meta("hinted", false):
			set_meta("hinted", true)
			Game.world.hud.toast("A veil of half-remembered faces. You don't remember enough of the song.", 3.0)

func _open() -> void:
	_opened = true
	collision_layer = 0
	Audio.sfx("memory")
	Fx.burst(_cs.position, Color(0.8, 0.85, 1.0), 24, 60, 1.2, -30, 180)
	var t := create_tween()
	t.tween_property(self, "modulate:a", 0.0, 1.0)
	t.tween_callback(queue_free)
