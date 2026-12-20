class_name HeadHitbox extends Area2D
## Ponto fraco: a cabeça. Raycast das armas encontra esta Area2D e repassa o dano multiplicado.

var boss: Enemy
var multiplier := 2.5
var size := Vector2(14, 12)

func _ready() -> void:
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	add_child(s)

# O raycast da arma acerta esta Area2D; repassamos ao boss o dano multiplicado (ponto fraco).
func take_damage(amount: int, from_pos := Vector2.ZERO) -> void:
	if boss:
		boss.apply_damage(roundi(amount * multiplier), from_pos)
