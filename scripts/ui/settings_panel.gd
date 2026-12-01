extends VBoxContainer
class_name SettingsPanel
## Audio, touch-control and accessibility settings. Changes apply and persist immediately.

func _ready() -> void:
	add_theme_constant_override("separation", 3)
	_slider("Music", "music", 0.0, 1.0)
	_slider("Sound", "sfx", 0.0, 1.0)
	_slider("Control size", "controls_scale", 0.7, 1.4)
	_slider("Control opacity", "controls_opacity", 0.15, 1.0)
	_toggle("Swap Attack / Jump", "layout", true)
	_toggle("Fixed joystick", "fixed_stick")
	_toggle("Vibration", "haptics")
	_toggle("Screen shake", "shake")
	_toggle("Show FPS", "show_fps")

func _slider(label: String, key: String, lo: float, hi: float) -> void:
	var h := HBoxContainer.new()
	var l := UiTheme.label(label)
	l.custom_minimum_size = Vector2(96, 0)
	h.add_child(l)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = 0.05
	s.value = float(Game.settings[key])
	s.custom_minimum_size = Vector2(120, 16)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var val := UiTheme.label("%d%%" % int(round(s.value * 100)), Color(0.93, 0.82, 0.48))
	val.custom_minimum_size = Vector2(32, 0)
	s.value_changed.connect(func(v):
		Game.set_setting(key, v)
		val.text = "%d%%" % int(round(v * 100))
		if key == "sfx": Audio.sfx("ui_move", 0.0))
	h.add_child(s)
	h.add_child(val)
	add_child(h)

func _toggle(label: String, key: String, as_int := false) -> void:
	var c := CheckButton.new()
	c.text = label
	c.button_pressed = bool(Game.settings[key]) if not as_int else int(Game.settings[key]) == 1
	c.add_theme_font_size_override("font_size", 10)
	c.toggled.connect(func(on):
		Audio.sfx("ui_move", 0.0)
		Game.set_setting(key, (1 if on else 0) if as_int else on))
	add_child(c)
