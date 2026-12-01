extends Enemy
## DROWNED BELLRINGER — still carries the bell he was told to ring at dawn, now as a shield.
## Blocks light frontal blows. Break the guard with a heavy, a Toll Strike or a riposte —
## or strike while the bell is raised. The slam cannot be parried: roll through it.

func setup() -> void:
	sprite_name = "bellringer"
	max_hp = 11
	body_size = Vector2(16, 34)
	hurt_size = Vector2(20, 36)
	poise = 3
	knock_mult = 0.4

func on_ready() -> void:
	play("walk")

func blood_color() -> Color:
	return Color(0.56, 0.88, 0.84)

func blocks(info: Dictionary) -> bool:
	if info.get("heavy", false) or state in ["raise", "recover", "stagger"]:
		return false
	var src = info.get("source")
	var from_x: float = src.global_position.x if src and is_instance_valid(src) else info.get("position", global_position).x
	return sign(from_x - global_position.x) == facing

func ai(delta: float) -> void:
	var d := to_player()
	match state:
		"idle", "stagger":
			play("walk")
			if abs(d.x) < 170 and abs(d.y) < 50:
				set_state("chase")
			else:
				patrol(12.0, delta)
		"chase":
			face_player()
			play("walk")
			velocity.x = move_toward(velocity.x, facing * 26.0 if ground_ahead(14) else 0.0, 300 * delta)
			if abs(d.x) < 46:
				set_state("raise")
				velocity.x = 0
				play("raise")
				telegraph(Color(1, 0.3, 0.2))
		"raise":
			velocity.x = 0
			if state_t > 0.7:
				set_state("slam")
				play("slam", true)
				Audio.sfx("slam", 0.05)
				Fx.shake(3, 0.2)
				attack_box(Vector2(18, -10), Vector2(30, 22), 2, 0.15, false, Vector2(200, -160))
				var p := shoot("shock", global_position + Vector2(facing * 26, -8), Vector2(facing * 140, 0), 1, 0, 1.0, false)
				p.hits_walls = true
		"slam":
			if state_t > 0.3:
				set_state("recover")
		"recover":
			velocity.x = 0
			if state_t > 0.9:
				set_state("chase")
