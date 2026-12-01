extends Enemy
## CHOIR SHADE — a voice that left its body behind. Appears beside you, sings a ring of notes, fades.

var _sang := false

func setup() -> void:
	sprite_name = "shade"
	max_hp = 6
	flying = true
	body_size = Vector2(12, 30)
	hurt_size = Vector2(16, 34)
	knock_mult = 0.3

func on_ready() -> void:
	play("float")

func blood_color() -> Color:
	return Color(0.9, 0.3, 0.35)

func is_vulnerable() -> bool:
	return state not in ["vanish", "gone", "appear"]

func ai(delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 200 * delta)
	var d := to_player()
	match state:
		"idle", "stagger":
			play("float")
			face_player()
			if abs(d.x) < 200 and abs(d.y) < 130 and state_t > 0.6:
				set_state("sing")
				play("sing")
				telegraph(Color(1, 0.3, 0.35))
				_sang = false
		"sing":
			if state_t > 0.7 and not _sang:
				_sang = true
				Audio.sfx("roar", 0.15, -10.0)
				for i in 8:
					var a := i * TAU / 8.0 + 0.2
					shoot("note", global_position + Vector2(0, -26), Vector2(cos(a), sin(a)) * 70.0, 1, 0.0, 3.5)
			if state_t > 1.6:
				set_state("vanish")
				play("vanish", true)
				contact_enabled = false
		"vanish":
			if state_t > 0.4:
				set_state("gone")
				visible = false
		"gone":
			if state_t > 0.8 and player:
				var side := 1 if randf() < 0.5 else -1
				var nx: float = clamp(player.global_position.x + side * randf_range(50, 80), 20, Game.world.room_size.x - 20)
				global_position = Vector2(nx, player.global_position.y - 6)
				visible = true
				set_state("appear")
				play("appear", true)
		"appear":
			if state_t > 0.35:
				contact_enabled = true
				set_state("idle")
