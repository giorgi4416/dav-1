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

static var _shadow_tex: Texture2D
static func shadow_texture() -> Texture2D:
	if _shadow_tex == null:
		var img := Image.create(16, 5, false, Image.FORMAT_RGBA8)
		for y in 5:
			for x in 16:
				var d := Vector2((x - 7.5) / 8.0, (y - 2.0) / 2.5).length()
				if d < 1.0:
					img.set_pixel(x, y, Color(0.02, 0.01, 0.03, 0.55 if d < 0.6 else 0.3))
		_shadow_tex = ImageTexture.create_from_image(img)
	return _shadow_tex

## Soft contact shadow so grounded things visibly touch the floor.
static func make_shadow(pos: Vector2, width: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = shadow_texture()
	s.position = pos + Vector2(0, -1)
	s.scale = Vector2(width / 16.0, 1.0)
	s.z_index = -3
	return s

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
	# 4.2: a painted backdrop and surface dressing laid out from this room's geometry (tools/art/gen_v42.py)
	var painted := _add_painted(result)
	for y in h:
		for x in w:
			var c := ch(x, y)
			# backwall behind everything non-solid in interiors
			if not painted and c != "#" and (interior or c == "." or c == ","):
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
					var depth := _solid_depth(x, y) if m == 0 else 0
					if depth >= 3:
						fore.set_cell(Vector2i(x, y), 0, Vector2i(8 + rng.randi_range(0, 1), 2))
					elif depth == 2:
						fore.set_cell(Vector2i(x, y), 0, Vector2i(6 + rng.randi_range(0, 1), 2))
					elif m == 0 and rng.randf() < 0.6:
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

## How far a solid tile is buried inside the mass (1 = touches air orthogonally or diagonally).
func _solid_depth(x: int, y: int) -> int:
	for d in range(1, 4):
		for dy in range(-d, d + 1):
			for dx in range(-d, d + 1):
				if abs(dx) != d and abs(dy) != d:
					continue
				var xx := x + dx
				var yy := y + dy
				if xx < 0 or yy < 0 or xx >= w or yy >= h:
					continue
				if not SOLID_FOR_MASK.contains(ch(xx, yy)):
					return d
	return 3

var painted_root: Node2D
func _add_painted(result: Dictionary) -> bool:
	var base := "res://assets/v42/rooms/%s" % String(world.room_id if world else "")
	if not ResourceLoader.exists(base + "_back.png"):
		return false
	var back := Sprite2D.new()
	back.texture = load(base + "_back.png")
	back.centered = false
	back.z_index = -4
	root.add_child(back)
	if ResourceLoader.exists(base + "_front.png"):
		var front := Sprite2D.new()
		front.texture = load(base + "_front.png")
		front.centered = false
		front.z_index = 1
		root.add_child(front)
	var meta := {}
	var f := FileAccess.open(base + ".json", FileAccess.READ)
	if f:
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Dictionary:
			meta = parsed
	for sh in meta.get("shafts", []):
		result.lights.append(make_shaft(Vector2(sh[0], sh[1]), float(sh[2]), float(sh[3]), PackedColorArray([Color(0.75, 0.8, 1.0)])))
	for wv in meta.get("windows", []):
		result.lights.append(make_light("light_warm", Vector2(wv[0], wv[1]), 0.28, 0.35))
	return true

## A soft beam of light falling from a window (additive, widening toward the floor).
static func make_shaft(top: Vector2, width: float, length: float, tint: PackedColorArray) -> Polygon2D:
	var p := Polygon2D.new()
	var spread := width * 1.6 + length * 0.18
	p.polygon = PackedVector2Array([top + Vector2(-width * 0.5, 0), top + Vector2(width * 0.5, 0),
		top + Vector2(width * 0.5 + spread * 0.35 + 18, length), top + Vector2(-width * 0.5 + 18 - spread * 0.35, length)])
	var c: Color = tint[0]
	p.vertex_colors = PackedColorArray([Color(c, 0.2), Color(c, 0.2), Color(c, 0.0), Color(c, 0.0)])
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	p.material = m
	p.z_index = 4
	p.set_meta("base_alpha", 1.0)
	return p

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
## Feet position on the first floor (solid or platform) at or below tile (x, y).
## Props authored a few rows above the floor are dropped onto it instead of floating.
func ground(x: int, y: int) -> Vector2:
	var yy := y
	while yy < h - 1 and yy < y + 10:
		var below := ch(x, yy + 1)
		if below == "#" or below == "=" or below == "B" or below == "G":
			return Vector2(x * T + 8, (yy + 1) * T)
		if below == "^" or below == "w" or below == "~":
			break
		yy += 1
	return Vector2(x * T + 8, (y + 1) * T)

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
			var foot := ground(x, y)
			var top := Vector2(x * T + 8, y * T)
			if PROPS16.has(c):
				var s := _place_anim(deco, "props16", PROPS16[c], foot)
				if c in ["c", "g"]:
					deco.add_child(make_shadow(foot, 14))
				if c == "g":
					s.stop(); s.frame = rng.randi_range(0, 2)
				if c == "d":
					s.position = top + Vector2(0, 15)
			elif PROPS32.has(c):
				var s2 := _place_anim(deco, "props32", PROPS32[c], foot)
				if c == "t" or c == "y":
					s2.flip_h = rng.randf() < 0.5
				if c != "p":
					deco.add_child(make_shadow(foot, 22 if c != "L" else 14))
				if c == "L":
					# thin smoke curling up from the candelabra
					var sm := CPUParticles2D.new()
					sm.position = foot + Vector2(0, -40)
					sm.amount = 5
					sm.lifetime = 3.0
					sm.direction = Vector2.UP
					sm.spread = 12
					sm.gravity = Vector2(3, -4)
					sm.initial_velocity_min = 4
					sm.initial_velocity_max = 9
					sm.scale_amount_min = 1
					sm.scale_amount_max = 2
					sm.color = Color(0.7, 0.68, 0.72, 0.25)
					deco_front.add_child(sm)
			elif c == "W":
				# stained-glass window set into the back wall (not grounded: it is part of the wall)
				var win := _place_anim(deco, "glass", "glass", Vector2(x * T + 8, (y + 1) * T))
				win.z_index = -4
				var gl := make_light("light_cool", Vector2(x * T + 8, (y + 1) * T - 24), 1.0, 0.18)
				gl.modulate = Color(0.9, 0.7, 1.0, 0.18)
				gl.set_meta("base_alpha", 0.18)
				result.lights.append(gl)
			elif HANGING.has(c):
				# hanging props hang from the ceiling above the marker; under open sky they are
				# mounted on a post planted in the ground instead of dangling from nothing
				var cy := y
				while cy > 0 and ch(x, cy - 1) != "#":
					cy -= 1
				var has_ceiling := cy > 0 and cy >= y - 9
				if has_ceiling:
					var anchor := Vector2(x * T + 8, cy * T + 47)
					if c == "x":
						anchor = Vector2(x * T + 8, cy * T + 44)
					_place_anim(deco, "props32", HANGING[c], anchor)
					if c == "l":
						result.lights.append(make_light("light_warm", anchor + Vector2(0, -16), 1.1))
				elif c != "h":
					var g := ground(x, y)
					var post := Line2D.new()
					post.width = 2
					post.default_color = Color(0.17, 0.12, 0.09)
					post.points = [g, g - Vector2(0, 58)]
					post.add_point(g - Vector2(0, 58) + Vector2(4, 0))
					deco.add_child(post)
					var top_pt := g - Vector2(-3, 58)
					_place_anim(deco, "props32", HANGING[c], top_pt + Vector2(0, 47 if c == "l" else 44))
					deco.add_child(make_shadow(g, 8))
					if c == "l":
						result.lights.append(make_light("light_warm", top_pt + Vector2(0, 31), 1.1))
			elif c in ["S", "C", "b", "D", "k"] or data.legend.has(c) or c in ["M", "R", "H", "T"]:
				if c == "S":
					result.markers["start"] = foot
				elif c == "C":
					result.markers["vigil"] = foot
					result.entities.append({"kind": "vigil", "pos": foot})
				elif c == "b":
					result.entities.append({"kind": "bell", "pos": foot})
				elif c == "k":
					result.entities.append({"kind": "greatbell", "pos": foot})
				elif c == "D":
					result.entities.append({"kind": "seal", "pos": foot})
				elif data.legend.has(c):
					var spec: String = data.legend[c]
					var parts := spec.split(":")
					var epos := foot
					if parts[0] in ["memory", "relic", "heart", "pin"]:
						# float a little above the surface they rest on (intentional: they are memories)
						epos = foot - Vector2(0, 6)
						if foot.y - (y + 1) * T > 32:
							epos = Vector2(x * T + 8, (y + 1) * T)
					result.entities.append({"kind": parts[0], "id": parts[1] if parts.size() > 1 else "", "pos": epos, "tile": Vector2i(x, y)})
			if LIGHTS.has(c):
				var L: Array = LIGHTS[c]
				result.lights.append(make_light(L[0], foot + L[2], L[1]))
