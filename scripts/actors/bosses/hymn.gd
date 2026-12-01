extends Boss
## EDA, THE LAST HYMN — the final encounter. She fights with every guardian's grief at once,
## because she is the one who has been carrying it. She cannot die: at the end, Ilyan must choose.

var _n := 0

func setup() -> void:
	super.setup()
	boss_id = "hymn"
	sprite_name = "hymn"
	max_hp = 150
	body_size = Vector2(30, 60)
	hurt_size = Vector2(32, 62)
	final_boss = true
	music_name = "final"
	wake_range = 220.0

func light_name() -> String:
	return "light_pale"

func on_ready() -> void:
	super.on_ready()
	position.y = floor_y - 20

func choose_attacks() -> Array:
	var a := ["song", "lights"]
	if phase >= 2:
		a += ["pillars", "roots", "beam_low"]
	if phase >= 3:
		a += ["tolls", "song"]
	a.shuffle()
	a.append("rest")
	return a

func idle_move(delta: float) -> void:
	face_player()
	var tx: float = clamp(player.global_position.x + (90.0 if player.global_position.x < arena_x(0.5) else -90.0), 40.0, arena_x(1.0) - 40.0)
	var ty := floor_y - 30.0 + sin(Time.get_ticks_msec() / 520.0) * 8.0
	velocity = velocity.move_toward((Vector2(tx, ty) - position) * 1.5, 220 * delta)
	play("idle")

func start_attack(a: String) -> void:
	_n = 0
	velocity *= 0.2
	match a:
		"song": play("sing", true); telegraph(Color(0.75, 0.8, 1))
		"lights": play("reach", true); telegraph(Color(0.9, 0.9, 1))
		"pillars":
			play("sing", true); telegraph(Color(1, 0.6, 0.3))
			for i in 6:
				eruption(arena_x(0.1 + i * 0.16) + randf_range(-10, 10), 0.9 + (i % 2) * 0.5, "flame_pillar", 1, 60.0)
		"roots": play("reach", true); telegraph(Color(0.8, 0.8, 0.6))
		"beam_low":
			play("reach", true); telegraph(Color(0.8, 1, 1))
			for i in 8:
				falling(randf_range(30, arena_x(1.0) - 30), 0.8 + i * 0.12, "glass", 1)
		"tolls":
			play("sing", true); telegraph(Color(1, 0.9, 0.6))
		"rest":
			play("idle")

func run_attack(a: String, delta: float) -> void:
	match a:
		"song":
			var n := 3 + phase
			if _n < n and state_t > 0.5 + _n * 0.45:
				ring_shot(global_position + Vector2(0, -50), 12, 70.0, "light", _n * 0.26)
				Audio.sfx("roar", 0.15, -14.0)
				_n += 1
			if state_t > 0.7 + n * 0.45: finish(0.9)
		"lights":
			var n2 := 4 + phase * 2
			if _n < n2 and state_t > 0.4 + _n * 0.22:
				aimed(global_position + Vector2(0, -50), 120.0, "light", randf_range(-0.3, 0.3))
				_n += 1
			if state_t > 0.6 + n2 * 0.22: finish(0.8)
		"pillars":
			if state_t > 2.0: finish(0.8)
		"roots":
			if _n < 4 and state_t > 0.4 + _n * 0.3:
				eruption(player.global_position.x, 0.55, "root", 1, 40.0)
				_n += 1
			if state_t > 2.2: finish(0.8)
		"beam_low":
			if state_t > 2.2: finish(0.8)
		"tolls":
			if _n < 3 and state_t > 0.6 + _n * 0.8:
				Audio.sfx("toll", 0.05, -4.0); Fx.shake(3, 0.3)
				for s in [-1, 1]:
					shoot("shock", Vector2(global_position.x + s * 20, floor_y - 8), Vector2(s * 170, 0), 1, 0, 2.0, false)
				_n += 1
			if state_t > 3.0: finish(0.8)
		"rest":
			# she sinks, tired — the opening to strike
			velocity = (Vector2(position.x, floor_y) - position) * 2.0
			if state_t > 1.8 - phase * 0.3: finish(0.3)
