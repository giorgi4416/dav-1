extends StoryFrames
const Story = preload("res://scripts/data/story.gd")
## THE LAST HYMN — the endings, told in a few story frames each (replaces the 4.1 animated film).
## The words are Story.ENDINGS[ending].lines, in order; the score is the ending's own; then the title,
## and the credits roll over the last picture.

var ending := "unsung"
var lines: Array = []
var credits: Label
var _credits_on := false
var _credits_t := 0.0
var _exiting := false
var _last := Callable()

func _ready() -> void:
	ending = String(Game.state.get("ending", "unsung"))
	if not Story.ENDINGS.has(ending):
		ending = "unsung"
	lines = Story.ENDINGS[ending].lines
	setup_frames("res://assets/audio/music/ending_%s.ogg" % ending)
	_run()

func film_process(delta: float) -> void:
	if _credits_on and credits:
		_credits_t += delta
		credits.position.y -= delta * 15.0
		if credits.position.y + credits.size.y < 10:
			_exit()

func _input(e: InputEvent) -> void:
	if not _credits_on or _credits_t < 1.0:
		return
	if (e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("attack") or e.is_action_pressed("ui_accept"):
		_exit()

func L(i: int) -> String:
	return lines[i] if i < lines.size() else ""

func _run() -> void:
	await get_tree().process_frame
	music.play()
	match ending:
		"keeper": await _keeper()
		"unsung": await _unsung()
		_: await _lullaby()
	if _skipped:
		return
	await rest(1.0)
	_title()
	await rest(7.0)
	if _skipped:
		return
	_roll_credits()

# --------------------------------------------------------------------------- the pictures
## The Heart of the Bell: Eda, the Last Hymn, singing in the light; Ilyan before her.
func _heart(ily_anim := "idle", ily_frame := -1) -> void:
	plate("heart", 300)
	light("light_pale", at_plate(320, 120), 4.0, 0.3, 1.0, 2)
	figure("hymn", "sing", 330, 186, false, -1, 6)
	figure("ilyan", ily_anim, 220, 190, false, ily_frame, 7)

func _dawn(with_girl: bool) -> void:
	plate("dawn", 300)
	if with_girl:
		figure("kidst", "eda_stand", 300, 192, false, 0, 6)
		figure("npcs", "maud", 262, 192, false, -1, 6)

func _keeper() -> void:
	_last = func(): _dawn(true)
	await picture(_heart, 0.2, 2.4)
	await words(L(0), 0.8)
	await picture(func(): _dawn(true), 1.8, 2.4)
	await words(L(1))
	await words(L(2), 0.5)
	await picture(func(): plate("mem_rooftop", 300), 1.4, 2.0)
	_last = func(): plate("mem_rooftop", 300)
	await words(L(3))
	await words(L(4), 1.5)

func _unsung() -> void:
	_last = func(): _dawn(false)
	await picture(func(): _heart("attack3", 2), 0.2, 2.4)
	await words(L(0), 0.8)
	await picture(_weeping, 1.8, 2.2)
	await words(L(1))
	await words(L(2), 0.5)
	await picture(func(): plate("mem_tears", 280), 1.4, 2.0)
	await words(L(3), 1.0)
	await picture(func(): _dawn(false), 1.6, 2.4)
	await words(L(4))
	await words(L(5), 1.5)

func _weeping() -> void:
	plate("mem_names", 300, Color(0.86, 0.88, 0.96))
	for i in 6:
		var m := figure("memfolk", "mourner", 214 + i * 30 + (i % 2) * 5, 190, i > 2, 0, 3)
		m.modulate = Color(0.75, 0.75, 0.82)
	figure("npcs", "maud", 196, 190, false, -1, 4)
	figure("npcs", "tobiah", 404, 190, true, -1, 4)

func _lullaby() -> void:
	_last = _roof
	await picture(_heart, 0.2, 2.4)
	await words(L(0), 0.5)
	await words(L(1), 0.8)
	await picture(func(): plate("mem_bell", 280), 1.6, 2.2)
	await words(L(2))
	await words(L(3), 0.5)
	await picture(_roof, 1.6, 2.4)
	await words(L(4), 1.0)
	await words(L(5), 1.5)

func _roof() -> void:
	plate("mem_rooftop", 290)
	figure("edagrown", "sing", 302, 190, false, -1, 6)
	figure("ilyan", "idle", 262, 190, false, -1, 6)

# --------------------------------------------------------------------------- title and credits
func _title() -> void:
	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_CENTER)
	box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	box.grow_vertical = Control.GROW_DIRECTION_BOTH
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.modulate.a = 0.0
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var logo := TextureRect.new()
	logo.texture = load("res://assets/v4/title_small_%s.png" % ("ka" if UiTheme.is_ka() else "en"))
	logo.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	box.add_child(logo)
	var t := Label.new()
	t.text = tr(Story.ENDINGS[ending].title)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", UiTheme.fs(14))
	t.add_theme_color_override("font_color", Color(0.95, 0.85, 0.55))
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	box.add_child(t)
	box.name = "TitleBox"
	ui.add_child(box)
	ui.move_child(box, caption.get_index())
	set_tint(Color(0.55, 0.55, 0.62), 2.0)
	var tw := create_tween()
	tw.tween_property(box, "modulate:a", 1.0, 2.0)
	tw.tween_interval(3.0)
	tw.tween_property(box, "modulate:a", 0.0, 1.5)
	tw.tween_callback(box.queue_free)

func _roll_credits() -> void:
	if _credits_on:
		return
	_credits_on = true
	skip_btn.visible = false
	set_tint(Color(0.55, 0.55, 0.62), 2.0)
	if not music.playing:
		Audio.music("ending", 3.0)
	credits = Label.new()
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.size = Vector2(vs.x, 0)
	credits.position = Vector2(0, vs.y)
	credits.add_theme_font_size_override("font_size", UiTheme.fs(10))
	credits.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.9))
	var ec := {"keeper": "The Keeper's Silence", "unsung": "The Unsung Dawn", "lullaby": "Lullaby"}
	var others: String = "\n\n" + (tr("There are three endings.\nEach is a different way to love someone you have lost.") if ending != "lullaby" else tr("You remembered everything."))
	credits.text = tr("THE LAST HYMN\n\nEnding: %s%s\n\n\nIlyan, a pilgrim\nEda, who sang\n\nMaud, the Lamplighter\nTobiah, Keeper of the Slate\nOsk, the Ferryman\nSister Wren\nAurel, the Bellwright\n\nSister Vessane\nMaelor\nSaint Ondrel\nThe Thousand-Voiced Cantor\n\n\nStory, art, music and code\nmade for this game\n\nBuilt with Godot Engine\n\n\nMemories found: %d / 8\nTime: %s\n\n\nThank you for remembering.") % [tr(ec.get(ending, "")), others, Game.memory_count(), _fmt_time(Game.playtime)]
	ui.add_child(credits)
	ui.move_child(credits, fade.get_index())

func _fmt_time(s: float) -> String:
	var m := int(s) / 60
	return "%d:%02d:%02d" % [m / 60, m % 60, int(s) % 60]

## Skip: from the pictures, straight to the credits over the last picture; from the credits, to the title.
func finish() -> void:
	if _credits_on:
		_exit()
		return
	fade.color = Color(0, 0, 0, 1)
	clear_stage()
	if _last.is_valid():
		_last.call()
	caption.modulate.a = 0.0
	_roll_credits()
	await fade_to(0.0, 1.0)

func skip() -> void:
	if _skipped or _done:
		return
	_skipped = true
	Audio.sfx("ui_back")
	await fade_to(1.0, 0.35)
	finish()

func _exit() -> void:
	if _exiting:
		return
	_exiting = true
	_done = true
	await fade_to(1.0, 1.2)
	Game.save_game()
	Game.to_title()
