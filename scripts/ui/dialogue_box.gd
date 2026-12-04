extends CanvasLayer
class_name DialogueBox
## Typewriter dialogue panel. Tap anywhere (or attack/jump/interact) to continue.

signal advanced
signal chosen(index: int)
## 4.1: emitted as each line begins, so cinematics can stage their beats on the line being read.
signal line_started(index: int, who: String)

const Story = preload("res://scripts/data/story.gd")
const NAME_COLORS := {"ilyan": Color(0.6, 0.85, 0.95), "eda": Color(0.95, 0.8, 0.55), "hymn": Color(0.75, 0.8, 1.0),
	"": Color(0.7, 0.68, 0.65)}

var panel: PanelContainer
var name_label: Label
var text_label: RichTextLabel
var arrow: Label
var choice_box: VBoxContainer
var _full := ""
var _shown := 0.0
var _typing := false
var _wait_choice := false
var _blip_t := 0.0
var _ready_t := 0.0
var _aborted := false

func _ready() -> void:
	layer = 30
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UiTheme.theme()
	add_child(root)
	panel = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.box("res://assets/ui/dialog.png", 8))
	panel.anchor_left = 0.5; panel.anchor_right = 0.5; panel.anchor_top = 1.0; panel.anchor_bottom = 1.0
	panel.offset_left = -190; panel.offset_right = 190; panel.offset_top = -66; panel.offset_bottom = -8
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	panel.add_child(v)
	name_label = UiTheme.label("", Color(0.93, 0.82, 0.48))
	v.add_child(name_label)
	text_label = RichTextLabel.new()
	text_label.bbcode_enabled = false
	text_label.fit_content = true
	text_label.scroll_active = false
	text_label.custom_minimum_size = Vector2(360, 32)
	text_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_label.add_theme_constant_override("line_separation", 2)
	v.add_child(text_label)
	arrow = UiTheme.label("v", Color(0.93, 0.82, 0.48))
	arrow.anchor_left = 0.5; arrow.anchor_right = 0.5; arrow.anchor_top = 1.0; arrow.anchor_bottom = 1.0
	arrow.offset_left = 176; arrow.offset_top = -22; arrow.offset_right = 186; arrow.offset_bottom = -12
	root.add_child(arrow)
	choice_box = VBoxContainer.new()
	choice_box.anchor_left = 0.5; choice_box.anchor_right = 0.5; choice_box.anchor_top = 1.0; choice_box.anchor_bottom = 1.0
	choice_box.offset_left = -90; choice_box.offset_right = 90; choice_box.offset_top = -150; choice_box.offset_bottom = -72
	choice_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(choice_box)
	visible = false

func _process(delta: float) -> void:
	if not visible:
		return
	_ready_t += delta
	if _typing:
		_shown += delta * 48.0
		var n := int(_shown)
		text_label.visible_characters = n
		_blip_t -= delta
		if _blip_t <= 0:
			_blip_t = 0.06
			Audio.sfx("blip", 0.2, -18.0)
		if n >= _full.length():
			_typing = false
	arrow.visible = not _typing and not _wait_choice and int(Time.get_ticks_msec() / 300) % 2 == 0

func _input(event: InputEvent) -> void:
	if not visible or _wait_choice or _ready_t < 0.15:
		return
	var tap: bool = (event is InputEventScreenTouch and event.pressed) or event.is_action_pressed("attack") \
		or event.is_action_pressed("jump") or event.is_action_pressed("interact")
	if tap:
		get_viewport().set_input_as_handled()
		if _typing:
			_typing = false
			text_label.visible_characters = -1
		else:
			advanced.emit()

## Panel geometry per language: Georgian (16 px Unifont, longer words) needs a taller, wider box.
func _layout() -> void:
	## Same box for both languages; Georgian gets a little more width for its longer words.
	var ka := UiTheme.is_ka()
	var half := 200.0 if ka else 190.0
	panel.offset_left = -half; panel.offset_right = half
	panel.offset_top = -70.0 if ka else -66.0
	text_label.custom_minimum_size = Vector2(half * 2 - 20, 34 if ka else 32)
	name_label.add_theme_font_size_override("font_size", UiTheme.fs(10))
	text_label.add_theme_font_size_override("normal_font_size", UiTheme.fs(10))
	text_label.add_theme_constant_override("line_separation", 1 if ka else 2)
	arrow.offset_left = half - 14; arrow.offset_right = half - 4
	choice_box.offset_left = -110.0 if ka else -90.0
	choice_box.offset_right = 110.0 if ka else 90.0
	choice_box.offset_top = -156.0 if ka else -150.0
	choice_box.offset_bottom = -76.0 if ka else -72.0

func say(lines: Array) -> void:
	visible = true
	_aborted = false
	var li := 0
	for l in lines:
		var who: String = l[0]
		line_started.emit(li, who)
		li += 1
		_layout()
		name_label.text = tr(Story.SPEAKERS.get(who, who))
		name_label.add_theme_color_override("font_color", NAME_COLORS.get(who, Color(0.93, 0.82, 0.48)))
		name_label.visible = name_label.text != ""
		_full = tr(l[1])
		var italic: bool = who == "" or _full.begins_with("*")
		text_label.text = _full
		text_label.add_theme_color_override("default_color", Color(0.75, 0.73, 0.7) if italic else Color(0.95, 0.92, 0.85))
		text_label.visible_characters = 0
		_shown = 0.0
		_typing = true
		_ready_t = 0.0
		await advanced
		if _aborted:
			break
	visible = false

## Stop whatever is being said (a cinematic was cancelled): the waiting say() returns at once.
func abort() -> void:
	if visible and not _wait_choice:
		_aborted = true
		advanced.emit()
	visible = false

func choose(prompt: Array, options: Array) -> int:
	visible = true
	_layout()
	name_label.text = tr(Story.SPEAKERS.get(prompt[0], prompt[0]))
	name_label.visible = name_label.text != ""
	text_label.text = tr(prompt[1])
	text_label.visible_characters = -1
	_typing = false
	_wait_choice = true
	for c in choice_box.get_children():
		c.queue_free()
	for i in options.size():
		var opt = options[i]
		var b := UiTheme.button(tr(opt.text), func(): chosen.emit(i))
		b.custom_minimum_size = Vector2(210 if UiTheme.is_ka() else 180, 22)
		b.disabled = not opt.get("enabled", true)
		choice_box.add_child(b)
	await get_tree().process_frame
	for c in choice_box.get_children():
		if not c.disabled:
			c.grab_focus()
			break
	var idx: int = await chosen
	_wait_choice = false
	for c in choice_box.get_children():
		c.queue_free()
	visible = false
	return idx
