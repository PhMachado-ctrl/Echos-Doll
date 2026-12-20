class_name DistortedProtector extends Enemy
## Protetora Distorcida: corre pelos andares, usa dash e invoca marionetes.
## Ponto fraco: a cabeça (dano x2.5). O corpo recebe só 40% do dano.
##
## Estados (variável mode):
##   run     -> persegue, sobe/desce de andar, decide dash ou invocação
##   windup  -> avisa o dash piscando
##   dash    -> investida; ao acabar entra em recover
##   summon  -> fica PARADA invocando marionetes (janela para atacar)
##   air     -> ataque aéreo que ela emenda DEPOIS de acertar você (dá tempo de correr)
##   recover -> parada, vulnerável, depois de dash ou ataque aéreo
## Armadilha de urso ativada pisando nela: paralisa por 3s (ver on_trap) e, depois, ela QUEBRA a armadilha.

const DASH_SPEED := 360.0

var mode := "run"
var _mode_t := 0.0
var _dash_dir := 1.0
var _dash_cd := 3.0
var _summon_cd := 8.0
var _drop_t := 0.0
var _puppets: Array = []
var head: HeadHitbox

func _init() -> void:
	max_health = 260
	loot_chance = 0.0
	contact_damage = 16          # menos que antes (era 22)
	move_speed = 130.0           # mais lenta que antes (era 150)
	size = Vector2(22, 44)
	body_color = Color(0.55, 0.25, 0.45)
	collision_layer = 8 | 128    # 128: corpo físico do chefe para o jogador (ele atravessa correndo)
	collision_mask = 1 | 2 | 4   # mundo, plataformas e jogador

func _setup() -> void:
	add_to_group("boss")
	head = HeadHitbox.new()
	head.boss = self
	head.position = Vector2(0.0, -size.y / 2.0 - 2.0)
	add_child(head)
	var hv := ColorRect.new()
	hv.size = Vector2(14, 12)
	hv.position = Vector2(-7, -size.y / 2.0 - 8.0)
	hv.color = Color(0.95, 0.8, 0.7)
	add_child(hv)

func _physics_process(delta: float) -> void:
	# Jogador correndo = "fantasma": atravessa o corpo físico do boss, mas o dano por contato continua
	# (o dano usa uma Area2D, que não depende da colisão física).
	var p := get_player()
	if p:
		set_collision_mask_value(3, not p.ghosting)
	super._physics_process(delta)

# O corpo recebe só 40% do dano. A cabeça (HeadHitbox) chama apply_damage com bônus de 2.5x.
func take_damage(amount: int, from_pos := Vector2.ZERO) -> void:
	apply_damage(maxi(1, roundi(amount * 0.4)), from_pos)

## Depois de acertar o jogador ela emenda um ataque aéreo: pula e cai onde você estava.
## Isso dá ~1 segundo para você correr e evita ficar preso na parede tomando dano em sequência.
func _hit_player(p: Player) -> void:
	super._hit_player(p)
	attack_cd = 2.0
	if mode == "run" or mode == "dash":
		_start_air_attack(p)

func _start_air_attack(p: Player) -> void:
	mode = "air"
	_mode_t = 0.0
	_dash_cd = 4.0
	var airtime := 1.1
	var dx := p.global_position.x - global_position.x
	velocity = Vector2(clampf(dx / airtime, -240.0, 240.0), -500.0)

## Ela quebra a armadilha que a prendeu (ver Hazard._breaks_in).
func breaks_traps() -> bool:
	return true

## Armadilha de urso: paralisada por 3 segundos (stun) e volta a perseguir depois.
func on_trap(seconds: float) -> void:
	mode = "run"
	body_rect.color = body_color
	super.on_trap(seconds)

func _ai(delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	_dash_cd -= delta
	_summon_cd -= delta
	_drop_t -= delta
	if _drop_t <= 0.0 and not get_collision_mask_value(2):
		set_collision_mask_value(2, true)
	var dx := p.global_position.x - global_position.x
	var dy := p.global_position.y - global_position.y
	# Mini máquina de estados do boss (ver cabeçalho do arquivo).
	match mode:
		"run":
			velocity.x = signf(dx) * move_speed if absf(dx) > 12.0 else 0.0
			if is_on_floor():
				if dy < -70.0:
					velocity.y = -520.0                      # sobe de andar pulando
				# Desce de andar desligando a colisão com plataformas por 0.35s.
				elif dy > 70.0 and _drop_t <= 0.0:
					_drop_t = 0.35
					set_collision_mask_value(2, false)
				elif _dash_cd <= 0.0 and absf(dx) > 120.0 and absf(dy) < 60.0:
					mode = "windup"; _mode_t = 0.55; _dash_dir = signf(dx); velocity.x = 0.0
				elif _summon_cd <= 0.0:
					mode = "summon"; _mode_t = 1.0; velocity.x = 0.0
		"windup":
			velocity.x = 0.0
			_mode_t -= delta
			body_rect.color = Color(1.0, 0.3, 0.3) if int(_mode_t * 20.0) % 2 == 0 else body_color
			if _mode_t <= 0.0:
				mode = "dash"; _mode_t = 0.4
				body_rect.color = body_color
		"dash":
			velocity.x = _dash_dir * DASH_SPEED
			_mode_t -= delta
			if _mode_t <= 0.0:
				mode = "recover"; _mode_t = 0.6; _dash_cd = 4.5
		"summon":
			# Fica parada e piscando roxo enquanto invoca: é a janela para atacá-la.
			velocity.x = 0.0
			_mode_t -= delta
			body_rect.color = Color(0.75, 0.3, 0.95) if int(_mode_t * 8.0) % 2 == 0 else body_color
			if _mode_t <= 0.0:
				body_rect.color = body_color
				_summon()
				mode = "recover"; _mode_t = 0.4; _summon_cd = 12.0
		"air":
			# Mantém a velocidade horizontal do pulo; ao pousar, onda de choque e pausa.
			_mode_t += delta
			if _mode_t > 0.25 and is_on_floor() and velocity.y >= 0.0:
				_slam(p)
				mode = "recover"; _mode_t = 1.2; velocity.x = 0.0
		"recover":
			velocity.x = 0.0
			_mode_t -= delta
			if _mode_t <= 0.0:
				mode = "run"

## Pouso do ataque aéreo: onda de choque que só acerta quem ficou perto e no chão.
func _slam(p: Player) -> void:
	var wave := ColorRect.new()
	wave.size = Vector2(120, 6)
	wave.color = Color(1.0, 0.6, 0.9, 0.7)
	get_parent().add_child(wave)
	wave.global_position = global_position + Vector2(-60.0, size.y / 2.0 - 6.0)
	var tw := wave.create_tween()
	tw.tween_property(wave, "modulate:a", 0.0, 0.3)
	tw.tween_callback(wave.queue_free)
	if absf(p.global_position.x - global_position.x) < 60.0 and absf(p.global_position.y - global_position.y) < 40.0:
		p.take_damage(14, global_position)

## Invoca uma marionete na frente do boss. Varia entre baixa (28px, dá para pular) e alta (80px, não dá).
## Máximo de 4 ao mesmo tempo. Nunca nasce em cima do jogador (evita prendê-lo na parede).
func _summon() -> void:
	_puppets = _puppets.filter(func(m): return is_instance_valid(m))
	if _puppets.size() >= 4:
		_puppets[0].queue_free()
		_puppets.remove_at(0)
	var m := Marionette.new()
	if randf() < 0.5:
		m.size = Vector2(14, 80)
		m.max_health = 14
		m.body_color = Color(0.5, 0.4, 0.3)
	else:
		m.size = Vector2(14, 28)
	var p := get_player()
	var dir := signf(p.global_position.x - global_position.x) if p else 1.0
	var x := global_position.x + dir * 80.0
	if p and absf(x - p.global_position.x) < 50.0:
		x = global_position.x - dir * 80.0
	var feet_y := global_position.y + size.y / 2.0
	m.position = Vector2(x, feet_y - m.size.y / 2.0)
	get_parent().add_child(m)
	_puppets.append(m)
