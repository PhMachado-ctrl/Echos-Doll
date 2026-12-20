class_name Ladder extends Area2D

@export var size := Vector2(16, 100)

func _ready() -> void:
	collision_layer = 16
	collision_mask = 0
	monitoring = false
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	add_child(s)
	var v := ColorRect.new()
	v.size = size
	v.position = -size / 2.0
	v.color = Color(0.45, 0.3, 0.15, 0.7)
	add_child(v)

# Alturas usadas pelo jogador para saber quando entrar/sair da escada.
func top_y() -> float:
	return global_position.y - size.y / 2.0

func bottom_y() -> float:
	return global_position.y + size.y / 2.0
