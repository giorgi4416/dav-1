extends Boss
## SISTER VESSANE, THE CANDLE ABBESS — first guardian. Teaches reading telegraphs, rolling and parrying.
## Volley (parry the wax back!), flame pillars (roll), wax dash (parry it to stun her), and in later phases a slam.

var _dash_dir := 1
var _vol := 0

func setup() -> void:
	super.setup()
	boss_id = "abbess"
	sprite_name = "abbess"
	max_hp = 70
	body_size = Vector2(30, 60)
	hurt_size = Vector2(30, 64)
	sprite_faces_right = true

func choose_attacks() -> Array:
	var d: float = abs(to_player().x)
	var a := ["volley", "pillars", "dash"]
	if phase >= 2:
		a.append("slam" if d < 80 else "pillars")
	a.shuffle()
	if d < 60 and phase >= 2:
		a.push_front("slam")
	return a

func idle_move(delta: float) -> void:
	face_player()
	var d := to_player().x
	var want := 0.0
	if abs(d) > 120: want = sign(d) * 40.0
	elif abs(d) < 50: want = -sign(d) * 30.0
	velocity.x = move_toward(velocity.x, want, 200 * delta)
	velocity.y = (floor_y - position.y) * 4.0
	play("idle")

func start_attack(a: String) -> void:
	velocity = Vector2.ZERO
	match a:
		"volley":
			play("cast", true); telegraph(Color(1, 0.8, 0.4)); _vol = 0
		"pillars":
			play("cast", true); telegraph(Color(1, 0.5, 0.2))
			var n := 3 if phase == 1 else 5
			var px := player.global_position.x
			for i in n:
				var x: float = clamp(px + (i - n / 2) * 44.0, 24.0, arena_x(1.0) - 24.0)
				eruption(x, 0.9 + i * 0.12, "flame_pillar", 1, 56.0)
		"dash":
			face_player(); _dash_dir = facing
			play("dash", true); telegraph(Color(1, 0.9, 0.6))
		"slam":
			face_player(); play("slam", true); telegraph(Color(1, 0.3, 0.2))

func run_attack(a: String, delta: float) -> void:
	match a:
		"volley":
			var shots := 5 if phase == 1 else 7
			if state_t > 0.6 + _vol * 0.18 and _vol < shots:
				var from := global_position + Vector2(0, -70)
				var dx: float = player.global_position.x - from.x + (_vol - shots / 2) * 26.0
				var t := 1.0
				shoot("wax", from, Vector2(dx / t, (player.global_position.y - from.y - 0.5 * 380.0 * t * t) / t), 1, 380.0, 3.0, true)
				Audio.sfx("shoot", 0.1, -4.0)
				_vol += 1
			if state_t > 0.8 + shots * 0.18:
				finish(1.1)
		"pillars":
			if state_t > 1.8: finish(0.9)
		"dash":
			if state_t < 0.65:
				velocity.x = -_dash_dir * 20.0
			elif state_t < 1.35:
				if state_t - delta < 0.65:
					Audio.sfx("dash")
					var h := attack_box(Vector2(10, -30), Vector2(40, 50), 2, 0.7, true, Vector2(220, -140))
				velocity.x = _dash_dir * 260.0
				if (position.x < 30 and _dash_dir < 0) or (position.x > arena_x(1.0) - 30 and _dash_dir > 0):
					velocity.x = 0
			else:
				velocity.x = 0
				if state_t > 1.7: finish(0.9)
		"slam":
			if state_t > 0.75 and state_t - delta <= 0.75:
				Audio.sfx("slam"); Fx.shake(4, 0.3)
				attack_box(Vector2(28, -10), Vector2(40, 24), 2, 0.15, false)
				for s in [-1, 1]:
					shoot("shock", Vector2(global_position.x + s * 30, floor_y - 8), Vector2(s * 150, 0), 1, 0, 1.6, false)
			if state_t > 1.4: finish(1.0)
	velocity.y = (floor_y - position.y) * 4.0
