extends DrawnFilm
## THE GREAT SILENCE — the revelation at the Threshold of the Last Bell, as a hand-drawn animated film
## (assets/drawn/revelation, built by tools/drawn). The words are the game's own, so nothing of the story is lost.

var replay := false

func _ready() -> void:
	replay = Game.flag("_replay_prologue") or Game.flag("_replay_film")
	Game.state.flags.erase("_replay_prologue")
	Game.state.flags.erase("_replay_film")
	Game.state.flags.erase("_revelation_return")
	if not setup_drawn("revelation"):
		finish()
		return
	_run()

func _run() -> void:
	await play()
	if _skipped:
		return
	await fade_to(1.0, 2.0)
	finish()

func finish() -> void:
	if _done:
		return
	_done = true
	Game.mark_seen("prologue")
	if music:
		music.stop()
	if replay:
		Game.to_title()
	else:
		# shown once in the story (Threshold of the Last Bell): the World resumes from memory
		Game.change_scene_to("res://scenes/world.tscn")
