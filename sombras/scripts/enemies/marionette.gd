class_name Marionette extends Enemy
## Marionete invocada pela Protetora: fica parada, bloqueia o caminho e causa dano se você ficar perto demais.
## Existem baixas (dá para pular) e altas (não dá para pular: quebre com tiro/golpe ou contorne). Correr NÃO atravessa marionetes.
## O tamanho/vida são definidos pelo boss logo ao criar (ver DistortedProtector._summon).

var _near := 0.0

func _init() -> void:
	max_health = 8
	contact_damage = 0
	loot_chance = 0.0
	size = Vector2(14, 28)
	body_color = Color(0.7, 0.62, 0.45)
	collision_layer = 8 | 32     # 32 = obstáculo físico sempre sólido para o jogador

## Armadilhas de urso não afetam marionetes.
func on_trap(_seconds: float) -> void:
	pass

# Fica parada. Se o jogador ficar perto por mais de 1.2s, causa dano.
func _ai(delta: float) -> void:
	velocity.x = 0.0
	var p := get_player()
	if p == null:
		return
	if global_position.distance_to(p.global_position) < 55.0:
		_near += delta
	else:
		_near = maxf(0.0, _near - delta)
	if _near > 1.2:
		p.take_damage(12, global_position)
		_near = 0.6
