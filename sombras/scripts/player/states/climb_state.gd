extends State
## Escada. Não pode atirar aqui.

var ladder: Ladder

# Desliga a colisão com plataformas (camada 2) para atravessá-las e centraliza o jogador na escada.
func enter(_msg := {}) -> void:
	ladder = player.get_ladder() as Ladder
	player.set_collision_mask_value(2, false)   # atravessa plataformas
	player.velocity = Vector2.ZERO
	if ladder:
		player.global_position.x = ladder.global_position.x

func exit() -> void:
	player.set_collision_mask_value(2, true)

func physics_update(_delta: float) -> void:
	if ladder == null or not is_instance_valid(ladder):
		machine.change("Jump", {"fall": true})
		return
	# W/S sobem e descem. Neste estado não há gravidade nem tiro.
	var dir := Input.get_axis("move_up", "move_down")
	player.velocity = Vector2(0.0, dir * player.climb_speed)
	player.move_and_slide()
	var feet := player.global_position.y + 20.0
	# Pular solta da escada, com impulso lateral conforme A/D.
	if Input.is_action_just_pressed("jump"):
		player.ladder_cooldown = 0.25
		player.velocity.x = player.input_x() * player.walk_speed
		machine.change("Jump")
		return
	# Chegou ao topo: sai da escada. O cooldown evita agarrar a escada de novo imediatamente.
	if dir < 0.0 and feet <= ladder.top_y() + 1.0:
		player.ladder_cooldown = 0.2
		machine.change("Idle")
	elif dir > 0.0 and player.is_on_floor():
		machine.change("Idle")
