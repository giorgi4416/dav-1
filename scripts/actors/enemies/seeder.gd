extends Enemy
## ASH SEEDER — a mourner who knelt so long she took root. Lobs pale seeds; parry to send them back.

var _cool := 1.0

func setup() -> void:
	sprite_name = "seeder"
	max_hp = 6
	body_size = Vector2(14, 30)
	hurt_size = Vector2(16, 34)
	gravity = 900.0
	knock_mult = 0.0

func on_ready() -> void:
	play("idle")

func ai(delta: float) -> void:
	velocity.x = 0
	_cool -= delta
	var d := to_player()
	match state:
		"idle", "stagger":
			play("idle")
			if _cool <= 0 and abs(d.x) < 210 and abs(d.y) < 120:
				set_state("shoot")
				play("shoot", true)
				telegraph(Color(1, 1, 0.85))
		"shoot":
			if state_t > 0.45 and state_t - get_physics_process_delta_time() <= 0.45:
				Audio.sfx("shoot", 0.1)
				var dx := d.x
				for i in 3:
					var t := 0.9 + i * 0.12
					var vx := dx / t
					var vy := (d.y - 0.5 * 420.0 * t * t) / t
					shoot("seed", global_position + Vector2(0, -36), Vector2(vx, vy - 20), 1, 420.0, 3.0)
			if state_t > 0.9:
				set_state("idle")
				_cool = randf_range(1.8, 2.6)
