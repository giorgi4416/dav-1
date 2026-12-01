extends Node
## Ending cinematic + credits. Three tableaux, chosen in the Heart of the Bell.

const Story = preload("res://scripts/data/story.gd")

var stage: Node2D
var caption: Label
var title_l: Label
var ui: Control
var bg: Array = []
var _t := 0.0
var _scroll := false
var credits: Label
var _done := false

func _ready() -> void:
	Game.in_gameplay = false
	Game.world = null
	var ending: String = Game.state.get("ending", "unsung")
	if ending == "":
		ending = "unsung"
	var region := "lastbell" if ending == "lullaby" else "parish"
	var bgl := CanvasLayer.new()
	bgl.layer = -5
	add_child(bgl)
	for i in 3:
		var s := Sprite2D.new()
		s.texture = load("res://assets/bg/%s_%d.png" % [region, i])
		s.centered = false
		s.region_enabled = true
		s.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		bgl.add_child(s)
		bg.append(s)
	stage = Node2D.new()
	bgl.add_child(stage)
	var layer := CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.theme = UiTheme.theme()
	layer.add_child(ui)
	var shade := ColorRect.new()
	shade.color = Color(0, 0, 0, 0.35)
	shade.anchor_right = 1; shade.anchor_top = 0.72; shade.anchor_bottom = 1
	ui.add_child(shade)
	title_l = Label.new()
	title_l.anchor_right = 1; title_l.offset_top = 18; title_l.offset_bottom = 40
	title_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_l.add_theme_font_size_override("font_size", 20)
	title_l.add_theme_color_override("font_color", Color(0.93, 0.82, 0.48))
	title_l.modulate.a = 0
	ui.add_child(title_l)
	caption = Label.new()
	caption.anchor_right = 1; caption.anchor_top = 0.74; caption.anchor_bottom = 1
	caption.offset_left = 20; caption.offset_right = -20
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caption.modulate.a = 0
	ui.add_child(caption)
	_build_tableau(ending)
	Audio.music("ending", 2.0, false)
	_run(ending)

func _vs() -> Vector2:
	return get_viewport().get_visible_rect().size

func _sprite(sheet: String, anim: String, pos: Vector2, flip := false) -> AnimatedSprite2D:
	var s := Sprites.make(sheet, anim)
	s.position = pos
	s.flip_h = flip
	stage.add_child(s)
	return s

func _build_tableau(ending: String) -> void:
	var vs := _vs()
	var gy := vs.y - 20
	var ground := ColorRect.new()
	ground.color = Color(0.08, 0.07, 0.09)
	ground.position = Vector2(0, gy)
	ground.size = Vector2(vs.x, 30)
	stage.add_child(ground)
	match ending:
		"keeper":
			# dawn over the parish; Maud's candles; a girl who hums
			stage.modulate = Color(1.05, 0.9, 0.8)
			_sprite("npcs", "maud", Vector2(vs.x * 0.42, gy))
			var e := _sprite("children", "eda", Vector2(vs.x * 0.55, gy), true)
			e.scale = Vector2(1.4, 1.4)
			_sprite("props16", "candles", Vector2(vs.x * 0.47, gy))
			stage.add_child(RoomBuilder.make_light("light_warm", Vector2(vs.x * 0.47, gy - 8), 1.6, 0.5))
			var bell := RoomBuilder.make_light("light_pale", Vector2(vs.x * 0.75, vs.y * 0.3), 3.0, 0.3)
			stage.add_child(bell)
		"unsung":
			# the city on its knees, weeping, together; first sunlight
			stage.modulate = Color(1.1, 0.95, 0.85)
			var xs := [0.2, 0.3, 0.62, 0.72, 0.82]
			for i in xs.size():
				var p := _sprite("parishioner", "wind", Vector2(vs.x * xs[i], gy), i % 2 == 0)
				p.stop()
			_sprite("npcs", "maud", Vector2(vs.x * 0.45, gy))
			_sprite("npcs", "tobiah", Vector2(vs.x * 0.52, gy), true)
			var il := _sprite("ilyan", "kneel", Vector2(vs.x * 0.38, gy))
			il.frame = 1
			stage.add_child(RoomBuilder.make_light("light_warm", Vector2(vs.x * 0.5, 0), 6.0, 0.25))
		"lullaby":
			# inside the turned Bell: brother and sister, singing
			var il2 := _sprite("ilyan", "heal", Vector2(vs.x * 0.42, gy))
			var hy := _sprite("hymn", "sing", Vector2(vs.x * 0.58, gy - 10))
			hy.scale = Vector2(0.8, 0.8)
			stage.add_child(RoomBuilder.make_light("light_pale", Vector2(vs.x * 0.58, gy - 40), 3.0, 0.45))
			stage.add_child(RoomBuilder.make_light("light_warm", Vector2(vs.x * 0.42, gy - 20), 1.4, 0.5))
	# drifting motes in every ending — memories coming home
	var motes := CPUParticles2D.new()
	motes.amount = 40
	motes.lifetime = 8
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(vs.x * 0.5, 4)
	motes.position = Vector2(vs.x * 0.5, vs.y)
	motes.direction = Vector2(0, -1)
	motes.spread = 20
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 8
	motes.initial_velocity_max = 20
	motes.color = Color(0.93, 0.82, 0.48, 0.8)
	stage.add_child(motes)

func _process(delta: float) -> void:
	_t += delta
	var vs := _vs()
	for i in 3:
		var s: Sprite2D = bg[i]
		s.region_rect = Rect2(_t * (1.0 + i * 3.0), 0, vs.x + 2, 216)
		s.position.y = vs.y - 216
	if _scroll and credits:
		credits.position.y -= delta * 14.0
		if credits.position.y + credits.size.y < -10 and not _done:
			_finish()

func _input(e: InputEvent) -> void:
	if _scroll and ((e is InputEventScreenTouch and e.pressed) or e.is_action_pressed("attack") or e.is_action_pressed("pause")):
		if credits.position.y > 0:
			credits.position.y = min(credits.position.y, 0)
		elif not _done:
			_finish()

func _say(text: String, hold := 3.6) -> void:
	caption.text = text
	var tw := create_tween()
	tw.tween_property(caption, "modulate:a", 1.0, 1.0)
	tw.tween_interval(hold)
	tw.tween_property(caption, "modulate:a", 0.0, 1.0)
	await tw.finished

func _run(ending: String) -> void:
	var data: Dictionary = Story.ENDINGS[ending]
	await get_tree().create_timer(1.5).timeout
	title_l.text = tr(data.title)
	title_l.add_theme_font_size_override("font_size", UiTheme.fs(20))
	create_tween().tween_property(title_l, "modulate:a", 1.0, 2.0)
	await get_tree().create_timer(1.5).timeout
	for line in data.lines:
		await _say(tr(line), 2.6 + line.length() * 0.03)
	create_tween().tween_property(title_l, "modulate:a", 0.0, 1.5)
	await get_tree().create_timer(1.5).timeout
	_roll_credits(ending)

func _roll_credits(ending: String) -> void:
	credits = Label.new()
	credits.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	credits.size = Vector2(_vs().x, 0)
	credits.position = Vector2(0, _vs().y)
	var ec := {"keeper": "The Keeper's Silence", "unsung": "The Unsung Dawn", "lullaby": "Lullaby"}
	var others: String = "\n\n" + (tr("There are three endings.\nEach is a different way to love someone you have lost.") if ending != "lullaby" else tr("You remembered everything."))
	credits.text = tr("THE LAST HYMN\n\nEnding: %s%s\n\n\nIlyan, a pilgrim\nEda, who sang\n\nMaud, the Lamplighter\nTobiah, Keeper of the Slate\nOsk, the Ferryman\nSister Wren\nAurel, the Bellwright\n\nSister Vessane\nMaelor\nSaint Ondrel\nThe Thousand-Voiced Cantor\n\n\nStory, art, music and code\nmade for this game\n\nBuilt with Godot Engine\n\n\nMemories found: %d / 8\nTime: %s\n\n\nThank you for remembering.") % [tr(ec.get(ending, "")), others, Game.memory_count(), _fmt_time(Game.playtime)]
	ui.add_child(credits)
	_scroll = true

func _fmt_time(s: float) -> String:
	var m := int(s) / 60
	return "%d:%02d:%02d" % [m / 60, m % 60, int(s) % 60]

func _finish() -> void:
	_done = true
	Game.save_game()
	Game.to_title()
