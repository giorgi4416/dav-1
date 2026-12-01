extends Enemy
## HOLLOW PARISHIONER — shuffles the square with a censer-lantern, forgetting why.
## Teaches: read the wind-up, then dodge or parry the lantern swing.

func setup() -> void:
	sprite_name = "parishioner"
	max_hp = 6
	body_size = Vector2(12, 22)
	hurt_size = Vector2(14, 24)

func on_ready() -> void:
	play("walk")

func ai(delta: float) -> void:
	var d := to_player()
	match state:
		"idle", "stagger":
			play("walk")
			if abs(d.x) < 150 and abs(d.y) < 48:
				set_state("chase")
			else:
				patrol(14.0, delta)
		"chase":
			face_player()
			play("walk")
			if not ground_ahead():
				velocity.x = 0
			else:
				velocity.x = move_toward(velocity.x, facing * 34.0, 300 * delta)
			if abs(d.x) < 34 and abs(d.y) < 30:
				set_state("wind")
				velocity.x = 0
				play("wind", true)
				telegraph()
			elif abs(d.x) > 220:
				set_state("idle")
		"wind":
			velocity.x = 0
			if state_t > 0.55:
				set_state("attack")
				play("attack", true)
				velocity.x = facing * 90
				Audio.sfx("swing2", 0.1)
				attack_box(Vector2(16, -14), Vector2(26, 18), 1, 0.16)
		"attack":
			velocity.x = move_toward(velocity.x, 0, 500 * delta)
			if state_t > 0.7:
				set_state("chase")
