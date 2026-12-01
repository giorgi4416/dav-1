extends Node
## Builds and caches SpriteFrames from the generated sprite atlases (see tools/art).

const Meta = preload("res://scripts/data/sprite_meta.gd")
var _cache := {}

func meta(name: String) -> Dictionary:
	return Meta.DATA.get(name, {})

func frames(name: String) -> SpriteFrames:
	if _cache.has(name):
		return _cache[name]
	var m: Dictionary = Meta.DATA.get(name, {})
	var sf := SpriteFrames.new()
	if m.is_empty():
		push_warning("No sprite meta for " + name)
		_cache[name] = sf
		return sf
	var tex: Texture2D = load(m.file)
	var fw: int = int(m.fw); var fh: int = int(m.fh); var cols: int = int(m.cols)
	if sf.has_animation("default"):
		sf.remove_animation("default")
	for anim in m.anims.keys():
		var a: Dictionary = m.anims[anim]
		sf.add_animation(anim)
		sf.set_animation_speed(anim, float(a.fps))
		sf.set_animation_loop(anim, bool(a.loop))
		for i in int(a.count):
			var idx := int(a.start) + i
			var at := AtlasTexture.new()
			at.atlas = tex
			at.region = Rect2((idx % cols) * fw, (idx / cols) * fh, fw, fh)
			sf.add_frame(anim, at)
	_cache[name] = sf
	return sf

## Creates an AnimatedSprite2D whose local origin is the sprite's "feet" origin.
func make(name: String, anim := "") -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames(name)
	var m := meta(name)
	if not m.is_empty():
		s.centered = false
		s.offset = Vector2(-float(m.origin[0]), -float(m.origin[1]))
	if anim != "" and s.sprite_frames.has_animation(anim):
		s.play(anim)
	return s

func flip_offset(s: AnimatedSprite2D, name: String, flip: bool) -> void:
	# keep the origin under the feet when mirrored
	var m := meta(name)
	if m.is_empty():
		return
	s.flip_h = flip
	var ox := float(m.origin[0])
	var fw := float(m.fw)
	s.offset.x = -(fw - ox) if flip else -ox
