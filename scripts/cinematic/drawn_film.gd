extends Film
class_name DrawnFilm
## A full-screen hand-drawn cinematic: the DrawnPlayer's pictures in a black frame, the words in a small
## black box beneath them (one line at a time), the score, and Skip.

var player: DrawnPlayer
var cap_box: Label

func setup_drawn(id: String) -> bool:
	var d = JSON.parse_string(FileAccess.get_file_as_string("res://assets/drawn/%s/film.json" % id))
	var score: String = "res://assets/audio/music/prologue.ogg"
	if typeof(d) == TYPE_DICTIONARY and d.has("music"):
		score = String(d.music)
	setup_film(score)
	for b in bars:
		b.visible = false
	fade.color.a = 1.0
	player = DrawnPlayer.new()
	stage.add_child(player)
	if not player.load_film(id, vs, fade):
		return false
	player.caption.connect(_on_caption)
	cap_box = Label.new()
	cap_box.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap_box.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cap_box.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap_box.add_theme_color_override("font_color", Color(0.94, 0.92, 0.86))
	cap_box.add_theme_font_size_override("font_size", UiTheme.fs(10))
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0.92)
	sb.content_margin_left = 6; sb.content_margin_right = 6
	sb.content_margin_top = 2; sb.content_margin_bottom = 3
	cap_box.add_theme_stylebox_override("normal", sb)
	cap_box.modulate.a = 0.0
	cap_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(cap_box)
	ui.move_child(cap_box, fade.get_index())
	return true

var _cap_tw: Tween

func _on_caption(text: String, on: bool) -> void:
	if _cap_tw:
		_cap_tw.kill()
	_cap_tw = create_tween()
	if on:
		cap_box.text = tr(text)
		var maxw: float = min(340.0, vs.x - 40.0)
		var w: float = min(maxw, UiTheme.font().get_string_size(cap_box.text, HORIZONTAL_ALIGNMENT_LEFT, -1, UiTheme.fs(10)).x + 16)
		cap_box.custom_minimum_size = Vector2(w, 0)
		cap_box.size = Vector2(w, 0)
		cap_box.position = Vector2(round((vs.x - w) * 0.5), vs.y)      # placed once its height is known
		cap_box.modulate.a = 0.0
		_cap_tw.tween_interval(0.05)
		_cap_tw.tween_callback(func():
			cap_box.size = Vector2(w, cap_box.get_minimum_size().y)
			cap_box.position = Vector2(round((vs.x - w) * 0.5), round(vs.y - 12 - cap_box.size.y)))
		_cap_tw.tween_property(cap_box, "modulate:a", 1.0, 0.45)
	else:
		_cap_tw.tween_property(cap_box, "modulate:a", 0.0, 0.4)

func play() -> void:
	await get_tree().process_frame
	music.play()
	await player.play_all()
	if _skipped:
		return
	await rest(float(player.data.get("tail", 1.5)))

func rest(t: float) -> void:
	var end := _elapsed + t
	while not _skipped and _elapsed < end:
		await get_tree().process_frame

func skip() -> void:
	if _skipped or _done:
		return
	if player:
		player.running = false
	super.skip()
