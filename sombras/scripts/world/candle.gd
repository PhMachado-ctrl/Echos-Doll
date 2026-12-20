class_name Candle extends Node2D
## Vela: aperte E perto dela para acender. Depois de um instante ela incendeia os inflamáveis próximos.

var lit := false
var _timer := 0.0
var _cooldown := 0.0

func _ready() -> void:
	add_to_group("candles")

# Acesa com E (perto). Após 1.5s incendeia os inflamáveis a até 90px e entra em recarga.
func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if lit:
		_timer -= delta
		if _timer <= 0.0:
			lit = false
			_cooldown = 3.0
			for f in get_tree().get_nodes_in_group("flammables"):
				var f2 := f as Node2D
				if f2.global_position.distance_to(global_position) < 90.0:
					f2.ignite()
	else:
		var p := get_tree().get_first_node_in_group("player") as Node2D
		if p and _cooldown <= 0.0 and p.global_position.distance_to(global_position) < 40.0 \
				and Input.is_action_just_pressed("interact"):
			lit = true
			_timer = 1.5
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-2, -12, 4, 12), Color(0.9, 0.88, 0.75))
	if lit:
		draw_colored_polygon(PackedVector2Array([Vector2(-3, -12), Vector2(0, -22), Vector2(3, -12)]), Color(1.0, 0.7, 0.2))
	elif _cooldown <= 0.0:
		draw_string(ThemeDB.fallback_font, Vector2(-4, -16), "E", HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
