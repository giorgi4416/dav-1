extends Enemy
## ASH HOUND — what remains of a faithful dog that waits for a master no one remembers.
## Fast; telegraphs its leap with a crouch. Punish the skid after it lands.

func setup() -> void:
	sprite_name = "hound"
	max_hp = 7
	body_size = Vector2(22, 14)
	hurt_size = Vector2(26, 16)

func on_ready() -> void:
	play("idle")

func blood_color() -> Color:
	return Color(1.0, 0.5, 0.2)

func ai(delta: float) -> void:
	var d := to_player()
	match state:
		"idle", "stagger":
			play("idle")
			velocity.x = move_toward(velocity.x, 0, 600 * delta)
			if abs(d.x) < 190 and abs(d.y) < 60:
				set_state("run")
		"run":
			face_player()
			play("run")
			if not ground_ahead(14):
				velocity.x = 0
			else:
				velocity.x = move_toward(velocity.x, facing * 120.0, 500 * delta)
			if abs(d.x) < 96 and is_on_floor():
				set_state("crouch")
				play("crouch")
				telegraph(Color(1, 0.5, 0.2))
		"crouch":
			velocity.x = move_toward(velocity.x, 0, 900 * delta)
			if state_t > 0.38:
				set_state("leap")
				play("leap")
				velocity = Vector2(facing * 230.0, -210.0)
				Audio.sfx("dash", 0.1, -6.0)
				attack_box(Vector2(10, -8), Vector2(24, 14), 1, 0.5)
		"leap":
			if is_on_floor() and state_t > 0.1:
				set_state("skid")
				play("idle")
				Fx.spawn("dust", global_position + Vector2(0, -12))
		"skid":
			velocity.x = move_toward(velocity.x, 0, 300 * delta)
			if state_t > 0.7:
				set_state("run")
