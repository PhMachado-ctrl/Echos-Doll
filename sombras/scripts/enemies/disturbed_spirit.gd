class_name DisturbedSpirit extends Enemy
## Perturbada: flutua de um lado para o outro e ataca quando você chega perto.

var _t := 0.0
var aggro_range := 150.0

func _init() -> void:
	max_health = 12
	contact_damage = 12
	move_speed = 55.0
	affected_by_gravity = false
	size = Vector2(16, 22)
	body_color = Color(0.5, 0.6, 0.85, 0.85)

func _setup() -> void:
	_t = randf() * TAU

# Perto do jogador: avança. Longe: flutua de um lado para o outro (seno/cosseno).
func _ai(delta: float) -> void:
	_t += delta
	var p := get_player()
	if p and global_position.distance_to(p.global_position) < aggro_range:
		velocity = (p.global_position - global_position).normalized() * 125.0
	else:
		velocity = Vector2(cos(_t * 0.8) * move_speed, sin(_t * 1.6) * 25.0)
