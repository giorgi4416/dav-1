extends Boss
## THE THOUSAND-VOICED CANTOR — conducts rings of song, drops the Underchoir's bells, calls his shades.

var _rings := 0

func setup() -> void:
	super.setup()
	boss_id = "cantor"
	sprite_name = "cantor"
	max_hp = 120
	body_size = Vector2(30, 70)
	hurt_size = Vector2(34, 72)
	sprite_faces_right = false

func light_name() -> String:
	return "light_red"

func choose_attacks() -> Array:
	var a := ["rings", "bells", "teleport"]
	if abs(to_player().x) < 70:
		a.append("slam")
	if phase >= 2:
		a.append("choir")
	a.shuffle()
	return a

func idle_move(delta: float) -> void:
	face_player()
	var ty := floor_y - 6.0 + sin(Time.get_ticks_msec() / 600.0) * 4.0
	velocity.y = (ty - position.y) * 3.0
	velocity.x = move_toward(velocity.x, sign(to_player().x) * 20.0, 100 * delta)
	play("idle")

func start_attack(a: String) -> void:
	velocity.x = 0
	match a:
		"rings": play("sing", true); telegraph(Color(1, 0.3, 0.35)); _rings = 0
		"bells":
			play("conduct", true); telegraph(Color(0.9, 0.6, 0.4))
			for i in 4 + phase:
				var x: float = clamp(player.global_position.x + randf_range(-90, 90), 24.0, arena_x(1.0) - 24.0)
				falling(x, 0.9 + i * 0.25, "note", 2)
		"teleport":
			play("idle")
			var t := create_tween()
			t.tween_property(self, "modulate:a", 0.0, 0.3)
			t.tween_callback(func():
				var side := -1.0 if player.global_position.x > arena_x(0.5) else 1.0
				position.x = arena_x(0.5 + side * 0.32))
			t.tween_property(self, "modulate:a", 1.0, 0.3)
		"slam": play("slam", true); telegraph(Color(1, 0.3, 0.2))
		"choir":
			play("conduct", true); telegraph(Color(1, 0.3, 0.35))
			var sh = load("res://scripts/actors/enemies/shade.gd").new()
			sh.position = Vector2(clamp(player.global_position.x + randf_range(-80, 80), 30.0, arena_x(1.0) - 30.0), floor_y)
			Game.world.entities.add_child(sh)

func run_attack(a: String, delta: float) -> void:
	velocity.y = (floor_y - 6.0 - position.y) * 3.0
	match a:
		"rings":
			var n := 2 + phase
			if _rings < n and state_t > 0.6 + _rings * 0.55:
				ring_shot(global_position + Vector2(0, -60), 10 + phase * 2, 62.0 + phase * 8, "note", _rings * 0.3)
				Audio.sfx("roar", 0.2, -12.0)
				_rings += 1
			if state_t > 0.8 + n * 0.55: finish(1.0)
		"bells":
			if state_t > 2.4: finish(0.8)
		"teleport":
			if state_t > 0.7: finish(0.4)
		"slam":
			if state_t > 0.7 and state_t - delta <= 0.7:
				Audio.sfx("slam"); Fx.shake(4, 0.3)
				for s in [-1, 1]:
					var h := Hitbox.make("enemy", Vector2.ZERO, Vector2(40, 40), {"damage": 2, "knockback": Vector2(200, -160), "parryable": false, "source": self}, 0.15)
					h.position = Vector2(s * 30, -20)
					add_child(h)
					shoot("shock", Vector2(global_position.x + s * 40, floor_y - 8), Vector2(s * 150, 0), 1, 0, 1.6, false)
			if state_t > 1.4: finish(1.0)
		"choir":
			if state_t > 1.2: finish(1.2)
