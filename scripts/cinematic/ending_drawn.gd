extends DrawnFilm
const Story = preload("res://scripts/data/story.gd")
## THE LAST HYMN — the three endings as hand-drawn animated films (assets/drawn/<ending>, built by
## tools/drawn). The words are Story.ENDINGS[ending].lines; then the title, and the credits roll over
## the last picture. Skip: from the film, straight to the credits; from the credits, to the title screen.

var ending := "unsung"
var credits: Label
var _credits_on := false
var _credits_t := 0.0
var _exiting := false

func _ready() -> void:
	ending = String(Game.state.get("ending", "unsung"))
	if not Story.ENDINGS.has(ending):
		ending = "unsung"
	if not setup_drawn(ending):
		_roll_credits()
		fade_to(0.0, 1.0)
		return
	_run()

func _run() -> void:
	await play()
	if _skipped:
		return
	_title()
	await rest(7.0)
	if _skipped:
		return
	_roll_credits()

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
	ui.move_child(box, cap_box.get_index())
	set_tint(Color(0.45, 0.45, 0.52), 2.0)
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
	set_tint(Color(0.45, 0.45, 0.52), 2.0)
	if music == null or not music.playing:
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

func finish() -> void:
	if _credits_on:
		_exit()
		return
	# skipped during the film: the credits roll over the picture where it stopped
	if cap_box:
		cap_box.modulate.a = 0.0
	_roll_credits()
	await fade_to(0.0, 1.0)

func skip() -> void:
	if _skipped or _done:
		return
	_skipped = true
	if player:
		player.running = false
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
