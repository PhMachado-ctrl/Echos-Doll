extends State

# Parado: aplica gravidade, desacelera e pergunta ao Player se deve mudar de estado
# (andar, correr, pular, escada, atacar).
func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(0.0, delta)
	player.move_and_slide()
	player.ground_transitions("Idle")
