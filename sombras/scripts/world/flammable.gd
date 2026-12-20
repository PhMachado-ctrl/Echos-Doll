class_name Flammable extends Node2D
## Objeto inflamável (caixote). Quando pega fogo, vira Hazard de fogo e "esquenta" o boss Trauma se ele estiver perto.

@export var size := Vector2(24, 24)
var state := "intact"
var _timer := 0.0

func _ready() -> void:
	add_to_group("flammables")

# Pega fogo: cria um Hazard de fogo e avisa o boss (grupo burn_listeners) se ele estiver a menos de 280px.
func ignite() -> void:
	if state != "intact":
		return
	state = "burning"
	_timer = 8.0
	var h := Hazard.new()
	h.kind = "fire"
	h.size = Vector2(size.x + 16.0, 20.0)
	h.lifetime = 8.0
	h.damage = 6
	h.position = Vector2(0, size.y / 2.0 - 10.0)
	add_child(h)
	for n in get_tree().get_nodes_in_group("burn_listeners"):
		var n2 := n as Node2D
		if n2 and n2.global_position.distance_to(global_position) < 280.0 and n2.has_method("add_burn"):
			n2.add_burn()

func _process(delta: float) -> void:
	if state != "intact":
		_timer -= delta
		if _timer <= 0.0:
			if state == "burning":
				state = "ash"
				_timer = 10.0     # reaparece depois para dar para repetir a estratégia
			else:
				state = "intact"
	queue_redraw()

func _draw() -> void:
	match state:
		"intact":
			draw_rect(Rect2(-size / 2.0, size), Color(0.5, 0.35, 0.18))
			draw_rect(Rect2(-size / 2.0, size), Color(0.3, 0.2, 0.1), false, 2.0)
		"burning":
			draw_rect(Rect2(-size / 2.0, size), Color(0.25, 0.12, 0.05))
		"ash":
			draw_rect(Rect2(-size.x / 2.0, size.y / 2.0 - 4.0, size.x, 4.0), Color(0.2, 0.2, 0.2))
