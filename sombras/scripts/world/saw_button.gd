class_name SawButton extends Area2D
## Botão no centro da serra com braço (ArmSaw). Um tiro nele inverte o sentido da serra.

var saw: Node

func _ready() -> void:
	collision_layer = 8              # o raycast das armas enxerga
	collision_mask = 0
	var s := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = 6.0
	s.shape = c
	add_child(s)

func take_damage(_amount: int, _from_pos := Vector2.ZERO) -> void:
	if saw and saw.has_method("reverse"):
		saw.reverse()
