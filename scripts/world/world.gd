extends Node2D
## The gameplay scene: owns the current room, the player, camera, HUD and story flow.

const Rooms = preload("res://scripts/data/rooms.gd")
const T := 16

const REGION_TITLES := {
	"parish": ["I", "The Sunken Parish"], "orchard": ["II", "The Ashen Orchard"], "reservoir": ["III", "The Glass Reservoir"],
	"underchoir": ["IV", "The Underchoir"], "lastbell": ["V", "The Last Bell"],
}
const REGION_TINT := {
	"parish": Color(0.92, 0.9, 0.95), "orchard": Color(1.0, 0.97, 0.95), "reservoir": Color(0.85, 0.97, 1.0),
	"underchoir": Color(1.0, 0.9, 0.9), "lastbell": Color(0.92, 0.92, 1.05),
}

var room_id := ""
var room: Dictionary = {}
var room_size := Vector2.ZERO
var room_root: Node2D
var entities: Node2D
var player: Player
var camera: Camera2D
var fx: Node2D
var lights: Array = []
var bg_layer: CanvasLayer
var bg_sprites: Array = []
var weather: CPUParticles2D
var hud: Hud
var touch: TouchControls
var dialogue: DialogueBox
var pause_menu: PauseMenu
var cutscene: Cutscene
var fade_rect: ColorRect
var flash_rect: ColorRect
var region := ""
var transitioning := false
var markers := {}
var boss_walls: StaticBody2D
var _shake := 0.0
var _shake_time := 0.0
var _cam_pos := Vector2.ZERO
var _light_t := 0.0
var safe_pos := Vector2.ZERO
var gate_nodes: Array = []
var active_boss: Node = null
var fog: Sprite2D
var fg_sprite: Sprite2D
var ambient: CPUParticles2D
const FOG_ALPHA := {"parish": 0.16, "orchard": 0.1, "reservoir": 0.14, "underchoir": 0.08, "lastbell": 0.18}
var resting := false
var _last_obj_room := ""
var region_changed_on_load := false

## Contextual tutorial for the first minutes: [room, tile-x trigger, flag, text, condition]
const HINTS := [
	["parish_outskirts", 0, "h_move", "Drag on the left side of the screen to walk", ""],
	["parish_outskirts", 6, "h_jump", "Tap JUMP to climb. Hold it to leap higher.", ""],
	["parish_outskirts", 16, "h_spikes", "Jump over the iron thorns", ""],
	["parish_outskirts", 25, "h_attack", "Tap ATTACK to strike. Keep tapping for a combo.", ""],
	["parish_outskirts", 44, "h_heavy", "Hold ATTACK to charge a heavy blow", ""],
	["parish_square", 2, "h_dodge", "DODGE rolls through blows untouched", ""],
	["parish_square", 18, "h_vigil", "A Vigil: tap the eye button to rest and save", "novigil"],
	["parish_square", 38, "h_memory", "A memory of Eda glows ahead. Walk into it.", "nomemory"],
	["parish_nave", 1, "h_bell", "Find the great bell on the Nave floor. Tap the eye beside it.", "bell"],
	["parish_nave", 1, "h_climb", "Climb the platforms. JUMP + down drops through them.", "climb"],
	["parish_belfry", 1, "h_heal", "Low on life? HEAL with the music box (refills at Vigils)", ""],
]

func _ready() -> void:
	Game.world = self
	Game.in_gameplay = true
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_build_layers()
	var start_room: String = Game.state.room
	if not Rooms.ROOMS.has(start_room):
		start_room = "parish_outskirts"
	load_room(start_room, {"spawn": Game.state.spawn})
	fade_rect.color.a = 1.0
	if not Game.seen("opening"):
		cutscene.play("opening")
	else:
		fade_in(0.8)
	if Game.sandbox:
		hud.toast("CHAPTER REPLAY — progress here is not saved.", 3.5)

func _exit_tree() -> void:
	if Game.world == self:
		Game.world = null

func _build_layers() -> void:
	bg_layer = CanvasLayer.new()
	bg_layer.layer = -10
	add_child(bg_layer)
	for i in 3:
		var s := Sprite2D.new()
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		bg_layer.add_child(s)
		bg_sprites.append(s)
	room_root = Node2D.new()
	add_child(room_root)
	entities = Node2D.new()
	entities.z_index = 2
	add_child(entities)
	player = Player.new()
	player.z_index = 3
	add_child(player)
	fx = Node2D.new()
	fx.z_index = 10
	add_child(fx)
	camera = Camera2D.new()
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	add_child(camera)
	camera.make_current()
	weather = CPUParticles2D.new()
	weather.z_index = 9
	weather.emitting = false
	add_child(weather)
	hud = Hud.new()
	add_child(hud)
	touch = TouchControls.new()
	add_child(touch)
	dialogue = DialogueBox.new()
	add_child(dialogue)
	cutscene = Cutscene.new()
	add_child(cutscene)
	pause_menu = PauseMenu.new()
	add_child(pause_menu)
	# 4.2: near-camera silhouettes framing the bottom/top of the view, and per-region ambient motes
	var fg_layer := CanvasLayer.new()
	fg_layer.layer = 1
	add_child(fg_layer)
	fg_sprite = Sprite2D.new()
	fg_sprite.centered = false
	fg_sprite.region_enabled = true
	fg_sprite.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fg_layer.add_child(fg_sprite)
	ambient = CPUParticles2D.new()
	ambient.z_index = 9
	ambient.local_coords = false
	ambient.emitting = false
	add_child(ambient)
	var fog_layer := CanvasLayer.new()
	fog_layer.layer = 2
	add_child(fog_layer)
	fog = Sprite2D.new()
	fog.texture = load("res://assets/fx/fog.png")
	fog.centered = false
	fog.region_enabled = true
	fog.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fog_layer.add_child(fog)
	var top := CanvasLayer.new()
	top.layer = 50
	top.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(top)
	flash_rect = ColorRect.new()
	flash_rect.color = Color(1, 1, 1, 0)
	flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flash_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(flash_rect)
	fade_rect = ColorRect.new()
	fade_rect.color = Color(0.02, 0.01, 0.03, 0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	top.add_child(fade_rect)

func fx_layer() -> Node:
	return fx

# ============================================================ rooms
func load_room(id: String, entry: Dictionary) -> void:
	if cutscene and cutscene.running and not entry.get("keep_cutscene", false):
		cutscene.cancel()
	hud.boss_bar("", 0, false)
	room_id = id
	room = Rooms.ROOMS[id]
	Game.state.room = id
	Game.visit(id)
	# detach before freeing: queued nodes would otherwise keep their colliders in the physics
	# space for one more frame and shove the arriving pilgrim back through the door
	for c in room_root.get_children():
		room_root.remove_child(c)
		c.queue_free()
	for c in entities.get_children():
		entities.remove_child(c)
		c.queue_free()
	for c in fx.get_children():
		c.queue_free()
	lights.clear()
	gate_nodes.clear()
	active_boss = null
	if boss_walls:
		boss_walls.queue_free()
		boss_walls = null
	var holder := Node2D.new()
	room_root.add_child(holder)
	var b := RoomBuilder.new(room, holder, self)
	var res := b.build()
	room_size = Vector2(b.w, b.h) * T
	markers = res.markers
	for l in res.lights:
		holder.add_child(l)
		lights.append(l)
	# a faint pale glow at every doorway so exits read clearly against dark walls
	for ex in room.exits:
		var mid := (float(ex.a0) + float(ex.a1) + 1.0) * 0.5 * T
		var p := Vector2.ZERO
		match ex.side:
			"W": p = Vector2(10, (float(ex.a1) + 1.0) * T - 14)
			"E": p = Vector2(room_size.x - 10, (float(ex.a1) + 1.0) * T - 14)
			"N": p = Vector2(mid, 10)
			_: p = Vector2(mid, room_size.y - 10)
		var dl := RoomBuilder.make_light("light_pale", p, 1.3, 0.2)
		holder.add_child(dl)
		lights.append(dl)
	_spawn_entities(res)
	_apply_region()
	# camera limits
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(room_size.x)
	camera.limit_bottom = int(room_size.y)
	# player placement
	var pos := Vector2.ZERO
	if entry.has("pos"):
		pos = entry.pos
	elif entry.get("spawn", "") == "vigil" and markers.has("vigil"):
		pos = markers.vigil + Vector2(16, 0)
	elif String(entry.get("spawn", "")).begins_with("edge_"):
		pos = _edge_spawn(String(entry.spawn).substr(5))
	elif markers.has("start"):
		pos = markers.start
	elif markers.has("vigil"):
		pos = markers.vigil + Vector2(16, 0)
	else:
		pos = _safe_spot()
	player.global_position = pos
	safe_pos = pos
	_cam_pos = _camera_target()
	camera.global_position = _cam_pos
	camera.reset_smoothing()
	hud.refresh()
	if Game.seen("opening"):
		hud.refresh_objective(region_changed_on_load)
	_last_obj_room = room_id
	if pause_menu:
		pause_menu.map_dirty = true
	if id == "last_threshold" and not Game.seen("prologue") and not _revelation_pending:
		_revelation_pending = true
		_play_revelation.call_deferred()

## First arrival at the Threshold of the Last Bell: the truth of the Great Silence (the old prologue film).
## The World is rebuilt from the in-memory state afterwards; nothing is saved by the detour.
var _revelation_pending := false
func _play_revelation() -> void:
	player.control_locked = true
	transitioning = true
	await fade_out(1.2)
	Game.state.room = "last_threshold"
	Game.state.spawn = "vigil"
	Game.play_revelation_in_story()

func _apply_region() -> void:
	var r: String = room.region
	var region_changed := r != region
	region_changed_on_load = region_changed
	region = r
	for i in 3:
		var tex: Texture2D = load("res://assets/bg/%s_%d.png" % [r, i])
		bg_sprites[i].texture = tex
	room_root.modulate = REGION_TINT.get(r, Color.WHITE)
	var mus: String = room.music
	if mus == "boss" or mus == "final":
		# boss rooms stay quiet until the encounter begins
		if not (active_boss and active_boss.fighting):
			Audio.music(r if r != "lastbell" else "lastbell")
	else:
		Audio.music(mus)
	_setup_weather(room.weather)
	_setup_ambient(r, room.bg == ".")
	var fgp := "res://assets/v42/fg_%s.png" % r
	fg_sprite.texture = load(fgp) if ResourceLoader.exists(fgp) else null
	if region_changed and not cutscene.running and Game.seen("opening"):
		var t: Array = REGION_TITLES.get(r, ["", ""])
		hud.region_card(t[0], t[1])
	hud.room_name(room.name)

## Subtle life in the air of each region (kept sparse: it must never compete with combat).
const AMBIENT := {
	"parish": [14, 6.0, Vector2(0.2, 1), 3.0, Color(0.75, 0.72, 0.8, 0.35), Vector2(0, 1)],
	"orchard": [26, 7.0, Vector2(-0.6, 1), 10.0, Color(0.78, 0.72, 0.68, 0.55), Vector2(-3, 3)],
	"reservoir": [18, 7.0, Vector2(0.1, -1), 5.0, Color(0.55, 0.95, 0.9, 0.4), Vector2(0, -2)],
	"underchoir": [16, 5.0, Vector2(0.05, -1), 9.0, Color(1.0, 0.62, 0.3, 0.7), Vector2(0, -4)],
	"lastbell": [20, 8.0, Vector2(0.1, 1), 4.0, Color(0.7, 0.78, 1.0, 0.45), Vector2(0, 2)],
}
func _setup_ambient(r: String, interior: bool) -> void:
	var a: Array = AMBIENT.get(r, [])
	if a.is_empty() or (r == "parish" and not interior):
		ambient.emitting = false
		return
	ambient.amount = a[0]
	ambient.lifetime = a[1]
	ambient.preprocess = a[1]
	ambient.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	ambient.emission_rect_extents = Vector2(260, 130)
	ambient.direction = a[2]
	ambient.spread = 30
	ambient.gravity = a[5]
	ambient.initial_velocity_min = a[3] * 0.4
	ambient.initial_velocity_max = a[3]
	ambient.scale_amount_min = 1
	ambient.scale_amount_max = 1.5
	ambient.color = a[4]
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.2, Color(1, 1, 1, 1))
	ramp.add_point(0.8, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	ambient.color_ramp = ramp
	ambient.emitting = true

func _setup_weather(kind: String) -> void:
	weather.emitting = false
	if kind == "":
		return
	weather.amount = 90 if kind == "rain" else 40
	weather.lifetime = 1.2 if kind == "rain" else 5.0
	weather.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	weather.emission_rect_extents = Vector2(300, 4)
	weather.direction = Vector2(-0.15, 1) if kind == "rain" else Vector2(0.3, 1)
	weather.spread = 2 if kind == "rain" else 25
	weather.gravity = Vector2(0, 0) if kind == "rain" else Vector2(0, 4)
	weather.initial_velocity_min = 260 if kind == "rain" else 8
	weather.initial_velocity_max = 320 if kind == "rain" else 20
	weather.scale_amount_min = 1
	weather.scale_amount_max = 1 if kind == "rain" else 2
	weather.color = Color(0.62, 0.66, 0.78, 0.55) if kind == "rain" else Color(0.85, 0.82, 0.8, 0.8)
	if kind == "rain":
		# elongated drops via a tiny texture
		var img := Image.create(1, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		weather.texture = ImageTexture.create_from_image(img)
	else:
		weather.texture = null
	weather.emitting = true

func _spawn_entities(res: Dictionary) -> void:
	for e in res.entities:
		var n: Node2D = null
		match e.kind:
			"enemy":
				var path := "res://scripts/actors/enemies/%s.gd" % e.id
				if ResourceLoader.exists(path):
					n = load(path).new()
			"npc":
				n = Npc.new(); n.npc_id = e.id
			"boss":
				if Game.boss_defeated(e.id):
					continue
				var bp := "res://scripts/actors/bosses/%s.gd" % e.id
				if ResourceLoader.exists(bp):
					n = load(bp).new()
					active_boss = n
			"memory", "relic", "heart", "pin":
				if Game.has_item(e.id):
					continue
				n = Pickup.new(); n.kind = e.kind; n.item_id = e.id
			"vigil":
				n = Vigil.new()
			"bell":
				n = SilentBell.new(); n.group = room.gates
			"greatbell":
				n = GreatBell.new(); n.group = room.gates
			"seal":
				n = SealDoor.new()
		if n:
			n.position = e.pos
			entities.add_child(n)
	var gid: String = room.gates
	for r in res.gates:
		if Game.is_opened("gate_" + gid):
			continue
		var g := Gate.new()
		g.rect = r
		g.group = gid
		entities.add_child(g)
		gate_nodes.append(g)
	for r in res.veils:
		var v := Veil.new()
		v.rect = r
		entities.add_child(v)
	for t in res.breakables:
		var bid := "%s_%d_%d" % [room_id, t.x, t.y]
		if Game.is_opened(bid):
			continue
		var br := Breakable.new()
		br.tile = t
		br.block_id = bid
		br.region = room.region
		entities.add_child(br)

func open_gates(group: String) -> void:
	Game.mark_opened("gate_" + group)
	for g in gate_nodes:
		if is_instance_valid(g) and g.group == group:
			g.open()

# ============================================================ frame
func _physics_process(delta: float) -> void:
	if transitioning:
		return
	_check_bounds()
	if Engine.get_physics_frames() % 10 == 0:
		_update_hints()
	if player.is_on_floor() and not player.dead and player.state == Player.S.NORMAL and player.water == 0:
		safe_pos = player.global_position
	# camera follow with look-ahead
	var target := _camera_target()
	_cam_pos = _cam_pos.lerp(target, 1.0 - exp(-delta * 7.0))
	var off := Vector2.ZERO
	if _shake_time > 0:
		_shake_time -= delta
		off = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
		_shake *= 0.9
	camera.global_position = _cam_pos.round()
	camera.offset = off.round()
	_update_parallax()
	_update_fog()
	weather.global_position = camera.get_screen_center_position() + Vector2(40, -130)

## World-space point the compass should point at: the objective itself when it is in this room,
## otherwise the middle of the exit that leads one room closer to it (BFS over the room graph).
func compass_point() -> Variant:
	var tgt: Array = Game.objective_target()
	var goal_room: String = tgt[0]
	if goal_room == room_id:
		var spec: String = tgt[1]
		for y in room.rows.size():
			var row: String = room.rows[y]
			for x in row.length():
				var c := row[x]
				if c == spec or room.legend.get(c, "") == spec:
					return Vector2(x * T + 8, y * T + 4)
		return null
	# breadth-first search for the first exit on a shortest path
	var prev := {room_id: null}
	var first_exit := {}
	var q := [room_id]
	while q.size() > 0:
		var cur: String = q.pop_front()
		if cur == goal_room:
			break
		for ex in Rooms.ROOMS[cur].exits:
			if not prev.has(ex.to):
				prev[ex.to] = cur
				first_exit[ex.to] = ex if cur == room_id else first_exit[cur]
				q.append(ex.to)
	if not first_exit.has(goal_room):
		return null
	var e: Dictionary = first_exit[goal_room]
	var mid := (float(e.a0) + float(e.a1) + 1.0) * 0.5 * T
	match e.side:
		"W": return Vector2(4, mid)
		"E": return Vector2(room_size.x - 4, mid)
		"N": return Vector2(mid, 4)
		_: return Vector2(mid, room_size.y - 4)

func _update_hints() -> void:
	if cutscene.running or dialogue.visible:
		return
	var tx := int(player.global_position.x / T)
	for h in HINTS:
		if h[0] != room_id or Game.flag(h[2]) or tx < h[1]:
			continue
		var cond: String = h[4]
		if cond == "novigil" and Game.is_opened("vigil_parish_square"): continue
		if cond == "nomemory" and Game.has_item("mem_lullaby"): continue
		if cond == "bell" and (not Game.has_item("mem_lullaby") or Game.is_opened("gate_parish_nave")): continue
		if cond == "climb" and not Game.is_opened("gate_parish_nave"): continue
		Game.state.flags[h[2]] = true
		hud.hint(h[3])
		return

func _camera_target() -> Vector2:
	if cutscene and cutscene.camera_override:
		return cutscene.camera_point
	return player.global_position + Vector2(player.facing * 28, -26)

func _process(delta: float) -> void:
	_light_t += delta
	for i in lights.size():
		var l = lights[i]
		if is_instance_valid(l) and l is CanvasItem:
			var base: float = l.get_meta("base_alpha", 0.5)
			if l is Polygon2D:
				# light shafts breathe slowly as clouds pass the window
				l.modulate.a = base * (0.6 + 0.4 * (0.5 + 0.5 * sin(_light_t * 0.45 + i * 2.1)))
			else:
				l.modulate.a = base * (0.85 + 0.15 * sin(_light_t * 9.0 + i * 1.7) * sin(_light_t * 3.3 + i))

func _update_parallax() -> void:
	var c := camera.get_screen_center_position()
	var factors := [0.08, 0.25, 0.6]
	var vp := get_viewport_rect().size
	for i in 3:
		var s: Sprite2D = bg_sprites[i]
		if s.texture == null:
			continue
		var th := float(s.texture.get_height())
		s.region_rect = Rect2(c.x * factors[i], 0, vp.x + 2, th)
		# vertical: keep horizon anchored to the bottom of the view with a little parallax
		var vy: float = 0.0 if i == 0 else clamp((c.y - room_size.y * 0.5) * factors[i] * 0.3, -10.0, 10.0)
		s.position = Vector2(0, vp.y - th - vy + (i * 6))
		if i == 2:
			s.modulate = Color(1, 1, 1, 0.6)
	if fg_sprite and fg_sprite.texture:
		fg_sprite.region_rect = Rect2(c.x * 1.35, 0, vp.x + 2, fg_sprite.texture.get_height())
		fg_sprite.position = Vector2(0, vp.y - fg_sprite.texture.get_height() + clamp((room_size.y - c.y - vp.y * 0.5) * 0.25, 0.0, 14.0))
	if ambient:
		ambient.global_position = c

func _update_fog() -> void:
	if fog == null:
		return
	var vp := get_viewport_rect().size
	var c := camera.get_screen_center_position()
	fog.region_rect = Rect2(c.x * 0.9 + _light_t * 7.0, 0, vp.x + 2, 72)
	fog.position = Vector2(0, vp.y - 72 + clamp((room_size.y - c.y) * 0.1, -10.0, 20.0))
	fog.modulate = Color(1, 1, 1, FOG_ALPHA.get(region, 0.1))

func shake(strength: float, time: float) -> void:
	_shake = max(_shake, strength)
	_shake_time = max(_shake_time, time)

func screen_flash(color: Color, time: float) -> void:
	flash_rect.color = color
	var t := create_tween()
	t.tween_property(flash_rect, "color:a", 0.0, time)

func fade_out(time := 0.3) -> void:
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", 1.0, time)
	await t.finished

func fade_in(time := 0.3) -> void:
	var t := create_tween()
	t.tween_property(fade_rect, "color:a", 0.0, time)
	await t.finished

# ============================================================ transitions
func _check_bounds() -> void:
	var p := player.global_position
	var side := ""
	if p.x < 0: side = "W"
	elif p.x > room_size.x: side = "E"
	elif p.y > room_size.y + 8: side = "S"
	elif p.y < -4: side = "N"
	if side == "":
		return
	var tile_coord := int(floor((p.y - 8) / T)) if side in ["W", "E"] else int(floor(p.x / T))
	for ex in room.exits:
		if ex.side == side and tile_coord >= int(ex.a0) - 2 and tile_coord <= int(ex.a1) + 2:
			if side in ["N", "S"] and not _vertical_overlap(ex, p):
				continue   # open sky above/below that is not actually over the next room

			_go_through(ex, p)
			return
	# no exit here: clamp, or a fatal fall
	if side == "S":
		hazard_respawn()
	elif side == "W":
		player.global_position.x = 2
	elif side == "E":
		player.global_position.x = room_size.x - 2
	elif side == "N":
		player.global_position.y = -3
		player.velocity.y = max(player.velocity.y, 0)

## For up/down exits: is the pilgrim really above/below the target room's opening (in world space)?
func _vertical_overlap(ex: Dictionary, p: Vector2) -> bool:
	var target: Dictionary = Rooms.ROOMS[ex.to]
	var gx: float = float(room.pos[0]) * T + p.x
	var b0: float = (float(target.pos[0]) + float(ex.b0)) * T
	var b1: float = (float(target.pos[0]) + float(ex.b1) + 1.0) * T
	return gx >= b0 - 8.0 and gx <= b1 + 8.0

func _go_through(ex: Dictionary, p: Vector2) -> void:
	if (active_boss and is_instance_valid(active_boss) and active_boss.fighting) or cutscene.running:
		return
	transitioning = true
	if OS.is_debug_build() and "autotest" in OS.get_cmdline_user_args():
		print("   [go_through] %s %s -> %s f=%d p=%s" % [room_id, ex.side, ex.to, Engine.get_physics_frames(), p])
	player.set_physics_process(false)
	await fade_out(0.14)
	var from_pos := Vector2(room.pos[0], room.pos[1]) * T
	var gp := from_pos + p
	var target: Dictionary = Rooms.ROOMS[ex.to]
	var tpos := Vector2(target.pos[0], target.pos[1]) * T
	var local := gp - tpos
	var tsize := Vector2(target.size[0], target.size[1]) * T
	var b0 := float(ex.b0) * T
	var b1 := float(ex.b1 + 1) * T
	match ex.side:
		"E":
			local.x = 6
			local.y = clamp(local.y, b0 + 15, b1)
		"W":
			local.x = tsize.x - 6
			local.y = clamp(local.y, b0 + 15, b1)
		"S":
			local.y = 4
			local.x = clamp(local.x, b0 + 8, b1 - 8) if b1 - b0 >= 16 else (b0 + b1) * 0.5
		"N":
			local.y = tsize.y - 4
			local.x = clamp(local.x, b0 + 8, b1 - 8) if b1 - b0 >= 16 else (b0 + b1) * 0.5
			# climbing up through a floor opening: enough lift to clear the lip and step off onto it
			player.velocity.y = min(player.velocity.y, -420.0)
	load_room(ex.to, {"pos": local})
	player.global_position = _unstick(player.global_position)
	_cam_pos = _camera_target()
	player.set_physics_process(true)
	transitioning = false
	await fade_in(0.16)

## Never place the pilgrim inside stone after a door: lift him (up to 4 tiles) until body and head are free.
func _unstick(p: Vector2) -> Vector2:
	var rows: Array = room.rows
	var gate_open := Game.is_opened("gate_" + String(room.gates))
	var melody := Game.has_ability("edas_melody")
	var rid := room_id
	# only things that are solid *right now* count: opened gates, broken walls and parted veils do not
	var solid := func(px: float, py: float) -> bool:
		var tx := int(clamp(px / T, 0, rows[0].length() - 1))
		var ty := int(clamp(py / T, 0, rows.size() - 1))
		var c: String = rows[ty][tx]
		match c:
			"#": return true
			"G": return not gate_open
			"V": return not melody
			"B": return not Game.is_opened("%s_%d_%d" % [rid, tx, ty])
		return false
	for i in 5:
		var blocked := false
		for dx in [-4.0, 4.0]:
			for dy in [-2.0, -12.0, -24.0]:
				if solid.call(p.x + dx, p.y + dy):
					blocked = true
		if not blocked:
			return p
		var ny: float = floor(p.y / T) * T - (0.0 if fmod(p.y, T) > 0.01 else T)
		if ny < 8.0:
			return p   # never lift out through the top of the room (that would bounce back through the door)
		p.y = ny
	return p

func hazard_respawn() -> void:
	if player.dead or transitioning:
		return
	transitioning = true
	player.take_hazard_damage()
	if player.dead:
		transitioning = false
		return
	player.set_physics_process(false)
	await fade_out(0.18)
	player.global_position = safe_pos
	player.velocity = Vector2.ZERO
	_cam_pos = _camera_target()
	player.set_physics_process(true)
	transitioning = false
	await fade_in(0.2)

func on_player_died() -> void:
	Game.state.deaths += 1
	await get_tree().create_timer(1.6).timeout
	hud.toast("The hymn is not yet ended.")
	await fade_out(0.8)
	Engine.time_scale = 1.0
	player.revive()
	Game.state.spawn = "vigil"
	var r: String = Game.state.get("vigil_room", "")
	if r == "" or not Rooms.ROOMS.has(r):
		r = "parish_outskirts"
		load_room(r, {"spawn": "start"})
	else:
		load_room(r, {"spawn": "vigil"})
	player.refill()
	hud.refresh()
	await fade_in(0.8)

func rest_at_vigil() -> void:
	## Owned by the World so it survives the room rebuild that respawns enemies.
	if resting:
		return
	resting = true
	player.control_locked = true
	player.velocity = Vector2.ZERO
	player.rest()
	Audio.sfx("checkpoint")
	Audio.duck(-8, 2.0)
	Fx.burst(player.global_position + Vector2(0, -20), Color(1, 0.8, 0.45), 18, 30, 1.4, -40)
	await get_tree().create_timer(1.3, false).timeout
	Game.state.vigil_room = room_id
	Game.state.spawn = "vigil"
	Game.state.room = room_id
	player.refill()
	hud.refresh()
	Game.save_game()
	hud.save_indicator()
	transitioning = true
	await fade_out(0.45)
	var keep := player.global_position
	load_room(room_id, {"pos": keep})
	transitioning = false
	await fade_in(0.55)
	player.stand()
	player.control_locked = false
	resting = false
	hud.toast("Rested. Progress saved.", 2.0)


## Just inside a door on the given side (used by CHAPTER REPLAY to start a region from its entrance).
func _edge_spawn(side: String) -> Vector2:
	for e in room.exits:
		if e.side == side and (side == "W" or side == "E"):
			var y: float = (float(e.a1) + 1.0) * T - 1.0
			return _unstick(Vector2(24.0 if side == "W" else room_size.x - 24.0, y))
	return _safe_spot()

## Nearest standable cell to the room's middle (fallback spawn).
func _safe_spot() -> Vector2:
	var rows: Array = room.rows
	var w := int(rows[0].length())
	var h := rows.size()
	for d in range(0, w):
		for sx in [w / 2 + d, w / 2 - d]:
			if sx < 1 or sx >= w - 1:
				continue
			for y in range(1, h):
				var below: String = rows[y][sx]
				var here: String = rows[y - 1][sx]
				var above: String = rows[max(0, y - 2)][sx]
				if (below == "#" or below == "=") and not "#BGVw^".contains(here) and not "#BGV".contains(above):
					return Vector2(sx * T + 8, y * T)
	return Vector2(room_size.x * 0.5, room_size.y * 0.5)

func floor_below(p: Vector2) -> float:
	## Y of the first solid tile top at or below p (used to ground bosses and actors).
	var x := int(p.x / T)
	var y := int(max(0.0, (p.y - 1) / T))
	while y < room.rows.size():
		if room.rows[y][clamp(x, 0, room.rows[0].length() - 1)] == "#":
			return y * T
		y += 1
	return p.y

## Saves collected progress; position resets to the last Vigil on Continue.
func autosave() -> void:
	if player.dead:
		return
	var vr: String = Game.state.get("vigil_room", "")
	if vr != "":
		Game.state.room = vr
		Game.state.spawn = "vigil"
	Game.save_game()
	Game.state.room = room_id

# ============================================================ boss arena
func lock_arena() -> void:
	if boss_walls:
		return
	boss_walls = StaticBody2D.new()
	boss_walls.collision_layer = 1
	for x in [-8.0, room_size.x + 8.0]:
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(16, room_size.y)
		cs.shape = sh
		cs.position = Vector2(x, room_size.y * 0.5)
		boss_walls.add_child(cs)
	add_child(boss_walls)

func unlock_arena() -> void:
	if boss_walls:
		boss_walls.queue_free()
		boss_walls = null

# ============================================================ pause
func request_pause() -> void:
	if not get_tree().paused and not cutscene.running and not player.dead and not resting and not transitioning:
		pause_menu.open()

func toggle_pause() -> void:
	if pause_menu.visible:
		pause_menu.close()
	else:
		request_pause()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		toggle_pause()
