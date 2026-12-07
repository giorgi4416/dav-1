extends StoryFrames
## THE GREAT SILENCE — the revelation at the Threshold of the Last Bell, told in six story frames.
## (Replaces the 4.0 animated film; the words are the film's own, so nothing of the story is lost.)

var replay := false
var _return_to_world := false

func _ready() -> void:
	replay = Game.flag("_replay_prologue") or Game.flag("_replay_film")
	Game.state.flags.erase("_replay_prologue")
	Game.state.flags.erase("_replay_film")
	_return_to_world = Game.flag("_revelation_return")
	Game.state.flags.erase("_revelation_return")
	setup_frames("res://assets/audio/music/prologue.ogg")
	_run()

func _run() -> void:
	await get_tree().process_frame
	music.play()
	# I. the city as it was: lamplit, alive
	await picture(func(): region_plate("parish", Color(1.0, 0.86, 0.74)), 0.2, 2.4)
	await words("Orvela, before the Silence.", 0.5)
	# II. the Silence: rain over the graves, the mourners with their heads bowed
	await picture(_mourners)
	await words("Then the Great Silence came. Every house lost someone.", 0.5)
	# III. the Mourning Bell, raised by the bellwright
	await picture(func():
		plate("mem_bell", 250)
		figure("memfolk", "father", 214, 190, false, 0, 3))
	await words("So we built a bell, to carry our grief away.", 0.5)
	# IV. dawn over the rooftops: the Bell rings, and the city forgets
	await picture(func(): plate("mem_rooftop", 300))
	await words("It worked. We forgot what we had lost.")
	await words("Then, whom.", 0.6)
	# V. an attic in the rain: a girl teaching her brother a song
	await picture(func(): _attic(true), 1.4, 1.8)
	await words("Eda:  \"It's the song for when the rain is too loud.\"")
	await words("\"I hum it, and you hum it back.\"")
	await words("\"Keep it. Then you'll always have the song.\"", 0.5)
	# VI. the same attic, the same rain — and he is alone
	await picture(func(): _attic(false), 1.6, 2.2)
	await words("Only the song remained.", 1.5)
	if _skipped:
		return
	await fade_to(1.0, 2.0)
	finish()

func _mourners() -> void:
	plate("mem_names", 300, Color(0.86, 0.88, 0.96))
	for i in 5:
		var m := figure("memfolk", "mourner", 230 + i * 34 + (i % 2) * 6, 190, i > 2, 0, 3)
		m.modulate = Color(0.72, 0.72, 0.8)
	figure("memfolk", "grave", 330, 186, false, 0, 2)

func _attic(both: bool) -> void:
	plate("mem_lullaby", 220)
	if both:
		figure("kids", "eda_hum", 196, 152, true)
	figure("kids", "ilyan_listen" if both else "ilyan_idle", 160, 152)

func finish() -> void:
	if _done:
		return
	_done = true
	Game.mark_seen("prologue")
	music.stop()
	if replay:
		Game.to_title()
	else:
		# shown once in the story (Threshold of the Last Bell): the World resumes from memory
		Game.change_scene_to("res://scenes/world.tscn")
