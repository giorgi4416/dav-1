extends Node
## Music crossfading + pooled one-shot SFX. Streams are cached on first use.

const MUSIC_DIR := "res://assets/audio/music/"
const SFX_DIR := "res://assets/audio/sfx/"
const POOL := 14

var _music_a: AudioStreamPlayer
var _music_b: AudioStreamPlayer
var _current := ""
var _pool: Array[AudioStreamPlayer] = []
var _cache := {}
var _last_played := {}
var _duck_tween: Tween

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if AudioServer.get_bus_index("Music") == -1:
		AudioServer.add_bus(1); AudioServer.set_bus_name(1, "Music")
		AudioServer.add_bus(2); AudioServer.set_bus_name(2, "SFX")
	_music_a = _make_player("Music"); _music_b = _make_player("Music")
	for i in POOL:
		_pool.append(_make_player("SFX"))
	apply_volumes()

## Release every playback before the engine shuts down (otherwise the ogg playback objects of the stream
## still playing at exit are reported as leaked).
func release_all() -> void:
	if _duck_tween:
		_duck_tween.kill()
	for p in [_music_a, _music_b] + _pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_cache.clear()
	# scenes own players too (a film's score, ambience): silence every one of them
	for kind in ["AudioStreamPlayer", "AudioStreamPlayer2D"]:
		for n in get_tree().root.find_children("*", kind, true, false):
			n.stop()
			n.stream = null

func _exit_tree() -> void:
	if _duck_tween:
		_duck_tween.kill()
	for p in [_music_a, _music_b] + _pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	_cache.clear()

func _make_player(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.bus = bus
	add_child(p)
	return p

func apply_volumes() -> void:
	if not has_node("/root/Game"):
		return
	var s: Dictionary = get_node("/root/Game").settings
	if AudioServer.get_bus_index("Music") == -1:
		return
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), linear_to_db(max(0.0001, float(s.music))))
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("SFX"), linear_to_db(max(0.0001, float(s.sfx))))

func _load(path: String) -> AudioStream:
	if _cache.has(path):
		return _cache[path]
	var st: AudioStream = null
	if ResourceLoader.exists(path):
		st = load(path)
	else:
		push_warning("Missing audio: " + path)
	_cache[path] = st
	return st

func music(name: String, fade := 1.5, loop := true) -> void:
	if name == _current:
		return
	_current = name
	var old := _music_a if _music_a.playing else _music_b
	var nxt := _music_b if old == _music_a else _music_a
	if name != "":
		var st := _load(MUSIC_DIR + name + ".ogg")
		if st:
			if st is AudioStreamOggVorbis:
				st.loop = loop
			nxt.stream = st
			nxt.volume_db = -40.0
			nxt.play()
			create_tween().tween_property(nxt, "volume_db", 0.0, fade)
	if old.playing:
		var t := create_tween()
		t.tween_property(old, "volume_db", -40.0, fade)
		t.tween_callback(old.stop)

func stop_music(fade := 1.5) -> void:
	music("", fade)

func current_music() -> String:
	return _current

## Briefly lower music (used for memory stings, dialogue beats).
func duck(db := -12.0, time := 2.0) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if _duck_tween: _duck_tween.kill()
	_duck_tween = create_tween()
	var base := linear_to_db(max(0.0001, float(get_node("/root/Game").settings.music)))
	_duck_tween.tween_method(func(v): AudioServer.set_bus_volume_db(bus, v), base, base + db, 0.3)
	_duck_tween.tween_interval(time)
	_duck_tween.tween_method(func(v): AudioServer.set_bus_volume_db(bus, v), base + db, base, 1.0)

func sfx(name: String, pitch_var := 0.06, volume_db := 0.0) -> void:
	# throttle identical sounds within 30ms to avoid phasing on multi-hits
	var now := Time.get_ticks_msec()
	if _last_played.get(name, -1000) > now - 30:
		return
	_last_played[name] = now
	var st := _load(SFX_DIR + name + ".wav")
	if st == null:
		return
	var p: AudioStreamPlayer = null
	for c in _pool:
		if not c.playing:
			p = c
			break
	if p == null:
		p = _pool[0]
		_pool.push_back(_pool.pop_front())
	p.stream = st
	p.pitch_scale = 1.0 + randf_range(-pitch_var, pitch_var)
	p.volume_db = volume_db
	p.play()
