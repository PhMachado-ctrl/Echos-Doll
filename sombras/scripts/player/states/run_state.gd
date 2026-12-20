extends State
## Correndo (Shift). Os primeiros frames da corrida dão invulnerabilidade.

# Invulnerabilidade curta no começo da corrida. O cooldown impede abusar alternando andar/correr.
func enter(_msg := {}) -> void:
	if player.run_iframe_cd <= 0.0:
		player.invulnerable_time = maxf(player.invulnerable_time, player.run_iframes)
		player.run_iframe_cd = 0.8

# Correr usa run_speed. Se o jogador segurar o botão de mirar, ground_transitions troca para Walk
# (não dá para correr atirando).
func physics_update(delta: float) -> void:
	player.apply_gravity(delta)
	player.move_horizontal(player.input_x() * player.run_speed, delta)
	player.move_and_slide()
	player.ground_transitions("Run")
