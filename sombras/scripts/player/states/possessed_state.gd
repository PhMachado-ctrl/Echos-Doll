extends State
## Possuído pelo Observador do Relógio: aperte o botão esquerdo rápido para se soltar.

var enemy: Node
var struggle := 0.0
# Tempo máximo para se soltar antes de perder vida máxima.
var time_left := 4.0

func enter(msg := {}) -> void:
	enemy = msg.get("enemy")
	struggle = 0.0
	time_left = 4.0
	player.velocity = Vector2.ZERO

func exit() -> void:
	player.struggle_ratio = 0.0

func physics_update(delta: float) -> void:
	player.velocity = Vector2.ZERO
	struggle = maxf(0.0, struggle - 0.25 * delta)
	# Cada clique enche a barra de luta; ela também esvazia devagar.
	if Input.is_action_just_pressed("shoot"):
		struggle += 0.14
	player.struggle_ratio = struggle
	# Enquanto possuído, perde vida aos poucos (nunca abaixo de 1).
	player.drain_health(6.0 * delta)
	time_left -= delta
	if struggle >= 1.0:
		_release(true)
	elif time_left <= 0.0:
		_release(false)

# Fim da possessão: sucesso afasta o inimigo; falha diminui a vida máxima.
func _release(success: bool) -> void:
	if is_instance_valid(enemy) and enemy.has_method("on_released"):
		enemy.on_released(success)
	if not success:
		player.shrink_max_health()
	if player.health > 0:
		player.invulnerable_time = 1.0
		machine.change("Jump", {"fall": true})
