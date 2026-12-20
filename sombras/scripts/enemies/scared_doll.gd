class_name ScaredDoll extends Enemy
## Boneca assombrada: parada no chão. Se você chega perto, pula e ataca (muito dano).
## Se você sair correndo, ela persegue. Se estiver MIRANDO e andando devagar, ela não ataca.

# Estados: parada (DORMANT), pulo de ataque (LEAP) e perseguição (CHASE).
enum S { DORMANT, LEAP, CHASE }
var state := S.DORMANT
var trigger_range := 150.0
var still_safe_range := 70.0   # parado (Idle) a esta distância ou mais, ela não ataca
var chase_speed := 170.0
var _leap_t := 0.0
var _leap_cd := 0.0

func _init() -> void:
	max_health = 18
	contact_damage = 40
	size = Vector2(14, 22)
	body_color = Color(0.85, 0.8, 0.9)
	# Camada de física PRÓPRIA da boneca (7 = valor 64): não é a do jogador (3) nem a dos outros inimigos (4).
	# Ela colide só com mundo/plataformas; as balas e o corpo a corpo a enxergam pelas máscaras.
	collision_layer = 64
	collision_mask = 1 | 2

# Se o jogador está mirando (andando devagar), a boneca não causa dano.
# "Calmo" = a boneca não ataca: jogador mirando (andando devagar) OU parado a uma distância segura.
func _player_calm(p: Player) -> bool:
	if p.aiming:
		return true
	var dist := global_position.distance_to(p.global_position)
	return p.state_name() == "Idle" and dist >= still_safe_range

func can_hurt() -> bool:
	var p := get_player()
	return p != null and not _player_calm(p)

func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_leap_cd = maxf(0.0, _leap_cd - delta)
	var dx := p.global_position.x - global_position.x
	var dist := global_position.distance_to(p.global_position)
	match state:
		# Parada: se você chega perto sem mirar, ela ataca; se estiver correndo, ela persegue.
		S.DORMANT:
			velocity.x = 0.0
			if dist < trigger_range and not _player_calm(p):
				if p.is_running():
					state = S.CHASE
				else:
					_leap(dx)
		S.LEAP:
			_leap_t -= delta
			if _leap_t <= 0.0 and is_on_floor():
				velocity.x = 0.0
				state = S.CHASE
		# Perseguição: congela se você mirar, desiste se você se afasta, pula de novo se ficar perto.
		S.CHASE:
			if _player_calm(p) and dist < trigger_range * 1.3:
				velocity.x = 0.0
				state = S.DORMANT          # congela se você mirar ou parar
			elif dist > trigger_range * 2.5:
				state = S.DORMANT
			elif dist < 70.0 and is_on_floor() and _leap_cd <= 0.0 and not _player_calm(p):
				_leap(dx)
			else:
				velocity.x = signf(dx) * chase_speed

func _leap(dx: float) -> void:
	velocity = Vector2(signf(dx) * 250.0, -270.0)
	state = S.LEAP
	_leap_t = 0.25
	_leap_cd = 2.0
