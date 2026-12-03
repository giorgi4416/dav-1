extends RefCounted
class_name UiTheme
## Handcrafted UI theme: the Vigil pixel font plus bronze-trimmed 9-slice panels.

static var _theme: Theme
static var _font: Font
static var _font_ka: FontFile

## Current UI language ("en" / "ka").
static func lang() -> String:
	return String(Game.settings.get("lang", "en"))

static func is_ka() -> bool:
	return lang() == "ka"

## The UI font for the current language: the hand-made "Vigil" pixel font for English, and for ქართული
## a DejaVu Sans subset rendered without antialiasing (crisp 1-bit pixels, natural Georgian letterforms)
## at 11 px — the same visual height as Vigil's 10 px capitals.
static func font() -> Font:
	if is_ka():
		if _font_ka == null:
			_font_ka = load("res://assets/fonts/dejavu_ka.ttf")
			_font_ka.antialiasing = TextServer.FONT_ANTIALIASING_NONE
			_font_ka.hinting = TextServer.HINTING_NORMAL
			_font_ka.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
			_font_ka.generate_mipmaps = false
		return _font_ka
	if _font == null:
		_font = load("res://assets/fonts/vigil.fnt")
	return _font

## Font size for the current language, chosen so Georgian and English look the same height.
static func fs(n: int) -> int:
	if is_ka():
		return 11 if n <= 12 else 20
	return n

## Line height helper for drawn text.
static func lh(n: int) -> float:
	return float(fs(n)) + (2.0 if is_ka() else 1.0)

## Baseline nudge so the TTF sits on the same line as the bitmap font.
static func baseline(n: int) -> float:
	return (1.0 if n <= 12 else 2.0) if is_ka() else 0.0

## Re-point the shared theme at the current language's font (called when the language changes).
static func apply_lang() -> void:
	if _theme == null:
		return
	_theme.default_font = font()
	_theme.default_font_size = fs(10)
	_theme.set_font("normal_font", "RichTextLabel", font())
	_theme.set_font_size("normal_font_size", "RichTextLabel", fs(10))

static func box(path: String, margin := 6) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = load(path)
	sb.texture_margin_left = 8; sb.texture_margin_right = 8
	sb.texture_margin_top = 8; sb.texture_margin_bottom = 8
	sb.content_margin_left = margin; sb.content_margin_right = margin
	sb.content_margin_top = margin - 2; sb.content_margin_bottom = margin - 2
	return sb

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font()
	t.default_font_size = fs(10)
	var gold := Color(0.93, 0.82, 0.48)
	var bone := Color(0.92, 0.89, 0.8)
	t.set_color("font_color", "Label", bone)
	t.set_color("font_color", "Button", bone)
	t.set_color("font_hover_color", "Button", gold)
	t.set_color("font_pressed_color", "Button", gold)
	t.set_color("font_focus_color", "Button", gold)
	t.set_color("font_disabled_color", "Button", Color(0.5, 0.47, 0.45))
	t.set_stylebox("normal", "Button", box("res://assets/ui/button.png", 6))
	t.set_stylebox("hover", "Button", box("res://assets/ui/button_hi.png", 6))
	t.set_stylebox("pressed", "Button", box("res://assets/ui/button_hi.png", 6))
	t.set_stylebox("focus", "Button", box("res://assets/ui/button_hi.png", 6))
	t.set_stylebox("disabled", "Button", box("res://assets/ui/button.png", 6))
	t.set_stylebox("panel", "Panel", box("res://assets/ui/panel.png", 8))
	t.set_stylebox("panel", "PanelContainer", box("res://assets/ui/panel.png", 8))
	var empty := StyleBoxEmpty.new()
	t.set_stylebox("focus", "HSlider", empty)
	t.set_stylebox("slider", "HSlider", box("res://assets/ui/button.png", 2))
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.6, 0.45, 0.2)
	t.set_stylebox("grabber_area", "HSlider", grab)
	t.set_stylebox("grabber_area_highlight", "HSlider", grab)
	var gi := Image.create(6, 12, false, Image.FORMAT_RGBA8)
	gi.fill(Color(0.93, 0.82, 0.48))
	for y in 12:
		gi.set_pixel(0, y, Color(0.42, 0.29, 0.13)); gi.set_pixel(5, y, Color(0.42, 0.29, 0.13))
	var gt := ImageTexture.create_from_image(gi)
	t.set_icon("grabber", "HSlider", gt)
	t.set_icon("grabber_highlight", "HSlider", gt)
	t.set_constant("separation", "VBoxContainer", 4)
	t.set_constant("separation", "HBoxContainer", 4)
	t.set_color("font_color", "RichTextLabel", bone)
	t.set_font("normal_font", "RichTextLabel", font())
	t.set_font_size("normal_font_size", "RichTextLabel", fs(10))
	t.set_color("font_color", "CheckBox", bone)
	t.set_color("font_hover_color", "CheckBox", gold)
	t.set_color("font_pressed_color", "CheckBox", bone)
	t.set_color("font_focus_color", "CheckBox", gold)
	t.set_stylebox("focus", "CheckBox", empty)
	_theme = t
	return t

static func label(text: String, color := Color(0.92, 0.89, 0.8), size := 10) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override("font_color", color)
	l.add_theme_font_size_override("font_size", fs(size))
	return l

static func button(text: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(96, 22)
	b.pressed.connect(func(): Audio.sfx("ui_ok", 0.02, -4.0); cb.call())
	b.focus_mode = Control.FOCUS_ALL
	return b

## Safe-area margins (left, top, right, bottom) in viewport pixels — keeps UI clear of punch-hole cameras and rounded corners.
static func safe_margins(vp: Viewport) -> Vector4:
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return Vector4.ZERO
	var safe := DisplayServer.get_display_safe_area()
	var vs := vp.get_visible_rect().size
	var sx := vs.x / float(win.x)
	var sy := vs.y / float(win.y)
	var l: float = max(0.0, safe.position.x) * sx
	var t: float = max(0.0, safe.position.y) * sy
	var r: float = max(0.0, win.x - safe.end.x) * sx
	var b: float = max(0.0, win.y - safe.end.y) * sy
	if l > vs.x * 0.2 or r > vs.x * 0.2:
		return Vector4.ZERO  # nonsense values on some desktops
	return Vector4(l, t, r, b)
