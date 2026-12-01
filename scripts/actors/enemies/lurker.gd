extends Enemy
## GLASS LURKER — a reservoir eel grown from swallowed tears. Hides beneath the surface; spits shards.

var _shots := 0

func setup() -> void:
	sprite_name = "lurker"
	max_hp = 5
	flying = true
	body_size = Vector2(10, 30)
	hurt_size = Vector2(14, 32)
	knock_mult = 0.0
	contact_damage = 1

func on_ready() -> void:
	play("hidden")
	contact_enabled = false

func is_vulnerable() -> bool:
	return state in ["up", "spit", "stagger"]

func ai(delta: float) -> void:
	velocity = Vector2.ZERO
	var d := to_player()
	match state:
		"idle":
			play("hidden")
			contact_enabled = false
			if abs(d.x) < 150 and abs(d.y) < 120 and state_t > 0.8:
				set_state("rise")
				play("rise", true)
				Audio.sfx("splash", 0.1, -4.0)
		"rise":
			if state_t > 0.4:
				set_state("up")
				contact_enabled = true
				play("idle")
				_shots = 0
		"up", "stagger":
			face_player()
			if state_t > 0.5:
				set_state("spit")
				play("spit", true)
				telegraph(Color(0.7, 1, 1))
		"spit":
			if state_t > 0.35:
				var dir := (player.global_position + Vector2(0, -12) - (global_position + Vector2(0, -30))).normalized()
				shoot("glass", global_position + Vector2(facing * 4, -30), dir * 150.0, 1)
				Audio.sfx("glass", 0.1, -6.0)
				_shots += 1
				if _shots >= 2:
					set_state("sink")
					play("sink", true)
				else:
					set_state("up")
					state_t = 0.2
		"sink":
			contact_enabled = false
			if state_t > 0.4:
				# resurface somewhere nearby
				position.x = clamp(home.x + randf_range(-48, 48), 16, Game.world.room_size.x - 16)
				set_state("idle")
