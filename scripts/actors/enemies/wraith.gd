extends Enemy
## CANDLE WRAITH — a shroud of wax that drifts toward warmth. Telegraphs with a flare, then swoops.

var _base_y := 0.0
var _swoop_dir := Vector2.ZERO
var _cool := 1.5

func setup() -> void:
	sprite_name = "wraith"
	max_hp = 4
	flying = true
	body_size = Vector2(12, 14)
	hurt_size = Vector2(16, 20)
	knock_mult = 0.6

func on_ready() -> void:
	_base_y = position.y - 24
	position.y = _base_y
	play("fly")

func ai(delta: float) -> void:
	_cool -= delta
	var d := to_player()
	match state:
		"idle", "stagger":
			play("fly")
			face_player()
			var target := Vector2(home.x + sin(Time.get_ticks_msec() / 900.0) * 40, _base_y + sin(Time.get_ticks_msec() / 400.0) * 6)
			if abs(d.x) < 200 and abs(d.y) < 140:
				target = Vector2(player.global_position.x - facing * 50, player.global_position.y - 56)
				if _cool <= 0:
					set_state("flare")
					telegraph(Color(1, 0.8, 0.3))
			velocity = velocity.move_toward((target - global_position) * 2.0, 220 * delta)
		"flare":
			velocity = velocity.move_toward(Vector2.ZERO, 300 * delta)
			play("swoop")
			if state_t > 0.5:
				_swoop_dir = (player.global_position + Vector2(0, -10) - global_position).normalized()
				set_state("swoop")
				Audio.sfx("flame", 0.1, -4.0)
				var h := attack_box(Vector2(0, -6), Vector2(16, 16), 1, 0.55)
				h.position = Vector2.ZERO
		"swoop":
			velocity = _swoop_dir * 210.0
			if state_t > 0.55:
				set_state("idle")
				_cool = randf_range(1.6, 2.4)
				velocity *= 0.3
