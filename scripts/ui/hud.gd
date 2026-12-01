extends CanvasLayer
class_name Hud
## In-game HUD: life ribbon, resonance pips, music-box charges, boss bar, cards and toasts.

var draw: Control
var _toasts: Array = []
var _card := {"a": 0.0}
var _card_text := ["", ""]
var _boss_name := ""
var _boss_frac := 0.0
var _boss_trail := 0.0
var _boss_show := 0.0
var _boss_target_show := 0.0
var _saved_t := 0.0
var _res_flash := 0.0
var _parry_t := 0.0
var _hp_trail := 6.0
var _interact: Node = null
var _tex := {}
var margins := Vector4.ZERO
var font: Font
var _objective := ""
var _obj_t := 0.0
var _hint := ""
var _hint_t := 0.0

func _ready() -> void:
	layer = 10
	font = UiTheme.font()
	for k in ["bar_frame", "bar_health", "bar_res", "bar_trail", "flask_full", "flask_empty", "boss_frame"]:
		_tex[k] = load("res://assets/ui/%s.png" % k)
	draw = Control.new()
	draw.set_anchors_preset(Control.PRESET_FULL_RECT)
	draw.mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.draw.connect(_on_draw)
	add_child(draw)
	get_viewport().size_changed.connect(func(): margins = UiTheme.safe_margins(get_viewport()))
	margins = UiTheme.safe_margins(get_viewport())

func refresh() -> void:
	draw.queue_redraw()

## Show the current goal for a few seconds (on room entry, after story beats, or when it changes).
func refresh_objective(force := false) -> void:
	var o := Game.objective()
	if o != _objective or force:
		_objective = o
		_obj_t = 7.0
	draw.queue_redraw()

## One short contextual tutorial line, bottom-centre between the thumbs.
func hint(text: String, time := 6.0) -> void:
	_hint = text
	_hint_t = time

func toast(text: String, time := 2.5) -> void:
	_toasts.append({"text": text, "t": time, "max": time})
	if _toasts.size() > 3:
		_toasts.pop_front()

func region_card(numeral: String, title: String) -> void:
	_card_text = [numeral, title]
	_card.a = 4.0

func room_name(_n: String) -> void:
	pass

func save_indicator() -> void:
	_saved_t = 2.0

func flash_resonance() -> void:
	_res_flash = 0.6

func parry_prompt() -> void:
	_parry_t = 0.7

func set_interact(n: Node) -> void:
	_interact = n
	var w = Game.world
	if w and w.touch:
		w.touch.set_interact(n)

func boss_bar(name: String, frac: float, show: bool) -> void:
	_boss_name = name
	_boss_frac = frac
	_boss_target_show = 1.0 if show else 0.0

func _process(delta: float) -> void:
	var dirty := Game.world != null and Game.seen("opening")
	for t in _toasts:
		t.t -= delta
	if _toasts.size() > 0:
		dirty = true
		_toasts = _toasts.filter(func(t): return t.t > 0)
	if _card.a > 0:
		_card.a -= delta
		dirty = true
	if _saved_t > 0:
		_saved_t -= delta; dirty = true
	if _res_flash > 0:
		_res_flash -= delta; dirty = true
	if _parry_t > 0:
		_parry_t -= delta; dirty = true
	if _obj_t > 0:
		_obj_t -= delta; dirty = true
	if _hint_t > 0:
		_hint_t -= delta; dirty = true
	_boss_show = move_toward(_boss_show, _boss_target_show, delta * 2.0)
	_boss_trail = move_toward(_boss_trail, _boss_frac, delta * 0.4) if _boss_trail > _boss_frac else _boss_frac
	if _boss_show > 0:
		dirty = true
	var p = Game.world.player if Game.world else null
	if p:
		var target := float(p.hp)
		if _hp_trail > target:
			_hp_trail = move_toward(_hp_trail, target, delta * 3.0)
			dirty = true
		else:
			_hp_trail = target
	if dirty or Game.settings.show_fps:
		draw.queue_redraw()

func _text(pos: Vector2, s: String, col := Color(0.92, 0.89, 0.8), size := 10, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	draw.draw_string(font, pos + Vector2(1, 1), s, align, width, size, Color(0, 0, 0, col.a * 0.8))
	draw.draw_string(font, pos, s, align, width, size, col)

func _draw_compass(vs: Vector2) -> void:
	var w = Game.world
	var pt = w.compass_point()
	if pt == null:
		return
	var cam: Vector2 = w.camera.get_screen_center_position()
	var sp: Vector2 = pt - cam + vs * 0.5
	var bob := sin(Time.get_ticks_msec() / 260.0) * 2.0
	var gold := Color(0.95, 0.82, 0.45, 0.9)
	var inner := Rect2(Vector2(24, 50 + margins.y), vs - Vector2(48, 100 + margins.y))
	var dir: Vector2
	var at: Vector2
	if inner.has_point(sp):
		# goal on screen: chevron hovering above it, pointing down
		dir = Vector2.DOWN
		at = sp + Vector2(0, -18 + bob)
		if (w.player.global_position - pt).length() < 40:
			return
	else:
		var c := vs * 0.5
		dir = (sp - c).normalized()
		at = c + dir * 1000.0
		at.x = clamp(at.x, inner.position.x, inner.end.x)
		at.y = clamp(at.y, inner.position.y, inner.end.y)
		at += dir * bob
	var side := Vector2(-dir.y, dir.x)
	var pts := PackedVector2Array([at + dir * 9, at - dir * 4 + side * 8, at - dir * 1, at - dir * 4 - side * 8])
	draw.draw_colored_polygon(pts, Color(0.05, 0.03, 0.06, 0.65))
	var pts2 := PackedVector2Array([at + dir * 8, at - dir * 3 + side * 6.5, at, at - dir * 3 - side * 6.5])
	draw.draw_colored_polygon(pts2, gold)

func _on_draw() -> void:
	var vs := draw.size
	var p = Game.world.player if Game.world else null
	if p == null:
		return
	var hidden: bool = Game.world.cutscene.running and Game.world.cutscene.hide_hud
	var ox := 6.0 + margins.x
	var oy := 5.0 + margins.y
	if not hidden:
		# life ribbon: one 4px wax segment per point of life, framed by bronze
		var hpmax := int(Game.state.hp_max)
		var seg := 10.0
		var w := hpmax * seg
		var frame: Texture2D = _tex.bar_frame
		draw.draw_texture_rect(frame, Rect2(ox, oy, w + 8, 14), false)
		for i in hpmax:
			var r := Rect2(ox + 4 + i * seg + 1, oy + 4, seg - 2, 6)
			if i < p.hp:
				draw.draw_texture_rect(_tex.bar_health, r, false)
			elif i < _hp_trail:
				draw.draw_texture_rect(_tex.bar_trail, r, false, Color(1, 1, 1, 0.8))
			else:
				draw.draw_rect(r, Color(0.15, 0.1, 0.12, 0.9))
		# resonance pips
		var rm := int(Game.state.res_max)
		for i in rm:
			var c := Vector2(ox + 8 + i * 9, oy + 21)
			var fill: float = clamp(p.resonance - i, 0.0, 1.0)
			draw.draw_circle(c, 3.5, Color(0.08, 0.06, 0.1, 0.9))
			draw.draw_arc(c, 3.5, 0, TAU, 12, Color(0.65, 0.5, 0.25), 1.0)
			if fill > 0:
				var col := Color(0.53, 0.93, 0.9) if fill >= 1.0 else Color(0.3, 0.6, 0.6)
				draw.draw_circle(c, 2.5 * fill, col)
		if _res_flash > 0 and int(_res_flash * 10) % 2 == 0:
			_text(Vector2(ox + 8 + rm * 9 + 2, oy + 25), "no resonance", Color(0.8, 0.4, 0.4))
		# music box charges
		for i in int(Game.state.flasks_max):
			var t: Texture2D = _tex.flask_full if i < p.flasks else _tex.flask_empty
			draw.draw_texture(t, Vector2(ox + w + 14 + i * 13, oy + 1))
	# objective — a small quiet line under the HUD, fades after a few seconds
	if not hidden and _objective != "" and Game.seen("opening"):
		# fresh objectives shine for a few seconds, then settle into a quiet always-on line
		var ao: float = 0.55 + 0.45 * clamp(min(_obj_t, 7.0 - _obj_t) * 2.0, 0.0, 1.0)
		var ow := font.get_string_size(_objective, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		draw.draw_rect(Rect2(ox - 2, oy + 28, ow + 14, 13), Color(0.03, 0.02, 0.04, 0.6 * ao))
		draw.draw_rect(Rect2(ox - 2, oy + 28, 2, 13), Color(0.93, 0.82, 0.48, ao))
		_text(Vector2(ox + 4, oy + 38), _objective, Color(0.95, 0.9, 0.78, ao))
	# objective compass: a small bobbing chevron toward the goal (or the exit that leads to it)
	if not hidden and Game.seen("opening") and not Game.world.dialogue.visible:
		_draw_compass(vs)
	# contextual hint
	var dlg: bool = Game.world.dialogue.visible
	if not hidden and not dlg and _hint_t > 0 and _hint != "":
		var ah: float = clamp(min(_hint_t, 6.0) * 2.0, 0.0, 1.0)
		var hw := font.get_string_size(_hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var hy := vs.y * 0.62
		var hr := Rect2((vs.x - hw) * 0.5 - 10, hy - 11, hw + 20, 16)
		draw.draw_rect(hr, Color(0.05, 0.03, 0.06, 0.78 * ah))
		draw.draw_rect(Rect2(hr.position.x, hr.position.y, hr.size.x, 1), Color(0.65, 0.5, 0.25, ah))
		draw.draw_rect(Rect2(hr.position.x, hr.end.y - 1, hr.size.x, 1), Color(0.65, 0.5, 0.25, ah))
		_text(Vector2(0, hy + 1), _hint, Color(0.93, 0.82, 0.48, ah), 10, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# boss bar
	if _boss_show > 0:
		var bw := 260.0
		var bx := (vs.x - bw) * 0.5
		var by := vs.y - 26.0 - margins.w
		var a := _boss_show
		_text(Vector2(bx + 6, by - 3), _boss_name, Color(0.93, 0.82, 0.48, a))
		draw.draw_texture(_tex.boss_frame, Vector2(bx, by), Color(1, 1, 1, a))
		draw.draw_rect(Rect2(bx + 6, by + 3, 248 * _boss_trail, 6), Color(0.93, 0.82, 0.48, a * 0.8))
		draw.draw_rect(Rect2(bx + 6, by + 3, 248 * _boss_frac, 6), Color(0.66, 0.2, 0.23, a))
		draw.draw_rect(Rect2(bx + 6, by + 3, 248 * _boss_frac, 1), Color(0.88, 0.42, 0.42, a))
	# region card
	if _card.a > 0:
		var a2: float = clamp(min(_card.a, 4.0 - _card.a) * 1.2, 0.0, 1.0)
		var cy := vs.y * 0.32
		draw.draw_rect(Rect2(0, cy - 14, vs.x, 52), Color(0.02, 0.01, 0.03, 0.45 * a2))
		_text(Vector2(0, cy), _card_text[0], Color(0.93, 0.82, 0.48, a2), 10, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		_text(Vector2(0, cy + 22), _card_text[1], Color(0.95, 0.92, 0.85, a2), 20, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		var lw := 120.0 * a2
		draw.draw_line(Vector2(vs.x * 0.5 - lw, cy + 30), Vector2(vs.x * 0.5 + lw, cy + 30), Color(0.65, 0.5, 0.25, a2))
	# toasts
	var ty := 62.0 + margins.y
	for t in _toasts:
		var a3: float = clamp(min(t.t, t.max - t.t) * 3.0, 0.0, 1.0)
		var sw := font.get_string_size(t.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
		var r2 := Rect2((vs.x - sw) * 0.5 - 8, ty - 10, sw + 16, 15)
		draw.draw_rect(r2, Color(0.05, 0.03, 0.06, 0.75 * a3))
		draw.draw_rect(Rect2(r2.position.x, r2.end.y - 1, r2.size.x, 1), Color(0.65, 0.5, 0.25, a3))
		_text(Vector2(0, ty), t.text, Color(0.95, 0.92, 0.85, a3), 10, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		ty += 18
	if _parry_t > 0:
		_text(Vector2(0, vs.y * 0.3), "PARRY — strike now to riposte", Color(0.93, 0.82, 0.48, clamp(_parry_t * 3, 0, 1)), 10, HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if _saved_t > 0:
		var a4: float = clamp(_saved_t, 0.0, 1.0)
		_text(Vector2(ox, vs.y - 8 - margins.w), "Saved", Color(0.93, 0.82, 0.48, a4))
	if Game.settings.show_fps:
		_text(Vector2(vs.x - 60 - margins.z, 12 + margins.y + 20), "%d fps" % Engine.get_frames_per_second(), Color(0.6, 0.9, 0.6))
