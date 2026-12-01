extends Enemy
## BELL CARRIER — carries a bell no tower will hold. Super-armored; its slam sends a tremor both ways.

func setup() -> void:
	sprite_name = "carrier"
	max_hp = 18
	body_size = Vector2(26, 34)
	hurt_size = Vector2(30, 40)
	poise = 6
	knock_mult = 0.2
	contact_damage = 1

func on_ready() -> void:
	play("walk")

func ai(delta: float) -> void:
	var d := to_player()
	match state:
		"idle", "stagger":
			play("walk")
			if abs(d.x) < 190 and abs(d.y) < 60:
				set_state("chase")
			else:
				patrol(10.0, delta)
		"chase":
			face_player()
			play("walk")
			velocity.x = move_toward(velocity.x, facing * 20.0 if ground_ahead(20) else 0.0, 200 * delta)
			if abs(d.x) < 70:
				set_state("raise")
				velocity.x = 0
				play("raise")
				telegraph(Color(1, 0.4, 0.2))
		"raise":
			velocity.x = 0
			if state_t > 0.85:
				set_state("slam")
				play("slam", true)
				Audio.sfx("slam")
				Fx.shake(5, 0.3)
				Game.haptic(30)
				attack_box(Vector2(18, -14), Vector2(44, 30), 2, 0.18, false, Vector2(220, -180))
				for s in [-1, 1]:
					shoot("shock", global_position + Vector2(s * 22, -8), Vector2(s * 120, 0), 1, 0, 1.6, false)
		"slam":
			if state_t > 0.3:
				set_state("recover")
		"recover":
			velocity.x = 0
			if state_t > 1.1:
				set_state("chase")
