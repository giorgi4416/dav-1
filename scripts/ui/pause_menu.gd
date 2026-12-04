extends CanvasLayer
class_name PauseMenu
## Pause: Resume · Journal (memories & relics) · Abilities · Map · Settings · Title.

const Story = preload("res://scripts/data/story.gd")
const Rooms = preload("res://scripts/data/rooms.gd")

var root: Control
var content: PanelContainer
var map_dirty := true
var _goal: Label
var _current_tab := "map"
var _lang := ""
var _tabs := {}

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_lang = UiTheme.lang()
	Game.settings_changed.connect(_on_settings_changed)
	_build()
	visible = false

func _build() -> void:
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
	left.custom_minimum_size = Vector2(108 if UiTheme.is_ka() else 98, 0)
	h.add_child(left)
	var title := UiTheme.label("PAUSED", Color(0.93, 0.82, 0.48))
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(title)
	left.add_child(UiTheme.button("Resume", close))
	left.add_child(UiTheme.button("Memories", func(): _show("journal")))
	left.add_child(UiTheme.button("Abilities", func(): _show("abilities")))
	left.add_child(UiTheme.button("Map", func(): _show("map")))
	left.add_child(UiTheme.button("Settings", func(): _show("settings")))
	left.add_child(UiTheme.button("Main Menu", _to_title))
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(right)
	_goal = UiTheme.label("", Color(0.95, 0.9, 0.78))
	_goal.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_goal)
	content = PanelContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(content)
	visible = false

func _on_settings_changed() -> void:
	if UiTheme.lang() != _lang:
		_lang = UiTheme.lang()
		_rebuild_for_lang()

func _rebuild_for_lang() -> void:
	var was_open := visible
	var tab := _current_tab
	for c in get_children():
		c.queue_free()
	_build()
	if was_open:
		visible = true
		_show(tab)

func open() -> void:
	if visible:
		return
	visible = true
	get_tree().paused = true
	Audio.sfx("ui_ok")
	if Game.world and Game.world.touch:
		Game.world.touch.release_all()
	_show("map")
	_goal.text = Game.objective()
	_goal.add_theme_font_size_override("font_size", UiTheme.fs(10))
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
	_current_tab = tab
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

func _point_relive(btn: Button, id: String) -> void:
	for c in btn.pressed.get_connections():
		btn.pressed.disconnect(c.callable)
	btn.pressed.connect(func(): _relive(id))
	btn.visible = can_relive()

## Not in the middle of a fight or another cinematic.
func can_relive() -> bool:
	var w = Game.world
	return w != null and not w.cutscene.running and not (w.active_boss and w.active_boss.fighting) and not w.player.dead

func _relive(id: String) -> void:
	if not can_relive():
		return
	close()
	Game.world.cutscene.memory_vision(id, true)

func _journal() -> Control:
	## The Memory Archive: discovery order, titles, the full vision text, and hints for what is missing.
	var h := HBoxContainer.new()
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(124, 0)
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	h.add_child(sc)
	var list := VBoxContainer.new()
	sc.add_child(list)
	var detail := Label.new()
	detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.custom_minimum_size = Vector2(128, 0)
	detail.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	# 4.1: every found memory can be watched again from here
	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var relive := UiTheme.button("Relive this memory", func(): pass)
	relive.custom_minimum_size = Vector2(110, 18)
	relive.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	relive.visible = false
	var n := Game.memory_count()
	var bar := "[" + "#".repeat(n) + "-".repeat(8 - n) + "]"
	detail.text = tr("MEMORIES OF EDA  %d / 8") % n + "\n" + bar + "\n\n" + tr("Each memory you find is kept here, in the order you found it. Find all eight before the end.") + "\n\n" + tr("Current goal:") + "\n" + Game.objective()
	right.add_child(relive)
	right.add_child(detail)
	h.add_child(right)
	list.add_child(UiTheme.label(tr("Found (%d/8)") % n, Color(0.93, 0.82, 0.48)))
	var order := 1
	for id in Game.state.memories:
		var m: Dictionary = Story.MEMORIES.get(id, {})
		if m.is_empty(): continue
		var num := order
		var b := UiTheme.button("%d. %s" % [num, tr(m.name)], func():
			var t := "%d. %s\n(%s)\n\n" % [num, tr(m.name), tr(m.region)]
			for l in m.lines:
				t += ("%s: " % tr(Story.SPEAKERS.get(l[0], l[0])) if l[0] != "" else "") + tr(l[1]) + "\n"
			detail.text = t
			_point_relive(relive, id))
		b.custom_minimum_size = Vector2(116, 18)
		list.add_child(b)
		order += 1
	if n < 8:
		list.add_child(UiTheme.label("Not yet found", Color(0.6, 0.58, 0.55)))
		for id in Story.MEMORY_ORDER:
			if id in Game.state.memories: continue
			var hint: String = Story.MEMORY_HINTS.get(id, "")
			var b3 := UiTheme.button("? ? ?", func(): detail.text = tr("A memory not yet found.") + "\n\n" + tr(hint))
			b3.custom_minimum_size = Vector2(116, 18)
			b3.modulate = Color(0.75, 0.72, 0.7)
			list.add_child(b3)
	list.add_child(UiTheme.label("Relics", Color(0.93, 0.82, 0.48)))
	if Game.state.relics.is_empty():
		list.add_child(UiTheme.label("(none yet)", Color(0.6, 0.58, 0.55)))
	for id in Game.state.relics:
		var r: Dictionary = Story.RELICS.get(id, {"name": id, "text": ""})
		var b2 := UiTheme.button(tr(r.name), func(): detail.text = tr(r.name) + "\n\n" + tr(r.text))
		b2.custom_minimum_size = Vector2(116, 18)
		list.add_child(b2)
	return h

func _abilities() -> Control:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(v)
	var stats := UiTheme.label(tr("Verses of the Bell: %d / 4    Life: %d    Resonance: %d") % [Game.state.verses, Game.state.hp_max, Game.state.res_max], Color(0.93, 0.82, 0.48))
	stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stats.custom_minimum_size = Vector2(240, 0)
	v.add_child(stats)
	var basics := [["Resonance Blade", "ATTACK x3 for a combo. Hold ATTACK to charge a heavy blow.\nUp + ATTACK strikes above. In the air, Down + ATTACK plunges."],
		["Roll & Parry", "DODGE rolls through attacks. PARRY just before a blow lands, then ATTACK to riposte. Parry projectiles to send them back."],
		["Music Box", "HEAL restores life. Charges refill at a Vigil."]]
	for b in basics:
		_ability_entry(v, b[0], b[1], true)
	for id in ["echo_step", "toll_strike", "rising_verse", "edas_melody"]:
		var a: Dictionary = Story.ABILITIES[id]
		var has := Game.has_ability(id)
		_ability_entry(v, tr(a.name) if has else "???", tr(a.text) if has else tr("Not yet remembered."), has)
	return sc

func _ability_entry(v: VBoxContainer, name: String, text: String, active: bool) -> void:
	v.add_child(UiTheme.label(tr(name), Color(0.6, 0.85, 0.95) if active else Color(0.5, 0.48, 0.45)))
	var l := Label.new()
	l.text = tr(text)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(240, 0)
	l.add_theme_color_override("font_color", Color(0.85, 0.82, 0.75) if active else Color(0.45, 0.43, 0.4))
	v.add_child(l)
