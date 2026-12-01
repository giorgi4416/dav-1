extends Boss
## ONDREL, SAINT OF THE GLASS — hovers over the basin. Beams across the room, rains glass, sends tear-orbs.
## She descends to the water after each rite: that is when the blade can reach her (Toll Strike reaches higher).

var _side := 1
var _beam_y := 0.0
var _orbs := 0
var _beam_line: Line2D

func setup() -> void:
	super.setup()
	boss_id = "ondrel"
	sprite_name = "ondrel"
	max_hp = 100
	body_size = Vector2(30, 60)
	hurt_size = Vector2(32, 62)
	sprite_faces_right = false

func light_name() -> String:
	return "light_cool"

func on_ready() -> void:
	super.on_ready()
	position.y = floor_y - 10

func choose_attacks() -> Array:
	var a := ["beam", "orbs", "rain"]
	a.shuffle()
	var out := []
	for x in a:
		out.append(x)
		out.append("descend")
	return out

func idle_move(delta: float) -> void:
	face_player()
	var tx := arena_x(0.5 + _side * 0.3)
	var ty := floor_y - 70.0 + sin(Time.get_ticks_msec() / 500.0) * 6.0
	velocity = velocity.move_toward((Vector2(tx, ty) - position) * 2.0, 300 * delta)
	play("idle")

func start_attack(a: String) -> void:
	match a:
		"beam":
			velocity = Vector2.ZERO
			play("beam", true); telegraph(Color(0.8, 1, 1))
			# low beam (jump it) or high beam (stay grounded)
			_beam_y = floor_y - (8.0 if randf() < 0.55 else 40.0)
			_beam_line = Line2D.new()
			_beam_line.width = 1
			_beam_line.default_color = Color(0.56, 0.88, 0.84, 0.6)
			_beam_line.points = [Vector2(0, _beam_y), Vector2(arena_x(1.0), _beam_y)]
			_beam_line.z_index = 7
			Game.world.fx.add_child(_beam_line)
		"orbs": play("idle", true); telegraph(Color(0.7, 1, 1)); _orbs = 0
		"rain":
			play("rain", true); telegraph(Color(0.9, 1, 1))
			for i in 7 + phase * 3:
				falling(randf_range(24, arena_x(1.0) - 24), 0.8 + i * 0.13, "glass", 1)
		"descend":
			play("idle"); _side = -_side

func run_attack(a: String, delta: float) -> void:
	match a:
		"beam":
			velocity = Vector2.ZERO
			if state_t > 0.9 and state_t - delta <= 0.9:
				Audio.sfx("glass"); Fx.flash(Color(0.7, 1, 1, 0.3), 0.3)
				_beam_line.width = 10
				_beam_line.default_color = Color(0.85, 1, 1, 0.85)
				var h := Hitbox.make("enemy", Vector2.ZERO, Vector2(arena_x(1.0), 10), {"damage": 2, "knockback": Vector2(100, -120), "parryable": false, "source": self}, 0.45)
				h.position = Vector2(arena_x(0.5), _beam_y)
				Game.world.entities.add_child(h)
			if state_t > 1.4:
				if is_instance_valid(_beam_line): _beam_line.queue_free()
				finish(0.6)
		"orbs":
			velocity = velocity.move_toward(Vector2.ZERO, 300 * delta)
			var n := 3 + phase
			if _orbs < n and state_t > 0.5 + _orbs * 0.35:
				aimed(global_position + Vector2(0, -50), 95.0, "glass", randf_range(-0.2, 0.2))
				Audio.sfx("shoot", 0.1, -4.0)
				_orbs += 1
			if state_t > 0.8 + n * 0.35: finish(0.6)
		"rain":
			velocity = velocity.move_toward(Vector2.ZERO, 300 * delta)
			if state_t > 2.6: finish(0.4)
		"descend":
			# sink to the water — vulnerable to the blade
			var target := Vector2(position.x, floor_y + 6)
			velocity = (target - position) * 3.0
			if state_t > 2.4 - phase * 0.3: finish(0.2)
