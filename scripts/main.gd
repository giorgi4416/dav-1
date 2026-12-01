extends Node
## Title screen: animated rain-soaked parish, the pilgrim, the logo, and the menu.

var ui: Control
var menu: VBoxContainer
var overlay: PanelContainer
var bg: Array = []
var t := 0.0
var logo: TextureRect
var ilyan: AnimatedSprite2D
var world2d: Node2D
var _foot: Label
var _lang := ""
var _overlay_kind := ""

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if "autotest" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/autotest.gd").new())
		return
	if "bossrespawn" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/bossrespawn.gd").new())
		return
	if "checkpoint" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/checkpoint.gd").new())
		return
	if "shots_ka" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/shots_ka.gd").new())
		return
	if "sweep" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/sweep.gd").new())
		return
	if "doors" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/doors.gd").new())
		return
	if "shots_prologue" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/shots_prologue.gd").new())
		return
	if "shots" in args and not Engine.has_meta("test_started"):
		Engine.set_meta("test_started", true)
		add_child(load("res://tests/shots.gd").new())
	Game.in_gameplay = false
	Game.world = null
	get_tree().paused = false
	Engine.time_scale = 1.0
	var bgl := CanvasLayer.new()
	bgl.layer = -5
	add_child(bgl)
	for i in 3:
		var s := Sprite2D.new()
		s.texture = load("res://assets/bg/parish_%d.png" % i)
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		bgl.add_child(s)
		bg.append(s)
	world2d = Node2D.new()
	bgl.add_child(world2d)
	var rain := CPUParticles2D.new()
	rain.amount = 120
	rain.lifetime = 1.1
	rain.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	rain.emission_rect_extents = Vector2(320, 4)
	rain.position = Vector2(240, -10)
	rain.direction = Vector2(-0.15, 1)
	rain.spread = 2
	rain.gravity = Vector2.ZERO
	rain.initial_velocity_min = 260
	rain.initial_velocity_max = 320
	rain.color = Color(0.62, 0.66, 0.78, 0.5)
	var img := Image.create(1, 4, false, Image.FORMAT_RGBA8)
	img.fill(Color.WHITE)
	rain.texture = ImageTexture.create_from_image(img)
	world2d.add_child(rain)
	ilyan = Sprites.make("ilyan", "idle")
	world2d.add_child(ilyan)
	var light := RoomBuilder.make_light("light_warm", Vector2.ZERO, 1.2, 0.4)
	light.name = "BoxLight"
	world2d.add_child(light)
	var bell := RoomBuilder.make_light("light_pale", Vector2.ZERO, 3.5, 0.18)
	bell.name = "BellGlow"
	world2d.add_child(bell)
	# UI
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UiTheme.theme()
	layer.add_child(ui)
	logo = TextureRect.new()
	logo.texture = load("res://assets/ui/logo.png")
	logo.anchor_left = 0.5; logo.anchor_right = 0.5
	logo.offset_left = -logo.texture.get_width() / 2.0
	logo.offset_top = 18
	logo.modulate.a = 0.0
	ui.add_child(logo)
	menu = VBoxContainer.new()
	menu.anchor_left = 0.5; menu.anchor_right = 0.5; menu.anchor_top = 1.0; menu.anchor_bottom = 1.0
	menu.offset_left = -70; menu.offset_right = 70; menu.offset_top = -132; menu.offset_bottom = -10
	menu.alignment = BoxContainer.ALIGNMENT_END
	menu.modulate.a = 0.0
	ui.add_child(menu)
	_build_menu()
	var foot := UiTheme.label("THE LAST HYMN — ALPHA 0.3.1  ·  an original game", Color(0.5, 0.47, 0.5))
	foot.anchor_top = 1.0; foot.anchor_bottom = 1.0; foot.offset_top = -12; foot.offset_left = 6
	ui.add_child(foot)
	Audio.music("title", 2.0)
	# language switch in Settings rebuilds the visible menu text instantly
	_foot = foot
	_lang = UiTheme.lang()
	_apply_lang_visuals()
	Game.settings_changed.connect(_on_settings_changed)
	var tw := create_tween()
	tw.tween_interval(0.6)
	tw.tween_property(logo, "modulate:a", 1.0, 2.0)
	tw.tween_property(menu, "modulate:a", 1.0, 0.8)
	get_viewport().size_changed.connect(_place)
	_place()

func _build_menu() -> void:
	for c in menu.get_children():
		c.queue_free()
	if Game.has_save():
		var b := UiTheme.button("Continue", Game.continue_game)
		menu.add_child(b)
		b.grab_focus.call_deferred()
	var nb := UiTheme.button("New Game", _new_game)
	menu.add_child(nb)
	if not Game.has_save():
		nb.grab_focus.call_deferred()
	if Game.has_save() or Game.seen("prologue"):
		menu.add_child(UiTheme.button("Prologue", Game.replay_prologue))
	menu.add_child(UiTheme.button("Settings", _settings))
	menu.add_child(UiTheme.button("Credits", _credits))

func _place() -> void:
	var vs := get_viewport().get_visible_rect().size
	ilyan.position = Vector2(vs.x * 0.22, vs.y - 22)
	world2d.get_node("BoxLight").position = ilyan.position + Vector2(4, -20)
	world2d.get_node("BellGlow").position = Vector2(vs.x * 0.55, vs.y * 0.45)

func _process(delta: float) -> void:
	if bg.is_empty():
		return
	t += delta
	var vs := get_viewport().get_visible_rect().size
	for i in 3:
		var s: Sprite2D = bg[i]
		s.region_rect = Rect2(t * (3.0 + i * 6.0), 0, vs.x + 2, 216)
		s.position.y = vs.y - 216
	var gl: Sprite2D = world2d.get_node("BellGlow")
	gl.modulate.a = 0.12 + 0.08 * sin(t * 0.8)

func _notification(what: int) -> void:
	# Android back on the title screen: close an overlay, or leave the game
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if overlay:
			overlay.queue_free(); overlay = null; menu.visible = true; _build_menu()
		else:
			get_tree().quit()

func _new_game() -> void:
	if Game.has_save():
		_confirm("Begin anew? Your current pilgrimage will be lost.", func():
			Game.delete_save()
			Game.new_game())
	else:
		Game.new_game()

func _overlay(content: Control, title: String) -> void:
	if overlay:
		overlay.queue_free()
	overlay = PanelContainer.new()
	overlay.anchor_left = 0.5; overlay.anchor_right = 0.5; overlay.anchor_top = 0.5; overlay.anchor_bottom = 0.5
	overlay.offset_left = -150; overlay.offset_right = 150; overlay.offset_top = -98; overlay.offset_bottom = 98
	var v := VBoxContainer.new()
	overlay.add_child(v)
	var ka := UiTheme.is_ka()
	overlay.offset_left = -190 if ka else -150; overlay.offset_right = 190 if ka else 150
	overlay.offset_top = -102 if ka else -98; overlay.offset_bottom = 102 if ka else 98
	v.add_child(UiTheme.label(title, Color(0.93, 0.82, 0.48)))
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.add_child(content)
	v.add_child(sc)
	var back := UiTheme.button("Back", func(): overlay.queue_free(); overlay = null; menu.visible = true; _build_menu())
	v.add_child(back)
	ui.add_child(overlay)
	menu.visible = false
	back.grab_focus.call_deferred()

## Logo and footer follow the language (Georgian logo is drawn from Unifont glyphs).
func _apply_lang_visuals() -> void:
	var ka := UiTheme.is_ka()
	logo.texture = load("res://assets/ui/logo_ka.png" if ka else "res://assets/ui/logo.png")
	logo.offset_left = -logo.texture.get_width() / 2.0
	_foot.add_theme_font_size_override("font_size", UiTheme.fs(10))
	_foot.offset_top = -19 if ka else -12
	logo.offset_top = 6 if ka else 18
	menu.add_theme_constant_override("separation", 2 if ka else 4)
	menu.offset_top = -158 if ka else -132
	menu.offset_bottom = -22 if ka else -10

func _settings() -> void:
	_overlay(SettingsPanel.new(), "Settings")
	_overlay_kind = "settings"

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

func _credits() -> void:
	_overlay_kind = "credits"
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(270, 0)
	l.text = tr(CREDITS)
	_overlay(l, "Credits")

func _confirm(text: String, yes: Callable) -> void:
	var v := VBoxContainer.new()
	var l := UiTheme.label(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(260, 0)
	v.add_child(l)
	v.add_child(UiTheme.button("Yes, begin anew", yes))
	_overlay(v, "New Game")

const CREDITS := """THE LAST HYMN

An original pixel-art metroidvania about memory, grief and love.

Story, world & characters — original.
Pixel art — generated by a custom procedural pixel-art pipeline (tools/art).
Music & sound — composed and synthesized from scratch (tools/audio).
Font — "Vigil", hand-built bitmap font; Georgian: GNU Unifont (SIL OFL 1.1).
Engine — Godot Engine 4 (MIT licence).

For everyone who still hums a song for someone no one else remembers."""
