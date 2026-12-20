extends State
## Pulo / queda. Não é possível mirar, atirar nem atacar aqui.

# Se veio de uma queda (fall = true) não dá impulso; caso contrário aplica a velocidade do pulo.
func enter(msg := {}) -> void:
	if msg.get("fall", false):
		return
	player.velocity.y = player.jump_velocity

func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	# Controle no ar: mantém o impulso atual (ex.: pulo vindo de uma corrida).
	var spd := maxf(player.walk_speed, absf(player.velocity.x))
	player.move_horizontal(player.input_x() * spd, delta)
	# Pulo variável: soltar o botão cedo corta a subida.
	if Input.is_action_just_released("jump") and player.velocity.y < -120.0:
		player.velocity.y = -120.0     # pulo variável
	player.move_and_slide()
	# Ao aterrissar, volta para um estado de chão.
	if player.is_on_floor() and player.velocity.y >= 0.0:
		player.ground_transitions("Jump")
	# No ar também é possível agarrar uma escada apertando W.
	elif Input.is_action_pressed("move_up") and player.can_grab_ladder_up():
		machine.change("Climb")
