extends CanvasLayer
class_name TouchControls
## Multi-touch on-screen controls. Drives the same InputMap actions as keyboard/gamepad,
## so every finger is independent: move with the left thumb while attacking/jumping/dodging with the right.

const ICONS := ["attack", "jump", "dodge", "parry", "special", "heal", "interact", "pause"]

var ctl: Control
var buttons: Array = []
var stick := {"touch": -1, "origin": Vector2.ZERO, "vec": Vector2.ZERO, "home": Vector2.ZERO, "radius": 34.0}
var _tex := {}
var _base_up: Texture2D
var _base_down: Texture2D
var _stick_base: Texture2D
var _stick_knob: Texture2D
var _hidden := false
var _interact_node: Node = null
var font: Font:
	get: return UiTheme.font()
var margins := Vector4.ZERO

func _ready() -> void:
	layer = 11
	for k in ICONS:
		_tex[k] = load("res://assets/ui/icon_%s.png" % k)
	_base_up = load("res://assets/ui/btn_up.png")
	_base_down = load("res://assets/ui/btn_down.png")
	_stick_base = load("res://assets/ui/stick_base.png")
	_stick_knob = load("res://assets/ui/stick_knob.png")
	ctl = Control.new()
	ctl.set_anchors_preset(Control.PRESET_FULL_RECT)
	ctl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ctl.draw.connect(_on_draw)
	add_child(ctl)
	get_viewport().size_changed.connect(_layout)
	Game.settings_changed.connect(_layout)
	_layout()

func _layout() -> void:
	margins = UiTheme.safe_margins(get_viewport())
	var vs := get_viewport().get_visible_rect().size
	var s: float = clamp(float(Game.settings.controls_scale), 0.7, 1.4)
	var right := Vector2(vs.x - margins.z, vs.y - margins.w)
	var alt := int(Game.settings.layout) == 1
	# Right-thumb arc. Primary actions (attack/jump) are biggest and nearest the thumb's rest point.
	var defs := [
		["jump", "jump", Vector2(-30, -34), 21.0],
		["attack", "attack", Vector2(-76, -26), 21.0],
		["dodge", "dodge", Vector2(-32, -82), 16.0],
		["parry", "parry", Vector2(-76, -72), 15.0],
		["special", "special", Vector2(-116, -46), 14.0],
		["heal", "heal", Vector2(-114, -88), 12.0],
		["interact", "interact", Vector2(-120, -130), 14.0],
	]
	buttons.clear()
	for d in defs:
		var off: Vector2 = d[2] * s
		if alt and d[0] == "jump":
			off = Vector2(-76, -26) * s
		elif alt and d[0] == "attack":
			off = Vector2(-30, -34) * s
		buttons.append({"id": d[0], "action": d[1], "pos": right + off, "r": d[3] * s, "touch": -1, "flash": 0.0})
	buttons.append({"id": "pause", "action": "", "pos": Vector2(vs.x - 16 - margins.z, 14 + margins.y), "r": 10.0, "touch": -1, "flash": 0.0})
	stick.radius = 34.0 * s
	stick.home = Vector2(margins.x + 58 * s, vs.y - margins.w - 52 * s)
	if stick.touch == -1:
		stick.origin = stick.home
	ctl.queue_redraw()

func _visible_button(b: Dictionary) -> bool:
	match b.id:
		"special": return Game.has_ability("toll_strike")
		"interact": return _interact_node != null
	return true

func set_interact(n: Node) -> void:
	_interact_node = n
	ctl.queue_redraw()

func set_hidden(h: bool) -> void:
	if h == _hidden:
		return
	_hidden = h
	if h:
		release_all()
	ctl.queue_redraw()

func release_all() -> void:
	for b in buttons:
		if b.touch != -1 and b.action != "":
			Input.action_release(b.action)
		b.touch = -1
	stick.touch = -1
	stick.vec = Vector2.ZERO
	stick.origin = stick.home
	_apply_stick()
	ctl.queue_redraw()

func _process(delta: float) -> void:
	var w = Game.world
	var should_hide: bool = w == null or w.cutscene.running or w.dialogue.visible or (w.player and w.player.control_locked)
	set_hidden(should_hide)
	var any := false
	for b in buttons:
		if b.flash > 0:
			b.flash -= delta
			any = true
	if any:
		ctl.queue_redraw()

func _input(event: InputEvent) -> void:
	if _hidden:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_down(event.index, event.position)
		else:
			_touch_up(event.index)
	elif event is InputEventScreenDrag:
		if event.index == stick.touch:
			_stick_move(event.position)

func _touch_down(idx: int, pos: Vector2) -> void:
	# nearest visible button within a forgiving radius wins
	var best = null
	var bd := 1e9
	for b in buttons:
		if not _visible_button(b):
			continue
		var d: float = pos.distance_to(b.pos)
		if d < b.r * 1.55 and d < bd:
			bd = d
			best = b
	if best != null:
		best.touch = idx
		best.flash = 0.15
		Game.haptic(8)
		if best.id == "pause":
			if Game.world:
				Game.world.toggle_pause()
		else:
			Input.action_press(best.action)
		ctl.queue_redraw()
		get_viewport().set_input_as_handled()
		return
	var vs := get_viewport().get_visible_rect().size
	if pos.x < vs.x * 0.45 and stick.touch == -1:
		stick.touch = idx
		stick.origin = stick.home if Game.settings.fixed_stick else pos
		_stick_move(pos)
		get_viewport().set_input_as_handled()

func _touch_up(idx: int) -> void:
	for b in buttons:
		if b.touch == idx:
			b.touch = -1
			if b.action != "":
				Input.action_release(b.action)
			ctl.queue_redraw()
	if stick.touch == idx:
		stick.touch = -1
		stick.vec = Vector2.ZERO
		stick.origin = stick.home
		_apply_stick()
		ctl.queue_redraw()

func _stick_move(pos: Vector2) -> void:
	var d: Vector2 = pos - stick.origin
	var r: float = stick.radius
	if d.length() > r:
		# drag the base along so the thumb never "falls off" the stick
		if not Game.settings.fixed_stick:
			stick.origin = pos - d.normalized() * r
		d = d.normalized() * r
	stick.vec = d / r
	_apply_stick()
	ctl.queue_redraw()

func _apply_stick() -> void:
	var v: Vector2 = stick.vec
	var x := 0.0
	if abs(v.x) > 0.18:
		x = clamp((abs(v.x) - 0.18) / 0.62, 0.0, 1.0) * sign(v.x)
	if x > 0:
		Input.action_press("move_right", x); Input.action_release("move_left")
	elif x < 0:
		Input.action_press("move_left", -x); Input.action_release("move_right")
	else:
		Input.action_release("move_left"); Input.action_release("move_right")
	var vertical: bool = abs(v.y) > 0.6 and abs(v.y) > abs(v.x) * 0.8
	if vertical and v.y < 0:
		Input.action_press("move_up"); Input.action_release("move_down")
	elif vertical and v.y > 0:
		Input.action_press("move_down"); Input.action_release("move_up")
	else:
		Input.action_release("move_up"); Input.action_release("move_down")

func _on_draw() -> void:
	if _hidden:
		return
	var a: float = clamp(float(Game.settings.controls_opacity), 0.15, 1.0)
	# stick
	var r: float = stick.radius
	var base_rect := Rect2(stick.origin - Vector2(r, r) * 1.35, Vector2(r, r) * 2.7)
	ctl.draw_texture_rect(_stick_base, base_rect, false, Color(1, 1, 1, a * (1.0 if stick.touch != -1 else 0.6)))
	var kp: Vector2 = stick.origin + stick.vec * r
	var kr := r * 0.55
	ctl.draw_texture_rect(_stick_knob, Rect2(kp - Vector2(kr, kr), Vector2(kr, kr) * 2), false, Color(1, 1, 1, a))
	# buttons
	for b in buttons:
		if not _visible_button(b):
			continue
		var pressed: bool = b.touch != -1
		var br: float = b.r * (0.92 if pressed else 1.0)
		var tex := _base_down if pressed else _base_up
		var col := Color(1, 1, 1, a)
		if b.id == "special" and Game.world and Game.world.player.resonance < 1.0:
			col = Color(0.6, 0.6, 0.6, a * 0.7)
		if b.id == "heal" and Game.world and Game.world.player.flasks <= 0:
			col = Color(0.6, 0.6, 0.6, a * 0.7)
		if b.id != "pause":
			ctl.draw_texture_rect(tex, Rect2(b.pos - Vector2(br, br), Vector2(br, br) * 2), false, col)
		var ir: float = br * 0.62
		ctl.draw_texture_rect(_tex[b.id], Rect2(b.pos - Vector2(ir, ir), Vector2(ir, ir) * 2), false, col)
		if b.flash > 0:
			ctl.draw_arc(b.pos, br + 2, 0, TAU, 24, Color(0.93, 0.82, 0.48, b.flash * 5 * a), 1.0)
		if b.id == "interact" and _interact_node:
			var t: String = tr(_interact_node.prompt() if _interact_node.has_method("prompt") else "Interact")
			var fsz := UiTheme.fs(10)
			var sw := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz).x
			ctl.draw_string(font, b.pos + Vector2(-sw * 0.5, br + 10 + (4 if UiTheme.is_ka() else 0)), t, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(0.93, 0.82, 0.48, a + 0.2))
