class_name GallowsRope extends Node2D
## Corda de forca: pontos de teletransporte do boss Trauma Melancólico.

@export var length := 110.0

func _ready() -> void:
	add_to_group("gallows_rope")

# Desenha a viga, a corda e o laço.
func _draw() -> void:
	var rope := Color(0.72, 0.62, 0.4)
	draw_rect(Rect2(-26, -5, 52, 7), Color(0.28, 0.17, 0.1))
	draw_line(Vector2.ZERO, Vector2(0, length), rope, 2.0)
	draw_arc(Vector2(0, length + 8.0), 8.0, 0.0, TAU, 20, rope, 2.0)
