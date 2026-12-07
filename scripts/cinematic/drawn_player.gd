extends Node2D
class_name DrawnPlayer
## Plays a hand-drawn cinematic built by tools/drawn/build.py (assets/drawn/<id>/film.json).
## A shot is a stack of drawn layers; an animated layer steps through its drawings at its own frame rate
## (12 drawings a second, held drawings stored once). Shots change by a cut, a dissolve, or a dip
## through black. Captions and sounds are cued on each shot's clock; the owner shows the captions.

signal caption(text: String, on: bool)

const PIC := Vector2(384, 216)
var data: Dictionary = {}
var film_id := ""
var shots: Array = []
var index := -1
var shot_t := 0.0
var _cur: Node2D
var _layers: Array = []          # [{spr, frames, seq, fps, loop, start, pan, base}]
var _cues_done := {}
var _cap_on := ""
var _fade: ColorRect
var running := true

static func exists(id: String) -> bool:
	return FileAccess.file_exists("res://assets/drawn/%s/film.json" % id)

func load_film(id: String, vs: Vector2, fade_rect: ColorRect = null) -> bool:
	var txt := FileAccess.get_file_as_string("res://assets/drawn/%s/film.json" % id)
	var d = JSON.parse_string(txt)
	if typeof(d) != TYPE_DICTIONARY:
		push_warning("drawn film missing: " + id)
		return false
	data = d
	film_id = id
	shots = data.get("shots", [])
	position = ((vs - PIC) * 0.5).floor()
	_fade = fade_rect
	# the picture is a 384x216 frame; anything a panning layer carries past its edges is masked in black
	for r in [Rect2(-400, -200, 400, 616), Rect2(PIC.x, -200, 400, 616), Rect2(0, -200, PIC.x, 200), Rect2(0, PIC.y, PIC.x, 200)]:
		var m := ColorRect.new()
		m.color = Color.BLACK
		m.position = r.position
		m.size = r.size
		m.z_index = 100
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(m)
	return true

func total() -> float:
	var t := 0.0
	for s in shots:
		t += float(s.dur)
	return t

## Plays every shot in order, each for its length.
func play_all() -> void:
	for i in shots.size():
		if not running or not is_inside_tree():
			return
		await show_shot(i)
		await hold_until(float(shots[i].dur))

func hold_until(t: float) -> void:
	while running and is_inside_tree() and shot_t < t:
		await get_tree().process_frame

## Brings in shot i with its transition (the shot clock starts as it begins to appear).
func show_shot(i: int) -> void:
	if i < 0 or i >= shots.size():
		return
	var s: Dictionary = shots[i]
	var cut: String = s.get("cut", "fade")
	var in_t: float = float(s.get("in_t", 1.0))
	if _cap_on != "":
		caption.emit(_cap_on, false)
		_cap_on = ""
	if cut == "fade" and _cur != null and _fade != null:
		var out_t: float = in_t * 0.8
		if s.get("out_t") != null:
			out_t = float(s.out_t)
		await _tween_fade(1.0, out_t)
	var old := _cur
	var old_layers := _layers
	_cur = _build(s)
	add_child(_cur)
	index = i
	shot_t = 0.0
	_cues_done = {}
	_update()
	if cut == "dissolve" and old != null:
		_cur.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_property(_cur, "modulate:a", 1.0, in_t)
		_layers = old_layers + _layers
		await tw.finished
		_layers = _layers.filter(func(L): return is_instance_valid(L.spr) and L.spr.get_parent() == _cur)
		old.queue_free()
	else:
		if old != null:
			old.queue_free()
		if cut == "fade" and _fade != null:
			await _tween_fade(0.0, in_t)

func _tween_fade(a: float, t: float) -> void:
	if _fade == null or not is_inside_tree():
		return
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", a, max(0.01, t))
	await tw.finished

func _build(s: Dictionary) -> Node2D:
	var root := Node2D.new()
	var dir := "res://assets/drawn/%s/" % data.id
	var built: Array = []
	for L in s.layers:
		var spr := Sprite2D.new()
		spr.texture = load(dir + String(L.tex))
		spr.centered = false
		spr.region_enabled = true
		root.add_child(spr)
		var pan = L.get("pan")
		built.append({"spr": spr, "frames": L.frames, "seq": L.get("seq", []), "fps": float(L.get("fps", 12)),
			"loop": bool(L.get("loop", false)), "start": float(L.get("start", 0.0)), "pan": pan, "dur": float(s.dur)})
	_layers = built
	return root

func _process(delta: float) -> void:
	if not running or index < 0:
		return
	shot_t += delta
	_update()
	var s: Dictionary = shots[index]
	for c in s.get("sfx", []):
		var k := "s%s" % str(c)
		if not _cues_done.has(k) and shot_t >= float(c[0]):
			_cues_done[k] = true
			Audio.sfx(String(c[1]))
	var want := ""
	for c in s.get("captions", []):
		if shot_t >= float(c[0]) and shot_t < float(c[1]):
			want = String(c[2])
	if want != _cap_on:
		if _cap_on != "":
			caption.emit(_cap_on, false)
		if want != "":
			caption.emit(want, true)
		_cap_on = want

## The drawing currently shown by each layer (tests use it to see that a picture moves).
func frame_keys() -> Array:
	var out := []
	for L in _layers:
		if is_instance_valid(L.spr):
			out.append(L.spr.region_rect)
	return out

func current_id() -> String:
	return String(shots[index].get("id", "")) if index >= 0 and index < shots.size() else ""

func _update() -> void:
	for L in _layers:
		if not is_instance_valid(L.spr):
			continue
		var n: int = L.frames.size()
		var k := 0
		var seq: Array = L.seq
		if seq.size() > 1:
			var tick := int(max(0.0, shot_t - L.start) * L.fps)
			k = int(seq[tick % seq.size()]) if L.loop else int(seq[min(tick, seq.size() - 1)])
		k = clampi(k, 0, n - 1)
		var f: Array = L.frames[k]
		L.spr.region_rect = Rect2(f[0], f[1], f[2], f[3])
		var p := Vector2(f[4], f[5])
		if L.pan != null:
			var u: float = clamp(shot_t / max(0.01, L.dur), 0.0, 1.0)
			u = u * u * (3.0 - 2.0 * u)
			p += Vector2(L.pan[0][0], L.pan[0][1]).lerp(Vector2(L.pan[1][0], L.pan[1][1]), u)
		L.spr.position = p.round()
