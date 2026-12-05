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
	# 4.2: a living curtain of mist and half-formed faces (shader) instead of tiled checker sprites
	var cr := ColorRect.new()
	cr.position = Vector2(rect.position) * 16 + Vector2(-3, 0)
	cr.size = Vector2(rect.size) * 16 + Vector2(6, 0)
	var mat := ShaderMaterial.new()
	mat.shader = load("res://assets/shaders/veil.gdshader")
	mat.set_shader_parameter("size_px", cr.size)
	cr.material = mat
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cr)
	_sprites.append(cr)
	var glow := RoomBuilder.make_light("light_cool", cr.position + cr.size * 0.5, maxf(cr.size.x, cr.size.y) / 48.0, 0.22)
	glow.z_index = -1
	add_child(glow)
	var motes := CPUParticles2D.new()
	motes.position = cr.position + cr.size * Vector2(0.5, 1.0)
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(cr.size.x * 0.5, 2)
	motes.amount = 6 + rect.size.x * rect.size.y
	motes.lifetime = 3.0
	motes.direction = Vector2.UP
	motes.spread = 15
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 6
	motes.initial_velocity_max = 16
	motes.color = Color(0.8, 0.85, 1.0, 0.7)
	add_child(motes)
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
