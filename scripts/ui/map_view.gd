extends Control
class_name MapView
## World map of visited rooms. Drag to pan. Shows Vigils, bosses, the Seal and the pilgrim.

const Rooms = preload("res://scripts/data/rooms.gd")
const REGION_COL := {"parish": Color(0.55, 0.5, 0.45), "orchard": Color(0.7, 0.66, 0.66), "reservoir": Color(0.25, 0.55, 0.6),
	"underchoir": Color(0.6, 0.25, 0.3), "lastbell": Color(0.45, 0.42, 0.75)}
const SCALE := 0.75

var pan := Vector2.ZERO
var _drag := false
var _font: Font
var _fsz := 10

func _ready() -> void:
	custom_minimum_size = Vector2(250, 170)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_font = UiTheme.font()
	_fsz = UiTheme.fs(10)
	# center on the current room
	if Game.world:
		var r: Dictionary = Rooms.ROOMS[Game.world.room_id]
		var c: Vector2 = (Vector2(r.pos[0], r.pos[1]) * 16 + Game.world.player.global_position) / 16.0
		pan = -c * SCALE

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		_drag = e.pressed
	elif e is InputEventMouseMotion and _drag:
		pan += e.relative
		queue_redraw()
	elif e is InputEventScreenDrag:
		pan += e.relative
		queue_redraw()

func _draw() -> void:
	var center := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.04, 0.03, 0.05, 0.9))
	var vigils: Array = Game.state.opened.filter(func(o): return String(o).begins_with("vigil_")).map(func(o): return String(o).substr(6))
	for id in Rooms.ROOMS.keys():
		if not id in Game.state.visited:
			continue
		var r: Dictionary = Rooms.ROOMS[id]
		var rect := Rect2((Vector2(r.pos[0], r.pos[1])) * SCALE + center + pan, Vector2(r.size[0], r.size[1]) * SCALE)
		var col: Color = REGION_COL.get(r.region, Color.GRAY)
		draw_rect(rect, Color(col, 0.35))
		draw_rect(rect, col, false, 1.0)
		# exits as small gaps of light
		for ex in r.exits:
			var p := Vector2.ZERO
			var a0 := float(ex.a0); var a1 := float(ex.a1 + 1)
			match ex.side:
				"W": draw_line(rect.position + Vector2(0, a0 * SCALE), rect.position + Vector2(0, a1 * SCALE), Color(0.05, 0.04, 0.06), 1.0)
				"E": draw_line(rect.position + Vector2(rect.size.x, a0 * SCALE), rect.position + Vector2(rect.size.x, a1 * SCALE), Color(0.05, 0.04, 0.06), 1.0)
		if id in vigils:
			draw_circle(rect.get_center() + Vector2(0, 2), 2.5, Color(1.0, 0.76, 0.29))
		var leg: Dictionary = r.legend
		for k in leg.keys():
			var spec: String = leg[k]
			if spec.begins_with("boss:"):
				var bid := spec.substr(5)
				draw_rect(Rect2(rect.get_center() - Vector2(3, 3), Vector2(6, 6)), Color(0.4, 0.4, 0.4) if Game.boss_defeated(bid) else Color(0.75, 0.2, 0.25))
	# pilgrim
	if Game.world:
		var r2: Dictionary = Rooms.ROOMS[Game.world.room_id]
		var pp: Vector2 = (Vector2(r2.pos[0], r2.pos[1]) * 16 + Game.world.player.global_position) / 16.0 * SCALE + center + pan
		var blink := 0.6 + 0.4 * sin(Time.get_ticks_msec() / 150.0)
		draw_circle(pp, 3.0, Color(0.53, 0.93, 0.9, blink))
		draw_string(_font, Vector2(6, 4 + _fsz), tr(Rooms.ROOMS[Game.world.room_id].name), HORIZONTAL_ALIGNMENT_LEFT, -1, _fsz, Color(0.93, 0.82, 0.48))
	draw_string(_font, Vector2(6, size.y - 5), tr("Drag to look around   o Vigil   # Guardian"), HORIZONTAL_ALIGNMENT_LEFT, size.x - 10, _fsz, Color(0.6, 0.58, 0.55))

func _process(_d: float) -> void:
	queue_redraw()
