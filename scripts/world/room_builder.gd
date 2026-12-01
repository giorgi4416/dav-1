extends RefCounted
class_name RoomBuilder
## Turns compiled ASCII room data into tiles, merged colliders, hazards, props, lights and entities.

const T := 16
const SOLID_FOR_MASK := "#BGD"
const L_WORLD := 1
const L_ONEWAY := 1 << 8
const L_TRIGGER := 1 << 7
const L_PLAYER := 1 << 1

static var _tilesets := {}
static var _light_tex := {}

const PROPS16 := {"c": "candles", "f": "flowers", "g": "grave", "a": "algae", "d": "drip"}
const PROPS32 := {"L": "candelabra", "s": "statue", "z": "statue2", "t": "deadtree", "y": "ashtree", "p": "pipe"}
const HANGING := {"l": "lantern", "x": "banner", "h": "hangbell"}
const LIGHTS := {"c": ["light_warm", 0.9, Vector2(0, -8)], "L": ["light_warm", 1.4, Vector2(0, -36)], "l": ["light_warm", 1.1, Vector2(0, 30)],
	"a": ["light_cool", 0.8, Vector2(0, -6)]}

static func tileset(region: String) -> TileSet:
	if _tilesets.has(region):
		return _tilesets[region]
	var ts := TileSet.new()
	ts.tile_size = Vector2i(T, T)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://assets/tiles/%s.png" % region)
	src.texture_region_size = Vector2i(T, T)
	for y in 3:
		for x in 16:
			src.create_tile(Vector2i(x, y))
	ts.add_source(src, 0)
	_tilesets[region] = ts
	return ts

static func light_texture(name: String) -> Texture2D:
	if not _light_tex.has(name):
		_light_tex[name] = load("res://assets/fx/%s.png" % name)
	return _light_tex[name]

static func make_light(name: String, pos: Vector2, scale: float, alpha := 0.55) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = light_texture(name)
	s.position = pos
	s.scale = Vector2(scale, scale)
	s.modulate = Color(1, 1, 1, alpha)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	s.z_index = 5
	s.set_meta("base_alpha", alpha)
	return s

var data: Dictionary
var rows: Array
var w: int
var h: int
var root: Node2D
var world
var rng := RandomNumberGenerator.new()

func _init(room_data: Dictionary, parent: Node2D, world_ref) -> void:
	data = room_data
	rows = data.rows
	h = rows.size()
	w = rows[0].length()
	root = parent
	world = world_ref
	rng.seed = hash(data.name)

func ch(x: int, y: int) -> String:
	if x < 0 or y < 0 or x >= w or y >= h:
		return "#"
	return rows[y][x]

func build() -> Dictionary:
	var result := {"lights": [], "markers": {}, "entities": [], "gates": [], "bells": [], "veils": [], "breakables": []}
	var region: String = data.region
	var ts := tileset(region)
	var back := TileMapLayer.new()
	back.tile_set = ts
	back.modulate = Color(0.42, 0.4, 0.46)
	back.z_index = -5
	root.add_child(back)
	var fore := TileMapLayer.new()
	fore.tile_set = ts
	fore.z_index = 0
	root.add_child(fore)
	var water_layer := TileMapLayer.new()
	water_layer.tile_set = ts
	water_layer.z_index = 8
	root.add_child(water_layer)
	var deco := Node2D.new(); deco.z_index = -2; root.add_child(deco)
	var deco_front := Node2D.new(); deco_front.z_index = 1; root.add_child(deco_front)
	var interior: bool = data.bg == "."
	for y in h:
		for x in w:
			var c := ch(x, y)
			# backwall behind everything non-solid in interiors
			if c != "#" and (interior or c == "." or c == ","):
				if c == ",":
					back.set_cell(Vector2i(x, y), 0, Vector2i(10, 1))
				elif c == "." or interior:
					var v := 8 if rng.randf() < 0.75 else (9 if rng.randf() < 0.5 else 11)
					back.set_cell(Vector2i(x, y), 0, Vector2i(v, 1))
			match c:
				"#":
					var m := 0
					if not SOLID_FOR_MASK.contains(ch(x, y - 1)): m |= 1
					if not SOLID_FOR_MASK.contains(ch(x + 1, y)): m |= 2
					if not SOLID_FOR_MASK.contains(ch(x, y + 1)): m |= 4
					if not SOLID_FOR_MASK.contains(ch(x - 1, y)): m |= 8
					if m == 0 and rng.randf() < 0.6:
						fore.set_cell(Vector2i(x, y), 0, Vector2i(rng.randi_range(0, 3), 1))
					else:
						fore.set_cell(Vector2i(x, y), 0, Vector2i(m, 0))
				"=":
					var l := ch(x - 1, y) != "="
					var r := ch(x + 1, y) != "="
					fore.set_cell(Vector2i(x, y), 0, Vector2i(4 if l else (6 if r else 5), 1))
				"^":
					fore.set_cell(Vector2i(x, y), 0, Vector2i(7, 1))
				"~":
					water_layer.set_cell(Vector2i(x, y), 0, Vector2i(0 if ch(x, y - 1) != "~" else 2, 2))
				"w":
					water_layer.set_cell(Vector2i(x, y), 0, Vector2i(3 if ch(x, y - 1) != "w" else 5, 2))
	if water_layer.get_used_cells().size() > 0:
		water_layer.modulate = Color(1, 1, 1, 0.85)
	_build_colliders(result)
	_build_props(deco, deco_front, result)
	return result

# --------------------------------------------------------------- collision
func _runs(pred: Callable) -> Array:
	## Greedy rectangle merge of cells matching pred → Array[Rect2i] in tile units.
	var used := {}
	var rects := []
	for y in h:
		var x := 0
		while x < w:
			if pred.call(ch(x, y)) and not used.has(Vector2i(x, y)):
				var x1 := x
				while x1 + 1 < w and pred.call(ch(x1 + 1, y)) and not used.has(Vector2i(x1 + 1, y)):
					x1 += 1
				# extend downward while the whole span matches
				var y1 := y
				var ok := true
				while ok and y1 + 1 < h:
					for xx in range(x, x1 + 1):
						if not pred.call(ch(xx, y1 + 1)) or used.has(Vector2i(xx, y1 + 1)):
							ok = false
							break
					if ok:
						y1 += 1
				for yy in range(y, y1 + 1):
					for xx in range(x, x1 + 1):
						used[Vector2i(xx, yy)] = true
				rects.append(Rect2i(x, y, x1 - x + 1, y1 - y + 1))
				x = x1 + 1
			else:
				x += 1
	return rects

func _add_rect_shape(body: CollisionObject2D, r: Rect2i, one_way := false) -> void:
	var cs := CollisionShape2D.new()
	var sh := RectangleShape2D.new()
	if one_way:
		sh.size = Vector2(r.size.x * T, 4)
		cs.position = Vector2((r.position.x + r.size.x * 0.5) * T, r.position.y * T + 2)
		cs.one_way_collision = true
	else:
		sh.size = Vector2(r.size) * T
		cs.position = (Vector2(r.position) + Vector2(r.size) * 0.5) * T
	cs.shape = sh
	body.add_child(cs)

func _build_colliders(result: Dictionary) -> void:
	var solid := StaticBody2D.new()
	solid.collision_layer = L_WORLD
	solid.collision_mask = 0
	root.add_child(solid)
	for r in _runs(func(c): return c == "#"):
		_add_rect_shape(solid, r)
	# extend walls just beyond room edges so nothing slips out where no exit exists
	var plat := StaticBody2D.new()
	plat.collision_layer = L_ONEWAY
	plat.collision_mask = 0
	root.add_child(plat)
	for y in h:
		var x := 0
		while x < w:
			if ch(x, y) == "=":
				var x1 := x
				while x1 + 1 < w and ch(x1 + 1, y) == "=":
					x1 += 1
				_add_rect_shape(plat, Rect2i(x, y, x1 - x + 1, 1), true)
				x = x1 + 1
			else:
				x += 1
	for r in _runs(func(c): return c == "^" or c == "w"):
		var hz := Hazard.new()
		hz.rect = Rect2(Vector2(r.position) * T + Vector2(2, 6), Vector2(r.size) * T - Vector2(4, 6))
		root.add_child(hz)
	for r in _runs(func(c): return c == "~"):
		var wa := WaterZone.new()
		wa.rect = Rect2(Vector2(r.position) * T + Vector2(0, 3), Vector2(r.size) * T - Vector2(0, 3))
		root.add_child(wa)
	# removable blocks
	for r in _runs(func(c): return c == "G"):
		result.gates.append(Rect2i(r))
	for r in _runs(func(c): return c == "V"):
		result.veils.append(Rect2i(r))
	for y in h:
		for x in w:
			if ch(x, y) == "B":
				result.breakables.append(Vector2i(x, y))

# --------------------------------------------------------------- props & markers
func _place_anim(parent: Node, sheet: String, anim: String, pos: Vector2, random_start := true) -> AnimatedSprite2D:
	var s := Sprites.make(sheet, anim)
	s.position = pos
	if random_start and s.sprite_frames.get_frame_count(anim) > 1:
		s.frame = rng.randi_range(0, s.sprite_frames.get_frame_count(anim) - 1)
		s.speed_scale = rng.randf_range(0.8, 1.2)
	parent.add_child(s)
	return s

func _build_props(deco: Node2D, deco_front: Node2D, result: Dictionary) -> void:
	for y in h:
		for x in w:
			var c := ch(x, y)
			var foot := Vector2(x * T + 8, (y + 1) * T)
			var top := Vector2(x * T + 8, y * T)
			if PROPS16.has(c):
				var s := _place_anim(deco, "props16", PROPS16[c], foot)
				if c == "g":
					s.stop(); s.frame = rng.randi_range(0, 2)
				if c == "d":
					s.position = top + Vector2(0, 15)
			elif PROPS32.has(c):
				var s2 := _place_anim(deco, "props32", PROPS32[c], foot)
				if c == "t" or c == "y":
					s2.flip_h = rng.randf() < 0.5
			elif HANGING.has(c):
				# hanging props are anchored to the ceiling above the marker
				var cy := y
				while cy > 0 and ch(x, cy - 1) != "#":
					cy -= 1
				var anchor := Vector2(x * T + 8, cy * T + 47)
				if c == "x":
					anchor = Vector2(x * T + 8, y * T + 40)
				_place_anim(deco, "props32", HANGING[c], anchor)
				if c == "l":
					result.lights.append(make_light("light_warm", anchor + Vector2(0, -16), 1.1))
			elif c in ["S", "C", "b", "D"] or data.legend.has(c) or c in ["M", "R", "H", "T"]:
				if c == "S":
					result.markers["start"] = foot
				elif c == "C":
					result.markers["vigil"] = foot
					result.entities.append({"kind": "vigil", "pos": foot})
				elif c == "b":
					result.entities.append({"kind": "bell", "pos": foot})
				elif c == "D":
					result.entities.append({"kind": "seal", "pos": foot})
				elif data.legend.has(c):
					var spec: String = data.legend[c]
					var parts := spec.split(":")
					result.entities.append({"kind": parts[0], "id": parts[1] if parts.size() > 1 else "", "pos": foot, "tile": Vector2i(x, y)})
			if LIGHTS.has(c):
				var L: Array = LIGHTS[c]
				result.lights.append(make_light(L[0], foot + L[2], L[1]))
