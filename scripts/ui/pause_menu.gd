extends CanvasLayer
class_name PauseMenu
## Pause: Resume · Journal (memories & relics) · Abilities · Map · Settings · Title.

const Story = preload("res://scripts/data/story.gd")
const Rooms = preload("res://scripts/data/rooms.gd")

var root: Control
var content: PanelContainer
var map_dirty := true
var _tabs := {}

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.theme = UiTheme.theme()
	add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.01, 0.03, 0.82)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + k, 8)
	root.add_child(m)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	m.add_child(h)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(98, 0)
	h.add_child(left)
	var title := UiTheme.label("PAUSED", Color(0.93, 0.82, 0.48))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(title)
	left.add_child(UiTheme.button("Resume", close))
	left.add_child(UiTheme.button("Journal", func(): _show("journal")))
	left.add_child(UiTheme.button("Abilities", func(): _show("abilities")))
	left.add_child(UiTheme.button("Map", func(): _show("map")))
	left.add_child(UiTheme.button("Settings", func(): _show("settings")))
	left.add_child(UiTheme.button("Main Menu", _to_title))
	content = PanelContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(content)
	visible = false

func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Audio.sfx("ui_ok")
	if Game.world and Game.world.touch:
		Game.world.touch.release_all()
	_show("map")
	await get_tree().process_frame
	var b := root.find_children("*", "Button", true, false)
	if b.size() > 0:
		b[0].grab_focus()

func close() -> void:
	visible = false
	get_tree().paused = false
	Audio.sfx("ui_back")

func _to_title() -> void:
	get_tree().paused = false
	if Game.world:
		Game.world.autosave()
	Game.to_title()

func _show(tab: String) -> void:
	for c in content.get_children():
		c.queue_free()
	var node: Control
	match tab:
		"journal": node = _journal()
		"abilities": node = _abilities()
		"map": node = MapView.new()
		"settings":
			var sc := ScrollContainer.new()
			sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
			sc.add_child(SettingsPanel.new())
			node = sc
	content.add_child(node)

func _journal() -> Control:
	var h := HBoxContainer.new()
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(118, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var list := VBoxContainer.new()
	sc.add_child(list)
	var detail := Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.custom_minimum_size = Vector2(130, 0)
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	detail.text = "Memories of Eda: %d / 8\n\nTap an entry to read it." % Game.memory_count()
	h.add_child(detail)
	list.add_child(UiTheme.label("Memories of Eda", Color(0.93, 0.82, 0.48)))
	for id in Story.MEMORY_ORDER:
		var found: bool = id in Game.state.memories
		var m: Dictionary = Story.MEMORIES[id]
		var b := UiTheme.button(m.name if found else "- - -", func():
			if found:
				var t := "%s\n(%s)\n\n" % [m.name, m.region]
				for l in m.lines:
					t += ("%s: " % Story.SPEAKERS.get(l[0], l[0]) if l[0] != "" else "") + l[1] + "\n"
				detail.text = t)
		b.custom_minimum_size = Vector2(110, 18)
		b.disabled = not found
		list.add_child(b)
	list.add_child(UiTheme.label("Relics", Color(0.93, 0.82, 0.48)))
	if Game.state.relics.is_empty():
		list.add_child(UiTheme.label("(none yet)", Color(0.6, 0.58, 0.55)))
	for id in Game.state.relics:
		var r: Dictionary = Story.RELICS.get(id, {"name": id, "text": ""})
		var b2 := UiTheme.button(r.name, func(): detail.text = r.name + "\n\n" + r.text)
		b2.custom_minimum_size = Vector2(110, 18)
		list.add_child(b2)
	return h

func _abilities() -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	v.add_child(UiTheme.label("Verses of the Bell: %d / 4    Life: %d    Resonance: %d" % [Game.state.verses, Game.state.hp_max, Game.state.res_max], Color(0.93, 0.82, 0.48)))
	var basics := [["Resonance Blade", "ATTACK x3 for a combo. Hold ATTACK to charge a heavy blow.\nUp + ATTACK strikes above. In the air, Down + ATTACK plunges."],
		["Roll & Parry", "DODGE rolls through attacks. PARRY just before a blow lands, then ATTACK to riposte. Parry projectiles to send them back."],
		["Music Box", "HEAL restores life. Charges refill at a Vigil."]]
	for b in basics:
		_ability_entry(v, b[0], b[1], true)
	for id in ["echo_step", "toll_strike", "rising_verse", "edas_melody"]:
		var a: Dictionary = Story.ABILITIES[id]
		var has := Game.has_ability(id)
		_ability_entry(v, a.name if has else "???", a.text if has else "Not yet remembered.", has)
	return sc

func _ability_entry(v: VBoxContainer, name: String, text: String, active: bool) -> void:
	v.add_child(UiTheme.label(name, Color(0.6, 0.85, 0.95) if active else Color(0.5, 0.48, 0.45)))
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(240, 0)
	l.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75) if active else Color(0.45, 0.43, 0.4))
	v.add_child(l)
