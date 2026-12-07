extends Film
class_name StoryFrames
## Story frames: the game's important story moments told as a few composed, still illustrations
## (the existing painted settings with the characters placed in them), one strong picture at a time,
## with the words beneath, the score, and a slow dissolve through black between pictures.
## No camera moves, no zooms, no particles: the picture holds while the words are read.

const GROUND := 172.0          # where a painting's ground line (y = 190 in its own coordinates) sits on screen
var _ox := 280.0               # painting x that sits at the screen's centre in the current frame

func setup_frames(score: String) -> void:
	setup_film(score)
	# a calm, taller caption band for the words
	bars[0].offset_bottom = 18
	bars[1].offset_top = -38
	caption.offset_top = -37
	caption.offset_bottom = -3
	caption.add_theme_color_override("font_color", Color(0.92, 0.88, 0.8))
	fade.color.a = 1.0

## Painting coordinates (560x240 plates, ground at y=190) -> screen position in the current frame.
func at_plate(lx: float, ly := 190.0) -> Vector2:
	return Vector2(vs.x * 0.5 + (lx - _ox), GROUND + (ly - 190.0))

## One of the painted three-layer settings (assets/v41/<prefix>_0/1/2.png), composed around painting x `ox`.
func plate(prefix: String, ox := 280.0, tint_col := Color.WHITE) -> void:
	_ox = ox
	solid(Color(0.02, 0.02, 0.03))
	for i in 3:
		var s := pic("res://assets/v41/%s_%d.png" % [prefix, i], at_plate(280, 120), 1.0, 1.0, [-10, 0, 20][i])
		s.modulate = tint_col

## A region's painted sky (assets/bg/<region>_0/1/2.png, 512x216), filling the frame.
func region_plate(region: String, tint_col := Color.WHITE) -> void:
	solid(Color(0.02, 0.02, 0.03))
	for i in 3:
		var s := pic("res://assets/bg/%s_%d.png" % [region, i], vs * 0.5, 1.0, 1.0, -10 + i)
		s.modulate = Color(tint_col.r, tint_col.g, tint_col.b, 0.6 if i == 2 else 1.0)

## A figure standing in the painting. `frame` >= 0 holds one drawing; otherwise its quiet idle plays.
func figure(sheet: String, an: String, lx: float, ly := 190.0, flip := false, frame := -1, z := 5) -> AnimatedSprite2D:
	var s := anim(sheet, an, at_plate(lx, ly), 1.0, 1.0, z)
	if flip:
		Sprites.flip_offset(s, sheet, true)
	if frame >= 0:
		s.stop()
		s.frame = frame
	return s

## Dissolve to the next picture through black.
func picture(build: Callable, out_t := 1.1, in_t := 1.4) -> void:
	if _skipped:
		return
	await fade_to(1.0, out_t)
	if _skipped:
		return
	clear_stage()
	set_tint(Color.WHITE, 0.01)
	build.call()
	await fade_to(0.0, in_t)

## The words beneath the picture, one line at a time; held long enough to read.
func words(text: String, extra := 0.0) -> void:
	if _skipped:
		return
	caption.text = tr(text)
	caption.add_theme_font_size_override("font_size", UiTheme.fs(10))
	var hold: float = 2.4 + caption.text.length() * 0.05 + extra
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 0.8)
	await tw.finished
	await _hold(hold)
	if _skipped:
		return
	var tw2 := create_tween()
	tw2.tween_property(caption, "modulate:a", 0.0, 0.7)
	await tw2.finished
	await _hold(0.35)

func _hold(t: float) -> void:
	var end := _elapsed + t
	while not _skipped and _elapsed < end:
		await get_tree().process_frame

func rest(t: float) -> void:
	await _hold(t)
