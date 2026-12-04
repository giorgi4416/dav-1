extends Film
## THE LAST HYMN — opening film "THE MAN WHO REMEMBERS A SONG" (~80 s, 4.0).
## It shows a man who remembers nothing but a melody. It deliberately does NOT show how he lost his
## memories (that truth is the later film "The Great Silence", scripts/cinematic/prologue.gd).
##   I   0–12  silence: wind, a metallic sound, a faint melody, breathing; a ruined hall is revealed
##   II  12–30 the stranger: his face, his hands, the broken music box — nothing is familiar
##   III 30–50 the box plays: fragments of a memory (a girl singing, faceless; a reaching hand; warm light)
##   IV  50–80 he stands, takes the box and the blade, walks toward a far light — the title
## Times are mirrored in tools/audio/gen_audio.py v4() ("music/opening").

const T2 := 12.0
const T3 := 30.0
const T_MEM := 33.0
const T_BREAK := 46.0
const T4 := 50.0
const T_WALK := 56.0
const T_TITLE := 67.5
const T_SUB := 71.5
const T_END := 78.0

var replay := false
var ilyan: AnimatedSprite2D
var face: AnimatedSprite2D
var hands: AnimatedSprite2D
var girl: AnimatedSprite2D
var walker: AnimatedSprite2D
var arches: Array = []
var far_light: Sprite2D
var _walk_t := -1.0
var shot := ""

func _ready() -> void:
	replay = Game.flag("_replay_film")
	Game.state.flags.erase("_replay_film")
	setup_film("res://assets/audio/music/opening.ogg")
	fade.color.a = 1.0
	_run()

func film_process(delta: float) -> void:
	if shot == "nave" and _walk_t >= 0.0:
		_walk_t += delta
		# the camera follows behind him while the arches slide past (dolly through the nave)
		for i in arches.size():
			var a: Dictionary = arches[i]
			a.d += delta * 0.11
			if a.d > 1.25:
				a.d -= 1.25
			var d: float = a.d
			var s: float = 0.18 + d * d * 2.4
			var n: Sprite2D = a.node
			n.scale = Vector2(s, s)
			n.position = Vector2(vs.x * 0.5, vs.y * 0.62 - 40 * s)
			n.modulate = Color(1, 1, 1, clamp((1.25 - d) * 3.0, 0.0, 1.0) * clamp(d * 4.0, 0.0, 1.0))
			n.z_index = int(d * 10)
		if walker:
			var k: float = clamp(_walk_t / 14.0, 0.0, 1.0)
			walker.scale = Vector2.ONE * lerp(2.0, 1.0, k)
			walker.position = Vector2(vs.x * 0.5, vs.y - 26 - k * 30)

func _run() -> void:
	await get_tree().process_frame
	music.play()
	# ================================================================ I. silence
	var card := Label.new()
	card.text = tr("THE MAN WHO REMEMBERS A SONG")
	card.add_theme_font_size_override("font_size", UiTheme.fs(10))
	card.add_theme_color_override("font_color", Color(0.75, 0.7, 0.62))
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card.grow_horizontal = Control.GROW_DIRECTION_BOTH
	card.grow_vertical = Control.GROW_DIRECTION_BOTH
	card.modulate.a = 0.0
	ui.add_child(card)
	ui.move_child(card, ui.get_child_count() - 1)
	var ctw := create_tween()
	ctw.tween_interval(0.8)
	ctw.tween_property(card, "modulate:a", 1.0, 1.6)
	ctw.tween_interval(1.8)
	ctw.tween_property(card, "modulate:a", 0.0, 1.4)
	_shot_hall()
	cam = Vector2(0, -26); zoom = 1.45
	await at(3.0)
	if _skipped: return
	shake(0.6)
	await at(8.0)
	if _skipped: return
	# the slow reveal: from deep darkness the hall resolves, the camera eases back
	set_tint(Color(0.32, 0.36, 0.48), 0.01)
	var tw := create_tween()
	tw.tween_property(fade, "color:a", 0.0, 4.5)
	tween_cam(Vector2(0, 26), 1.22, 9.0)
	set_tint(Color(0.8, 0.84, 0.96), 6.0)
	# ================================================================ II. the stranger
	await at(T2 + 2.0)
	if _skipped: return
	ilyan.play("wake")
	ilyan.pause()
	ilyan.frame = 1
	await at(T2 + 2.4)
	if _skipped: return
	await cut(_shot_face, 0.35)
	if _skipped: return
	face.frame = 0
	tween_cam(Vector2(-6, 4), 1.08, 6.0)
	await at(T2 + 3.4)
	if _skipped: return
	face.frame = 1
	await at(T2 + 4.3)
	if _skipped: return
	face.frame = 2
	say("...where am I?", 2.0)
	await at(T2 + 6.0)
	if _skipped: return
	await cut(_shot_hands, 0.3)
	if _skipped: return
	hands.frame = 0
	tween_cam(Vector2(0, -4), 1.12, 5.0)
	await at(T2 + 7.0)
	if _skipped: return
	hands.frame = 1
	say("These hands... these clothes. Whose are they?", 2.6)
	await at(T2 + 8.0)
	if _skipped: return
	hands.frame = 0
	await at(T2 + 10.0)
	if _skipped: return
	await cut(_shot_face, 0.3)
	if _skipped: return
	face.frame = 3
	cam = Vector2(4, 0); zoom = 1.0
	tween_cam(Vector2(0, 2), 1.05, 4.0)
	await at(T2 + 11.2)
	if _skipped: return
	face.frame = 4
	await at(T2 + 11.4)
	if _skipped: return
	face.frame = 3
	say("I don't remember anything.", 2.4)
	await at(T2 + 14.0)
	if _skipped: return
	await cut(_shot_hands, 0.3)
	if _skipped: return
	hands.frame = 0
	cam = Vector2(0, 0); zoom = 1.0
	tween_cam(Vector2(0, -6), 1.2, 6.0)
	await at(T2 + 16.0)
	if _skipped: return
	hands.frame = 2
	# ================================================================ III. the box plays
	await at(T3)
	if _skipped: return
	hands.frame = 3
	var warm := light("light_warm", Vector2(vs.x * 0.5, vs.y * 0.42), 1.0, 0.0, 1.0, 6)
	create_tween().tween_property(warm, "modulate:a", 0.75, 2.5)
	create_tween().tween_property(warm, "scale", Vector2(3.4, 3.4), 3.0)
	set_tint(Color(0.9, 0.82, 0.72), 3.0)
	await at(T_MEM - 0.6)
	if _skipped: return
	flash(Color(1, 0.9, 0.7, 0.85), 1.2)
	clear_stage()
	_shot_memory()
	await at(T_MEM + 1.0)
	if _skipped: return
	say("...a voice. Singing.", 2.6)
	await at(T_MEM + 5.0)
	if _skipped: return
	# a hand reaching toward her — his? hers? the memory will not say
	var hand := pic("res://assets/v4/memory_hand.png", Vector2(-90, vs.y * 0.62), 0.6, 1.0, 3)
	hand.modulate.a = 0.0
	create_tween().tween_property(hand, "modulate:a", 0.95, 1.4)
	tween_anchor(hand, Vector2(vs.x * 0.24, vs.y * 0.58), 4.5)
	await at(T_MEM + 9.0)
	if _skipped: return
	# a heartbeat-cut back to his face, eye wide, then back into the warmth
	await cut(_shot_face, 0.15)
	if _skipped: return
	face.frame = 5
	set_tint(Color(0.85, 0.8, 0.78), 0.01)
	zoom = 1.15
	await at(T_MEM + 10.4)
	if _skipped: return
	await cut(_shot_memory, 0.15)
	if _skipped: return
	girl.modulate.a = 0.7
	await at(T_BREAK)
	if _skipped: return
	# the memory tears apart: she flickers and scatters into motes
	var ftw := create_tween()
	for i in 10:
		ftw.tween_property(girl, "modulate:a", 0.15 + 0.6 * (1.0 - i / 10.0), 0.12)
		ftw.tween_property(girl, "modulate:a", 0.75 * (1.0 - i / 10.0), 0.12)
	ftw.tween_property(girl, "modulate:a", 0.0, 0.4)
	var burst := motes(Color(1.0, 0.85, 0.55, 1), 60, true, 9, 30.0)
	burst.emission_rect_extents = Vector2(24, 50)
	burst.position = Vector2(vs.x * 0.5, vs.y * 0.55)
	burst.lifetime = 2.5
	burst.preprocess = 0.0
	tween_cam(Vector2(0, -10), 1.25, 3.0)
	await at(48.6)
	if _skipped: return
	flash(Color(0.85, 0.9, 1.0, 0.9), 0.9)
	shake(1.5)
	clear_stage()
	_shot_hall()
	set_tint(Color(0.55, 0.6, 0.74), 0.01)
	cam = Vector2(0, -8); zoom = 1.15
	ilyan.play("wake")
	ilyan.pause()
	ilyan.frame = 2
	# ================================================================ IV. he rises
	await at(T4 + 0.6)
	if _skipped: return
	tween_cam(Vector2(0, -2), 1.05, 4.0)
	ilyan.play("wake")
	await at(T4 + 3.0)
	if _skipped: return
	ilyan.play("heal")         # gathers the music box against his chest
	await at(T4 + 4.6)
	if _skipped: return
	ilyan.play("idle")
	say("It is the only thing I have. I will follow it.", 3.0)
	await at(T_WALK - 0.8)
	if _skipped: return
	await cut(_shot_nave, 0.6)
	if _skipped: return
	_walk_t = 0.0
	await at(T_TITLE)
	if _skipped: return
	# the title: one great toll, light blooming at the end of the nave
	flash(Color(1, 0.95, 0.8, 0.55), 2.0)
	shake(1.2)
	create_tween().tween_property(far_light, "modulate:a", 0.9, 2.0)
	var title := TextureRect.new()
	title.texture = load("res://assets/v4/title_ka.png" if UiTheme.is_ka() else "res://assets/v4/title_en.png")
	title.stretch_mode = TextureRect.STRETCH_SCALE
	title.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tsz: Vector2 = title.texture.get_size()
	title.position = Vector2(vs.x * 0.5 - tsz.x * 0.5, vs.y * 0.42 - tsz.y * 0.5)
	title.size = tsz
	title.modulate = Color(1, 1, 1, 0)
	ui.add_child(title)
	ui.move_child(title, caption.get_index())
	var ttw := create_tween()
	ttw.tween_property(title, "modulate:a", 1.0, 2.5)
	await at(T_SUB)
	if _skipped: return
	var sub := Label.new()
	sub.text = tr("ONLY HER SONG REMAINED.")
	sub.add_theme_font_size_override("font_size", UiTheme.fs(10))
	sub.add_theme_color_override("font_color", Color(0.86, 0.8, 0.66))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.position = Vector2(0, title.position.y + tsz.y + 4)
	sub.size = Vector2(vs.x, 14)
	sub.modulate.a = 0.0
	ui.add_child(sub)
	ui.move_child(sub, caption.get_index())
	create_tween().tween_property(sub, "modulate:a", 1.0, 2.0)
	await at(T_END - 1.6)
	if _skipped: return
	await fade_to(1.0, 1.6)
	if _skipped: return
	finish()

# ------------------------------------------------------------------ shots
## Wide: the ruined hall, a shaft of moonlight through the broken vault, the stranger on the floor.
func _shot_hall() -> void:
	shot = "hall"
	solid(Color(0.02, 0.02, 0.04))
	var base := Vector2(vs.x * 0.5, vs.y - 140.0)    # floor of the 280-px plates sits just above the letterbox
	pic("res://assets/v4/hall_far.png", base, 0.35, 1.0, -8)
	var ray := pic("res://assets/v4/light_ray.png", Vector2(vs.x * 0.5 + 6, vs.y - 150.0), 0.6, 1.0, -6)
	ray.scale = Vector2(1.4, 1.0)
	ray.modulate = Color(0.75, 0.82, 1.0, 0.55)
	pic("res://assets/v4/hall_mid.png", base, 0.7, 1.0, -4)
	ilyan = anim("ilyan", "rest", Vector2(vs.x * 0.5 + 6, vs.y - 38), 1.0, 1.0, 1)
	light("light_pale", Vector2(vs.x * 0.5 + 6, vs.y - 50), 2.4, 0.3, 1.0, 2)
	pic("res://assets/v4/hall_near.png", Vector2(vs.x * 0.5, vs.y - 120.0), 1.5, 1.0, 6)
	motes(Color(0.8, 0.85, 1.0, 0.7), 40, false, 7, 6.0)

## Close-up: his face — the ceramic half-mask with its painted tear, one human eye.
func _shot_face() -> void:
	shot = "face"
	gradient_bg(Color(0.05, 0.05, 0.08), Color(0.12, 0.12, 0.18))
	light("light_pale", Vector2(vs.x * 0.68, vs.y * 0.3), 3.0, 0.25, 0.3, -5)
	face = anim("v4film", "face", Vector2(vs.x * 0.5, vs.y * 0.5 + 8), 1.0, 2.0, 1)
	face.pause()
	motes(Color(0.8, 0.85, 1.0, 0.6), 18, false, 7, 4.0)

## Close-up: two bandaged hands around the broken music box.
func _shot_hands() -> void:
	shot = "hands"
	gradient_bg(Color(0.04, 0.04, 0.07), Color(0.1, 0.09, 0.12))
	hands = anim("v4hands", "hands", Vector2(vs.x * 0.5, vs.y * 0.5 + 18), 1.0, 2.0, 1)
	hands.pause()
	light("light_warm", Vector2(vs.x * 0.5, vs.y * 0.5), 2.0, 0.12, 1.0, 2)
	motes(Color(0.8, 0.85, 1.0, 0.5), 14, false, 7, 4.0)

## Memory: amber light, a faceless girl singing, motes rising. Never her face, never her name.
func _shot_memory() -> void:
	shot = "memory"
	set_tint(Color(1, 0.96, 0.9), 0.01)
	gradient_bg(Color(0.55, 0.32, 0.16), Color(0.95, 0.72, 0.42))
	var sun := light("light_warm", Vector2(vs.x * 0.56, vs.y * 0.36), 7.0, 0.85, 0.2, -6)
	sun.modulate = Color(1, 0.95, 0.8, 0.8)
	for i in 3:
		var r := pic("res://assets/v4/light_ray.png", Vector2(vs.x * (0.38 + i * 0.12), vs.y * 0.3), 0.3, 1.0, -5)
		r.rotation = -0.25 + i * 0.2
		r.modulate = Color(1, 0.92, 0.75, 0.45)
	girl = anim("v4girl", "girl", Vector2(vs.x * 0.56, vs.y - 18), 0.8, 1.0, 1)
	girl.modulate = Color(1, 1, 1, 0.0)
	create_tween().tween_property(girl, "modulate:a", 0.85, 1.6)
	motes(Color(1.0, 0.9, 0.65, 0.9), 50, true, 8, 10.0)

## Behind him: the nave recedes toward a far light; arches slide past as he walks into the dark.
func _shot_nave() -> void:
	shot = "nave"
	arches.clear()
	set_tint(Color(0.7, 0.72, 0.85), 0.01)
	gradient_bg(Color(0.05, 0.05, 0.08), Color(0.12, 0.11, 0.13))
	# the far opening: a pale doorway of light the arches stand out against
	var door := ColorRect.new()
	door.color = Color(0.75, 0.68, 0.55)
	door.size = Vector2(22, 40)
	door.position = Vector2(vs.x * 0.5 - 11, vs.y * 0.62 - 40)
	door.z_index = -9
	stage.add_child(door)
	far_light = RoomBuilder.make_light("light_warm", Vector2(vs.x * 0.5, vs.y * 0.55), 4.5, 0.55)
	far_light.z_index = -10
	stage.add_child(far_light)
	var core := RoomBuilder.make_light("light_pale", Vector2(vs.x * 0.5, vs.y * 0.55), 1.6, 0.8)
	core.z_index = -9
	stage.add_child(core)
	for i in 6:
		var s := Sprite2D.new()
		s.texture = load("res://assets/v4/arch.png")
		s.centered = true
		stage.add_child(s)
		arches.append({"node": s, "d": i * 0.21})
	var flr := ColorRect.new()
	flr.color = Color(0.05, 0.045, 0.06)
	flr.position = Vector2(-20, vs.y * 0.62)
	flr.size = Vector2(vs.x + 40, vs.y)
	flr.z_index = -8
	stage.add_child(flr)
	walker = Sprites.make("v4back", "walk")
	walker.z_index = 20
	walker.position = Vector2(vs.x * 0.5, vs.y - 26)
	walker.scale = Vector2(2, 2)
	stage.add_child(walker)
	motes(Color(0.85, 0.85, 1.0, 0.6), 30, false, 21, 6.0)
	film_process(0.0)

func finish() -> void:
	if _done:
		return
	_done = true
	music.stop()
	if replay:
		Game.to_title()
	else:
		Game.change_scene_to("res://scenes/world.tscn")
