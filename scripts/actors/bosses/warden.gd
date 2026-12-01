extends Boss
## MAELOR, THE GRAFTED WARDEN — leaps across his garden, rips roots from the ground, swings his shears.

var _leap_from := Vector2.ZERO
var _leap_to := Vector2.ZERO
var _roots := 0

func setup() -> void:
	super.setup()
	boss_id = "warden"
	sprite_name = "warden"
	max_hp = 90
	body_size = Vector2(36, 56)
	hurt_size = Vector2(36, 60)

func light_name() -> String:
	return "light_red"

func choose_attacks() -> Array:
	var d: float = abs(to_player().x)
	var a := ["leap", "roots"]
	a.append("swipe" if d < 90 else "leap")
	if phase >= 2:
		a.append("rain")
	a.shuffle()
	if d < 56:
		a.push_front("swipe")
	return a

func idle_move(delta: float) -> void:
	face_player()
	var d := to_player().x
	velocity.x = move_toward(velocity.x, sign(d) * 36.0 if abs(d) > 60 else 0.0, 200 * delta)
	position.y = floor_y
	play("idle")

func start_attack(a: String) -> void:
	velocity = Vector2.ZERO
	face_player()
	match a:
		"swipe": play("swipe", true); telegraph(Color(1, 0.6, 0.3))
		"leap":
			play("leap_prep", true); telegraph(Color(1, 0.4, 0.2))
			_leap_from = position
			_leap_to = Vector2(clamp(player.global_position.x, 40.0, arena_x(1.0) - 40.0), floor_y)
		"roots": play("roots", true); telegraph(Color(0.8, 0.8, 0.6)); _roots = 0
		"rain":
			play("roots", true); telegraph(Color(1, 1, 0.9))
			for i in 6 + phase * 2:
				falling(randf_range(30, arena_x(1.0) - 30), 0.9 + i * 0.15, "seed", 1)

func run_attack(a: String, delta: float) -> void:
	match a:
		"swipe":
			if state_t > 0.55 and state_t - delta <= 0.55:
				Audio.sfx("heavy")
				attack_box(Vector2(36, -30), Vector2(56, 44), 2, 0.18, true, Vector2(220, -160))
			if state_t > 1.1: finish(0.9)
		"leap":
			var t0 := 0.55
			var dur := 0.75
			if state_t > t0:
				play("leap")
				var k: float = clamp((state_t - t0) / dur, 0.0, 1.0)
				position.x = lerp(_leap_from.x, _leap_to.x, k)
				position.y = floor_y - sin(k * PI) * 90.0
				if k >= 1.0 and state_t - delta < t0 + dur:
					Audio.sfx("slam"); Fx.shake(5, 0.35); Game.haptic(30)
					Fx.spawn("dust", global_position + Vector2(0, -12), false, 0, 2.0)
					attack_box(Vector2(0, -16), Vector2(60, 30), 2, 0.12, false)
					for s in [-1, 1]:
						shoot("shock", Vector2(global_position.x + s * 30, floor_y - 8), Vector2(s * 160, 0), 1, 0, 1.8, false)
			if state_t > t0 + dur + 0.6: finish(1.0)
		"roots":
			var n := 3 if phase == 1 else 5
			if _roots < n and state_t > 0.4 + _roots * 0.35:
				eruption(player.global_position.x, 0.6, "root", 1, 40.0)
				_roots += 1
			if state_t > 0.6 + n * 0.35 + 0.8: finish(0.8)
		"rain":
			if state_t > 2.6: finish(0.8)
