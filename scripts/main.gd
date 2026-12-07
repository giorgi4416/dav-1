extends Node
## 4.0 title screen: the Mourning Bell hanging in a ruined cathedral (multi-layer parallax, candlelight,
## stained glass, fog, dust, a slowly drifting camera). NEW GAME plays the bell-pull sequence.
## CHAPTER REPLAY replays regions, guardians and films in an isolated sandbox that never touches the save.

const Chapters = preload("res://scripts/data/chapters.gd")
const TESTS := ["autotest", "bossrespawn", "checkpoint", "shots_ka", "sweep", "doors", "shots_prologue", "shots", "menutest", "shots_v4", "cinetest", "roomshots", "combatshots", "bossshots", "filmshots"]

var ui: Control
var menu: VBoxContainer
var overlay: PanelContainer
var title: TextureRect
var _foot: Label
var _lang := ""
var _overlay_kind := ""
var t := 0.0
var vs := Vector2(468, 216)
var cam := Vector2.ZERO
var zoom := 1.0
var cam_override := false
var _layers: Array = []
var scene_root: Node2D
var bell_pivot: Node2D
var bell: AnimatedSprite2D
var rope: Line2D
var rope_pull := 0.0
var bell_angle := 0.0
var bell_vel := 0.0
var candles: Array = []
var glass_glow: Sprite2D
var fog: Sprite2D
var _shake := 0.0
var _busy := false
var _skip_btn: Button
var _seq_skipped := false
var _sel_glow: Sprite2D

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for k in TESTS:
		if k in args and not Engine.has_meta("test_started") and ResourceLoader.exists("res://tests/%s.gd" % k):
			Engine.set_meta("test_started", true)
			add_child(load("res://tests/%s.gd" % k).new())
			if k != "shots" and k != "shots_v4" and k != "menutest":
				return
			break
	Game.in_gameplay = false
	Game.world = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	vs = get_viewport().get_visible_rect().size
	_build_scene()
	_build_ui()
	Audio.music("menu", 2.5)
	_lang = UiTheme.lang()
	_apply_lang_visuals()
	Game.settings_changed.connect(_on_settings_changed)
	get_viewport().size_changed.connect(_on_resize)
	var tw := create_tween()
	tw.tween_interval(0.5)
	tw.tween_property(title, "modulate:a", 1.0, 1.8)
	tw.tween_property(menu, "modulate:a", 1.0, 0.8)
	_foot.modulate.a = 0.0
	tw.parallel().tween_property(_foot, "modulate:a", 1.0, 0.8)

# ================================================================== the cathedral
func _layer(node: Node2D, anchor: Vector2, depth: float, z := 0) -> Node2D:
	node.z_index = z
	scene_root.add_child(node)
	_layers.append({"node": node, "anchor": anchor, "depth": depth})
	return node

func _pic(path: String, anchor: Vector2, depth: float, z := 0) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(path)
	return _layer(s, anchor, depth, z)

func _glow(name: String, anchor: Vector2, sc: float, a: float, depth: float, z := 5) -> Sprite2D:
	var l := RoomBuilder.make_light(name, Vector2.ZERO, sc, a)
	l.set_meta("base_scale", l.scale)
	_layer(l, anchor, depth, z)
	return l

func _bell_home() -> Vector2:
	return Vector2(vs.x * 0.64, -6)

func _build_scene() -> void:
	var bgl := CanvasLayer.new()
	bgl.layer = -5
	add_child(bgl)
	scene_root = Node2D.new()
	bgl.add_child(scene_root)
	var bgc := ColorRect.new()
	bgc.color = Color(0.03, 0.025, 0.045)
	bgc.size = vs + Vector2(200, 200)
	bgc.position = Vector2(-100, -100)
	bgc.z_index = -30
	scene_root.add_child(bgc)
	var c := Vector2(vs.x * 0.5, vs.y * 0.5 + 24)
	_pic("res://assets/v4/menu_far.png", c + Vector2(40, 0), 0.25, -10)
	glass_glow = _glow("light_warm", Vector2(vs.x * 0.5 + 40, vs.y * 0.2), 4.0, 0.12, 0.25, -9)
	glass_glow.modulate = Color(0.85, 0.55, 0.9, 0.12)
	# god rays from the great window, sweeping very slowly
	for i in 3:
		var r := _pic("res://assets/v4/light_ray.png", Vector2(vs.x * (0.48 + i * 0.1) + 40, vs.y * 0.18), 0.35, -8)
		r.rotation = -0.35 + i * 0.25
		r.set_meta("base_scale", Vector2(1.2, 1.1))
		r.modulate = Color(0.95, 0.85, 1.0, 0.3)
		r.set_meta("ray", i)
	_pic("res://assets/v4/menu_mid.png", c + Vector2(40, 8), 0.55, -6)
	# candle stands with flickering flames (each a warm glow + a flame pixel cluster)
	for p in [Vector2(0.18, 0.86), Vector2(0.33, 0.9), Vector2(0.9, 0.88), Vector2(0.98, 0.84)]:
		var pos := Vector2(vs.x * p.x, vs.y * p.y)
		var cs := Sprites.make("props32", "candelabra")
		_layer(cs, pos + Vector2(0, 10), 0.75, -3)
		var g := _glow("light_warm", pos + Vector2(0, -6), 1.2, 0.4, 0.75, -2)
		candles.append(g)
	# the bell: hung from a pivot so it swings with weight; the rope hangs from the yoke's lever
	bell_pivot = Node2D.new()
	_layer(bell_pivot, _bell_home(), 0.85, 0)
	for side in [-1, 1]:
		var ch := Line2D.new()
		ch.width = 2
		ch.default_color = Color(0.16, 0.15, 0.2)
		ch.add_point(Vector2(side * 30, 2))
		ch.add_point(Vector2(side * 46, -200))
		bell_pivot.add_child(ch)
	bell = Sprites.make("v4bell", "still")
	bell.position = Vector2.ZERO
	bell_pivot.add_child(bell)
	# the wheel-lever on the yoke that the rope pulls
	var lever := Line2D.new()
	lever.width = 4
	lever.default_color = Color(0.22, 0.15, 0.1)
	lever.add_point(Vector2(36, 6)); lever.add_point(Vector2(96, -2))
	bell_pivot.add_child(lever)
	var rope_shadow := Line2D.new()
	rope_shadow.name = "RopeShadow"
	rope_shadow.width = 5
	rope_shadow.default_color = Color(0.08, 0.05, 0.04)
	bell_pivot.add_child(rope_shadow)
	rope = Line2D.new()
	rope.width = 3
	rope.default_color = Color(0.7, 0.56, 0.36)
	rope.texture_mode = Line2D.LINE_TEXTURE_NONE
	bell_pivot.add_child(rope)
	_update_rope()
	var bg_glow := _glow("light_warm", _bell_home() + Vector2(0, 110), 3.2, 0.12, 0.85, -1)
	bg_glow.set_meta("bellglow", true)
	_sel_glow = RoomBuilder.make_light("light_warm", Vector2.ZERO, 1.4, 0.0)
	_sel_glow.z_index = 20
	fog = Sprite2D.new()
	fog.texture = load("res://assets/fx/fog.png")
	fog.centered = false
	fog.region_enabled = true
	fog.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	fog.modulate = Color(0.8, 0.8, 1.0, 0.22)
	fog.z_index = 8
	scene_root.add_child(fog)
	_pic("res://assets/v4/menu_near.png", c + Vector2(0, 0), 1.25, 10)
	var dust := CPUParticles2D.new()
	dust.amount = 46
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	dust.emission_rect_extents = vs * 0.6
	dust.position = vs * 0.5
	dust.direction = Vector2(0.2, 1)
	dust.spread = 50
	dust.gravity = Vector2.ZERO
	dust.initial_velocity_min = 2
	dust.initial_velocity_max = 7
	dust.color = Color(0.9, 0.85, 0.75, 0.55)
	dust.z_index = 9
	scene_root.add_child(dust)
	var ash := dust.duplicate()
	ash.amount = 16
	ash.color = Color(1.0, 0.7, 0.35, 0.7)
	ash.direction = Vector2(0, -1)
	scene_root.add_child(ash)

func _update_rope() -> void:
	rope.clear_points()
	var sh: Line2D = bell_pivot.get_node("RopeShadow")
	sh.clear_points()
	var top := Vector2(94, -2)
	# the rope hangs plumb: counter the bell's rotation so its foot stays under the lever
	var bottom := Vector2(100 - bell_angle * 240.0, 250 + rope_pull)
	for i in 9:
		var k := i / 8.0
		var sag := sin(k * PI) * (3.0 + bell_angle * 20.0)
		var p := top.lerp(bottom, k) + Vector2(sag, 0)
		rope.add_point(p)
		sh.add_point(p + Vector2(1, 0))

func _process(delta: float) -> void:
	if scene_root == null:
		return
	t += delta
	vs = get_viewport().get_visible_rect().size
	if not cam_override:
		cam = Vector2(sin(t * 0.07) * 14.0, sin(t * 0.05) * 4.0)
		zoom = 1.0 + 0.015 * sin(t * 0.09)
	if _shake > 0:
		_shake = max(0.0, _shake - delta * 5.0)
	var sh := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	for L in _layers:
		var n: Node2D = L.node
		var d: float = L.depth
		var z: float = 1.0 + (zoom - 1.0) * d
		var bsc: Vector2 = n.get_meta("base_scale") if n.has_meta("base_scale") else Vector2.ONE
		n.scale = Vector2(z, z) * bsc
		n.position = vs * 0.5 + (L.anchor - cam * d - vs * 0.5) * z + sh * d
	# the bell is a damped pendulum; it never fully rests — the air in the cathedral moves it
	var target := sin(t * 0.4) * 0.006
	bell_vel += (-(bell_angle - target) * 2.6 - bell_vel * 0.35) * delta
	bell_angle += bell_vel * delta
	bell_pivot.rotation = bell_angle
	_update_rope()
	for i in candles.size():
		var g: Sprite2D = candles[i]
		g.modulate.a = 0.32 + 0.1 * sin(t * 7.0 + i * 2.1) + randf() * 0.05
	glass_glow.modulate.a = 0.1 + 0.05 * sin(t * 0.5)
	for n in scene_root.get_children():
		if n.has_meta("ray"):
			n.modulate.a = 0.18 + 0.1 * sin(t * 0.3 + int(n.get_meta("ray")) * 1.7)
	fog.region_rect = Rect2(t * 6.0, 0, vs.x + 2, 216)
	fog.position = Vector2(0, vs.y - 216)
	if _sel_glow.get_parent() and menu:
		var f := get_viewport().gui_get_focus_owner()
		if f and f.get_parent() == menu:
			var target_p: Vector2 = f.global_position + Vector2(10, f.size.y * 0.5)
			_sel_glow.position = _sel_glow.position.lerp(target_p, min(1.0, delta * 12.0))
			_sel_glow.modulate.a = 0.28 + 0.06 * sin(t * 4.0)
		else:
			_sel_glow.modulate.a = 0.0

func _on_resize() -> void:
	vs = get_viewport().get_visible_rect().size
	for L in _layers:
		if L.node == bell_pivot:
			L.anchor = _bell_home()

# ================================================================== UI
func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UiTheme.theme()
	layer.add_child(ui)
	# a soft shadow on the left so the title and menu read over the cathedral
	var g := Gradient.new()
	g.set_color(0, Color(0.01, 0.01, 0.02, 0.82)); g.set_color(1, Color(0.01, 0.01, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 64; gt.height = 4
	var shade := TextureRect.new()
	shade.name = "Shade"
	shade.texture = gt
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.anchor_bottom = 1.0
	shade.offset_right = 200
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(shade)
	ui.add_child(_sel_glow)
	title = TextureRect.new()
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	title.modulate.a = 0.0
	ui.add_child(title)
	menu = VBoxContainer.new()
	menu.add_theme_constant_override("separation", 2)
	menu.modulate.a = 0.0
	ui.add_child(menu)
	_foot = UiTheme.label("", Color(0.55, 0.5, 0.52))
	_foot.anchor_left = 1.0; _foot.anchor_right = 1.0; _foot.anchor_top = 1.0; _foot.anchor_bottom = 1.0
	_foot.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ui.add_child(_foot)
	_build_menu()

func _menu_button(text: String, cb: Callable, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(118 if UiTheme.is_ka() else 104, 17)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 12
	var hi := StyleBoxFlat.new()
	hi.bg_color = Color(0.85, 0.62, 0.25, 0.16)
	hi.border_width_left = 2
	hi.border_color = Color(0.95, 0.8, 0.45, 0.9)
	hi.content_margin_left = 16
	for st in ["normal", "disabled"]:
		b.add_theme_stylebox_override(st, empty)
	for st in ["hover", "focus", "pressed"]:
		b.add_theme_stylebox_override(st, hi)
	b.add_theme_color_override("font_color", Color(0.82, 0.78, 0.7))
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.37, 0.38))
	b.disabled = not enabled
	b.focus_entered.connect(func():
		Audio.sfx("ui_move", 0.05, -6.0))
	b.mouse_entered.connect(func():
		_safe_focus(b))
	b.pressed.connect(func():
		if _busy: return
		Audio.sfx("menu_select", 0.0, -4.0)
		Game.haptic(10)
		# a brief golden pulse on the chosen line
		var tw := create_tween()
		tw.tween_property(b, "modulate", Color(1.6, 1.4, 1.0), 0.06)
		tw.tween_property(b, "modulate", Color.WHITE, 0.25)
		cb.call())
	return b

func _build_menu() -> void:
	for c in menu.get_children():
		menu.remove_child(c)
		c.queue_free()
	var cont := _menu_button("CONTINUE", Game.continue_game, Game.has_save())
	menu.add_child(cont)
	var ng := _menu_button("NEW GAME", _new_game)
	menu.add_child(ng)
	menu.add_child(_menu_button("CHAPTER REPLAY", _chapter_replay))
	if OS.is_debug_build():
		menu.add_child(_menu_button("TEST SELECT", _test_select))
	menu.add_child(_menu_button("SETTINGS", _settings))
	menu.add_child(_menu_button("CREDITS", _credits))
	menu.add_child(_menu_button("EXIT", func(): Game.quit_game()))
	_safe_focus.call_deferred(cont if Game.has_save() else ng)
	_place_ui()

func _place_ui() -> void:
	var m := UiTheme.safe_margins(get_viewport())
	var left: float = 16.0 + m.x
	title.position = Vector2(left, 8)
	title.size = title.texture.get_size() if title.texture else Vector2.ZERO
	var n := menu.get_child_count()
	var h := n * 17.0 + (n - 1) * 2.0
	menu.position = Vector2(left - 4, vs.y - 10 - h)
	menu.size = Vector2(130, h)
	_foot.offset_right = -6 - m.z
	_foot.offset_bottom = -3
	_foot.offset_top = -16

func _apply_lang_visuals() -> void:
	var ka := UiTheme.is_ka()
	title.texture = load("res://assets/v4/title_small_ka.png" if ka else "res://assets/v4/title_small_en.png")
	_foot.text = tr("VERSION %s — an original game") % Game.VERSION_NAME
	_foot.add_theme_font_size_override("font_size", UiTheme.fs(10))
	_place_ui()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if _busy:
			_skip_sequence()
		elif overlay:
			_close_overlay()
		else:
			Game.quit_game()

## Language switched in Settings: rebuild every visible text immediately (no restart).
func _on_settings_changed() -> void:
	if UiTheme.lang() == _lang:
		return
	_lang = UiTheme.lang()
	_apply_lang_visuals()
	if overlay and _overlay_kind == "settings":
		_settings()
	else:
		_build_menu()

# ================================================================== overlays
func _overlay(content: Control, heading: String, w := 300.0, h := 196.0) -> void:
	if overlay:
		overlay.queue_free()
	overlay = PanelContainer.new()
	overlay.anchor_left = 0.5; overlay.anchor_right = 0.5; overlay.anchor_top = 0.5; overlay.anchor_bottom = 0.5
	var ka := UiTheme.is_ka()
	var hw: float = min(w * 0.5 + (16.0 if ka else 0.0), vs.x * 0.5 - 8.0)
	overlay.offset_left = -hw; overlay.offset_right = hw
	overlay.offset_top = -h * 0.5; overlay.offset_bottom = h * 0.5
	var v := VBoxContainer.new()
	overlay.add_child(v)
	v.add_child(UiTheme.label(heading, Color(0.93, 0.82, 0.48)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(content)
	v.add_child(sc)
	var back := UiTheme.button("Back", _close_overlay)
	v.add_child(back)
	ui.add_child(overlay)
	menu.visible = false
	overlay.modulate.a = 0.0
	overlay.scale = Vector2(0.96, 0.96)
	overlay.pivot_offset = Vector2(hw, h * 0.5)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(overlay, "modulate:a", 1.0, 0.18)
	tw.tween_property(overlay, "scale", Vector2.ONE, 0.18)
	_focus_first.call_deferred(content, back)

func _focus_first(content: Control, fallback: Control) -> void:
	for c in content.find_children("*", "Button", true, false):
		if not (c as Button).disabled:
			_safe_focus(c)
			return
	_safe_focus(fallback)

## Focus only what can still take it (a menu rebuilt in the same frame, or the bell sequence's locked buttons).
func _safe_focus(c: Control) -> void:
	if is_instance_valid(c) and c.is_inside_tree() and c.focus_mode != Control.FOCUS_NONE and c.is_visible_in_tree() \
			and not (c is BaseButton and (c as BaseButton).disabled) and not _busy:
		c.grab_focus()

func _close_overlay() -> void:
	if overlay:
		overlay.queue_free()
		overlay = null
	_overlay_kind = ""
	menu.visible = true
	_build_menu()
	Audio.sfx("ui_back")

func _settings() -> void:
	_overlay(SettingsPanel.new(), "Settings", 300, 200)
	_overlay_kind = "settings"

func _credits() -> void:
	_overlay_kind = "credits"
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(280, 0)
	l.text = tr(CREDITS)
	_overlay(l, "Credits", 310, 196)

func _confirm(text: String, yes: Callable) -> void:
	var v := VBoxContainer.new()
	var l := UiTheme.label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(250, 0)
	v.add_child(l)
	v.add_child(UiTheme.button("Yes, begin anew", yes))
	_overlay(v, "New Game", 290, 120)

# ------------------------------------------------------------------ chapter replay
func _row(v: VBoxContainer, text: String, cb: Callable, enabled: bool, note := "") -> void:
	var b := UiTheme.button(text if enabled else "%s  —  %s" % [tr(text), tr("locked")], cb)
	b.custom_minimum_size = Vector2(0, 18)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.clip_text = true
	v.add_child(b)
	if note != "":
		var l := UiTheme.label(note, Color(0.6, 0.57, 0.55))
		v.add_child(l)

func _section(v: VBoxContainer, text: String) -> void:
	var l := UiTheme.label(text, Color(0.93, 0.82, 0.48))
	v.add_child(l)

func _chapter_replay() -> void:
	_overlay_kind = "replay"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var info := UiTheme.label("Replays never change your saved pilgrimage.", Color(0.62, 0.6, 0.58))
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info)
	_section(v, "CHAPTERS")
	for c in Chapters.CHAPTERS:
		var ok := Game.is_unlocked("regions", c.id)
		var label := "%s. %s" % [c.num, tr(c.name)]
		_row(v, label, func(): _start_chapter(c), ok)
	_section(v, "GUARDIANS")
	for b in Chapters.BOSSES:
		var ok := Game.is_unlocked("bosses", b.id)
		_row(v, b.name, func(): _start_boss(b), ok)
	_section(v, "FILMS")
	for f in Chapters.FILMS:
		var ok := Game.is_unlocked("films", f.id)
		_row(v, f.name, func(): _play_film(f.id), ok)
	_overlay(v, "Chapter Replay", 320, 200)

func _start_chapter(c: Dictionary) -> void:
	_busy = true
	await _dip()
	Game.start_sandbox("%s. %s" % [c.num, tr(c.name)], Chapters.chapter_state(c))

func _start_boss(b: Dictionary) -> void:
	_busy = true
	await _dip()
	Game.start_sandbox(tr(b.name), Chapters.boss_state(b))

func _play_film(id: String) -> void:
	_busy = true
	await _dip()
	Game.play_film(id)

func _dip() -> void:
	var r := ColorRect.new()
	r.color = Color(0, 0, 0, 0)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.add_child(r)
	Audio.stop_music(0.5)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 1.0, 0.45)
	await tw.finished

# ------------------------------------------------------------------ debug test select
func _test_select() -> void:
	if not OS.is_debug_build():
		return
	_overlay_kind = "test"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	var info := UiTheme.label("DEBUG BUILD ONLY — nothing here is saved.", Color(0.9, 0.5, 0.45))
	v.add_child(info)
	_section(v, "REGIONS")
	for c in Chapters.CHAPTERS:
		_row(v, "%s. %s" % [c.num, tr(c.name)], func(): _start_chapter(c), true)
	_section(v, "GUARDIANS")
	for b in Chapters.BOSSES:
		_row(v, b.name, func(): _start_boss(b), true)
	_section(v, "CHECKPOINTS / ROOMS")
	var Rooms = load("res://scripts/data/rooms.gd")
	for rid in Rooms.ROOMS.keys():
		var has_vigil: bool = "C" in "".join(Rooms.ROOMS[rid].rows)
		var label: String = "%s%s" % [tr(Rooms.ROOMS[rid].name), tr("  (Vigil)") if has_vigil else ""]
		_row(v, label, func(): _start_room(rid), true)
	_section(v, "FILMS")
	for f in Chapters.FILMS:
		_row(v, f.name, func(): _play_film(f.id), true)
	_overlay(v, "Test Select", 320, 200)

func _start_room(rid: String) -> void:
	var Rooms = load("res://scripts/data/rooms.gd")
	_busy = true
	await _dip()
	Game.start_sandbox(tr(Rooms.ROOMS[rid].name), Chapters.room_state(rid))

# ================================================================== NEW GAME: the bell is rung
func _new_game() -> void:
	if Game.has_save():
		_confirm("Begin anew? Your current pilgrimage will be lost.", func():
			Game.delete_save()
			_bell_sequence())
	else:
		_bell_sequence()

func _skip_sequence() -> void:
	if _seq_skipped:
		return
	_seq_skipped = true
	Audio.sfx("ui_back")
	Game.new_game()

func _wait(s: float) -> void:
	if _seq_skipped:
		return
	await get_tree().create_timer(s).timeout

## The camera draws close, the scene quiets; a hand in a ragged sleeve rises from the foreground,
## grips the rope and pulls. The Mourning Bell swings with all its weight — a toll, a choir, golden
## rings of sound, dust from the vault — and the light carries us into the opening film.
func _bell_sequence() -> void:
	if _busy:
		return
	_busy = true
	if overlay:
		overlay.queue_free(); overlay = null
	menu.visible = true
	for b in menu.get_children():
		(b as Button).focus_mode = Control.FOCUS_NONE
	_skip_btn = UiTheme.button("Skip  >>", _skip_sequence)
	_skip_btn.custom_minimum_size = Vector2(64, 18)
	_skip_btn.anchor_left = 1.0; _skip_btn.anchor_right = 1.0
	_skip_btn.offset_left = -104 if UiTheme.is_ka() else -76
	_skip_btn.offset_right = -6; _skip_btn.offset_top = 2; _skip_btn.offset_bottom = 20
	_skip_btn.modulate.a = 0.75
	_skip_btn.focus_mode = Control.FOCUS_NONE
	ui.add_child(_skip_btn)
	# 1. quiet: the menu and the music withdraw; the camera approaches the bell
	Audio.stop_music(2.0)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(menu, "modulate:a", 0.0, 0.6)
	tw.tween_property(title, "modulate:a", 0.0, 0.9)
	tw.tween_property(_foot, "modulate:a", 0.0, 0.6)
	tw.tween_property(ui.get_node("Shade"), "modulate:a", 0.0, 1.0)
	cam_override = true
	var bh := _bell_home()
	var focus := Vector2(bh.x + 70 - vs.x * 0.5, 58)
	var ct := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ct.tween_property(self, "cam", focus, 2.6)
	ct.tween_property(self, "zoom", 1.3, 2.6)
	await _wait(2.65)
	if _seq_skipped: return
	# 2. the pilgrim's arm emerges from the lower foreground
	var arm := Sprites.make("v4arm", "arm")
	arm.pause()
	arm.frame = 0
	arm.z_index = 30
	arm.scale = Vector2(1.5, 1.5)
	var arm_layer := CanvasLayer.new()
	arm_layer.layer = 4
	add_child(arm_layer)
	arm_layer.add_child(arm)
	var rope_screen := _rope_point_on_screen(0.62)
	var hand_off := Vector2(116 - 88, 26 - 140) * 1.5     # hand position relative to the sprite origin
	var arm_end := rope_screen - hand_off + Vector2(-6, 10)
	arm.position = arm_end + Vector2(40, 170)
	var at := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	at.tween_property(arm, "position", arm_end, 1.6)
	Audio.sfx("dodge", 0.0, -14.0)
	await _wait(1.5)
	if _seq_skipped: return
	# 3. the hand closes on the rope
	arm.frame = 1
	await _wait(0.25)
	arm.frame = 2
	Audio.sfx("rope_creak", 0.0, -4.0)
	Game.haptic(15)
	await _wait(0.6)
	if _seq_skipped: return
	# ...and pulls
	arm.frame = 3
	var pt := create_tween().set_parallel(true).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	pt.tween_property(arm, "position", arm_end + Vector2(-4, 42), 0.55)
	pt.tween_property(self, "rope_pull", 36.0, 0.55)
	await _wait(0.5)
	if _seq_skipped: return
	# 4. the bell answers: weight, a toll, golden waves, dust from the vault, a shudder in the stone
	bell_vel = -0.55
	Audio.sfx("bell_pull", 0.0, 0.0)
	Game.haptic(60)
	_shake = 3.0
	var gt := create_tween()
	gt.tween_property(bell, "modulate", Color(1.7, 1.45, 1.0), 0.08)
	gt.tween_property(bell, "modulate", Color.WHITE, 2.2)
	_flash(Color(1.0, 0.85, 0.5, 0.35), 1.2)
	for i in 4:
		_ring(i * 0.28)
	_dust_fall()
	var rt := create_tween()
	rt.tween_property(self, "rope_pull", 0.0, 1.2).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	var ot := create_tween()
	ot.tween_interval(0.4)
	ot.tween_property(arm, "modulate:a", 0.0, 1.0)
	await _wait(1.6)
	if _seq_skipped: return
	_shake = 1.5
	# 5. the toll carries us: the camera rises into the bell's mouth of light, gold to black
	var ct2 := create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
	ct2.tween_property(self, "cam", Vector2(bh.x - vs.x * 0.5, 120), 3.0)
	ct2.tween_property(self, "zoom", 1.9, 3.0)
	var white := ColorRect.new()
	white.color = Color(1.0, 0.88, 0.6, 0.0)
	white.set_anchors_preset(Control.PRESET_FULL_RECT)
	white.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(white)
	var wt := create_tween()
	wt.tween_interval(1.2)
	wt.tween_property(white, "color:a", 1.0, 1.6)
	wt.tween_property(white, "color", Color(0, 0, 0, 1), 1.2)
	await _wait(4.0)
	if _seq_skipped: return
	_seq_skipped = true
	Game.new_game()

func _rope_point_on_screen(k: float) -> Vector2:
	var i := int(clamp(k * 8.0, 0, 8))
	var local: Vector2 = rope.get_point_position(i)
	# where the rope is drawn once the camera has arrived (scene layers have their own transforms)
	return bell_pivot.get_global_transform_with_canvas() * local

func _flash(c: Color, time: float) -> void:
	var r := ColorRect.new()
	r.color = c
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(r)
	var tw := create_tween()
	tw.tween_property(r, "color:a", 0.0, time)
	tw.tween_callback(r.queue_free)

## An expanding ring of golden sound around the bell's mouth.
func _ring(delay: float) -> void:
	var ring := Node2D.new()
	ring.z_index = 6
	bell_pivot.add_child(ring)
	ring.position = Vector2(0, 150)
	var data := {"r": 10.0, "a": 0.9}
	ring.draw.connect(func():
		ring.draw_arc(Vector2.ZERO, data.r, 0, TAU, 48, Color(1.0, 0.82, 0.45, data.a), 2.0)
		ring.draw_arc(Vector2.ZERO, data.r * 0.92, 0, TAU, 48, Color(1.0, 0.95, 0.8, data.a * 0.5), 1.0))
	var tw := create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float):
		data.r = 10.0 + v * 210.0
		data.a = 0.9 * (1.0 - v)
		ring.queue_redraw(), 0.0, 1.0, 1.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(ring.queue_free)

func _dust_fall() -> void:
	var p := CPUParticles2D.new()
	p.one_shot = true
	p.emitting = true
	p.amount = 80
	p.lifetime = 2.5
	p.explosiveness = 0.7
	p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	p.emission_rect_extents = Vector2(vs.x * 0.6, 4)
	p.position = Vector2(vs.x * 0.5, -4)
	p.direction = Vector2(0, 1)
	p.spread = 15
	p.gravity = Vector2(0, 60)
	p.initial_velocity_min = 10
	p.initial_velocity_max = 40
	p.color = Color(0.85, 0.8, 0.7, 0.8)
	p.z_index = 12
	scene_root.add_child(p)

const CREDITS := """THE LAST HYMN

An original pixel-art metroidvania about memory, grief and love.

Story, world & characters — original.
Pixel art — generated by a custom procedural pixel-art pipeline (tools/art).
Music & sound — composed and synthesized from scratch (tools/audio).
Fonts — "Vigil", a hand-built bitmap font; Georgian: DejaVu Sans (free licence, see assets/fonts).
Engine — Godot Engine 4 (MIT licence).

For everyone who still hums a song for someone no one else remembers."""
