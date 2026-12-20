extends State
## Levando dano: interrompe qualquer estado.
## Na escada: dano leve = continua na escada; dano alto = cai.

var t := 0.0
var duration := 0.4
# hold_ladder = levou dano LEVE na escada e continua nela.
var hold_ladder := false

func enter(msg := {}) -> void:
	t = 0.0
	var heavy: bool = msg.get("heavy", false)
	var from_ladder: bool = msg.get("from_ladder", false)
	var dir: float = msg.get("dir", 1.0)
	# Regra da escada: dano alto derruba o personagem; dano leve mantém ele na escada.
	hold_ladder = from_ladder and not heavy
	duration = 0.6 if heavy else 0.4
	if hold_ladder:
		player.velocity = Vector2.ZERO
		player.set_collision_mask_value(2, false)
	else:
		# Knockback para longe de quem causou o dano (mais forte se o dano for alto).
		player.velocity = Vector2(dir * (170.0 if heavy else 90.0), -190.0 if heavy else -90.0)
		var kb: Vector2 = msg.get("knockback", Vector2.ZERO)
		if kb != Vector2.ZERO:
			player.velocity = kb          # knockback definido por quem causou o dano (espinhos)
		if from_ladder:
			player.ladder_cooldown = 0.5

func exit() -> void:
	player.set_collision_mask_value(2, true)

func physics_update(delta: float) -> void:
	t += delta
	if not hold_ladder:
		player.apply_gravity(delta)
		player.velocity.x = move_toward(player.velocity.x, 0.0, 500.0 * delta)
		player.move_and_slide()
	# Fim do hit: volta para a escada (se for o caso) ou escolhe o estado adequado (cai, anda, parado).
	if t >= duration:
		if hold_ladder and player.get_ladder() != null:
			machine.change("Climb")
		else:
			player.ground_transitions("Hurt")
