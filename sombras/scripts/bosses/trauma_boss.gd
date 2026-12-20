class_name TraumaBoss extends Enemy
## Trauma Melancólico: flutua, usa armadura da ignorância (dano drasticamente reduzido).
## Acenda velas (E) para incendiar objetos PERTO dele: cada incêndio tira camadas da armadura.
## Se você se afasta demais, ele se teletransporta para uma corda de forca.

# Armadura da ignorância: sem fogo só 10% do dano passa. Cada incêndio perto dele soma +25%.
const BASE_ARMOR := 0.1      # só 10% do dano passa sem fogo
const PER_STACK := 0.25      # +25% por incêndio
const MAX_STACKS := 5

var burn_stacks := 0
var _burn_timer := 0.0
var _tele_cd := 0.0
var _t := 0.0

func _init() -> void:
	max_health = 320
	loot_chance = 0.0
	contact_damage = 25
	move_speed = 42.0
	affected_by_gravity = false
	collision_mask = 0
	size = Vector2(34, 54)
	body_color = Color(0.3, 0.28, 0.38)

func _setup() -> void:
	add_to_group("burn_listeners")
	add_to_group("boss")

# Multiplicador de dano atual (sobe com burn_stacks).
func armor_multiplier() -> float:
	return minf(BASE_ARMOR + burn_stacks * PER_STACK, 1.5)

# Chamado por Flammable quando pega fogo perto do boss. Os acúmulos decaem com o tempo.
func add_burn() -> void:
	burn_stacks = mini(burn_stacks + 1, MAX_STACKS)
	_burn_timer = 8.0

# O dano recebido é multiplicado pela armadura.
func take_damage(amount: int, from_pos := Vector2.ZERO) -> void:
	super.take_damage(maxi(1, roundi(amount * armor_multiplier())), from_pos)

func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_t += delta
	_tele_cd = maxf(0.0, _tele_cd - delta)
	if burn_stacks > 0:
		_burn_timer -= delta
		if _burn_timer <= 0.0:
			burn_stacks -= 1
			_burn_timer = 6.0
	var to := p.global_position - global_position
	if to.length() > 380.0 and _tele_cd <= 0.0:
		_teleport_to_rope(p)
	elif to.length() > 28.0:
		velocity = to.normalized() * move_speed + Vector2(0.0, sin(_t * 2.0) * 14.0)
	else:
		velocity = Vector2.ZERO
	body_rect.color = body_color.lerp(Color(1.0, 0.45, 0.1), float(burn_stacks) / MAX_STACKS)

# Escolhe a corda de forca mais próxima do jogador e reaparece pendurado nela.
func _teleport_to_rope(p: Player) -> void:
	var best: GallowsRope = null
	var bd := INF
	for r in get_tree().get_nodes_in_group("gallows_rope"):
		var rope := r as GallowsRope
		var d := rope.global_position.distance_to(p.global_position)
		if d < bd:
			bd = d
			best = rope
	if best:
		global_position = best.global_position + Vector2(0.0, best.length)
		velocity = Vector2.ZERO
		_tele_cd = 4.0
