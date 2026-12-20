extends State
## Andando. Se estiver mirando (botão direito), a velocidade diminui.

func physics_update(delta: float) -> void:
	# Mirando = velocidade reduzida (aim_walk_speed).
	var speed := player.aim_walk_speed if player.aiming else player.walk_speed
	player.apply_gravity(delta)
	player.move_horizontal(player.input_x() * speed, delta)
	player.move_and_slide()
	player.ground_transitions("Walk")
