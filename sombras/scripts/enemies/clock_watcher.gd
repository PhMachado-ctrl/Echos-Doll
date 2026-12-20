class_name ClockWatcher extends Enemy
## Observador do relógio: voa, ignora paredes, aproxima-se devagar. Ao encostar, tenta possuir.
## Aperte o botão esquerdo rápido para se soltar. Se falhar, sua vida máxima diminui.

var sight := 320.0
var latched := false

func _init() -> void:
	max_health = 30
	contact_damage = 1
	move_speed = 38.0
	affected_by_gravity = false
	collision_mask = 0          # atravessa paredes
	size = Vector2(18, 18)
	body_color = Color(0.9, 0.85, 0.6)

func can_hurt() -> bool:
	return not latched

# Em vez de dano direto, tenta possuir o jogador.
func _hit_player(p: Player) -> void:
	if p.start_possession(self):
		latched = true
		attack_cd = 2.0

func _ai(_delta: float) -> void:
	var p := get_player()
	if p == null:
		return
	# Possuindo: fica grudado no jogador.
	if latched:
		global_position = p.global_position + Vector2(0, -6)
		velocity = Vector2.ZERO
		return
	if global_position.distance_to(p.global_position) < sight:
		velocity = (p.global_position - global_position).normalized() * move_speed
	else:
		velocity = velocity.move_toward(Vector2.ZERO, 50.0)

# Chamado pelo estado Possessed. Sucesso: fica atordoado e é afastado. Falha: recua por um tempo.
func on_released(success: bool) -> void:
	latched = false
	var p := get_player()
	if success:
		stun = 1.5
		if p:
			global_position += Vector2(60.0 * -p.facing, -30.0)
	else:
		attack_cd = 3.0
