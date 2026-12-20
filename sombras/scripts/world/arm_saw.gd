class_name ArmSaw extends Node2D
## Serra giratória presa a um braço que gira em torno de um pivô (a posição do nó).
## No centro da lâmina há um botão vermelho: atire nele para INVERTER o sentido do braço.
## A lâmina em si não é "atirável" (só o botão). A lâmina causa dano alto + knockback.

@export var arm_length := 70.0
@export var angular_speed := 1.5      # radianos por segundo
@export var radius := 14.0
@export var damage := 25

var _angle := 0.0
var _dir := 1.0
var _spin := 0.0
var _cooldown := 0.0
var _flash := 0.0
var _blade: Area2D
var _button: SawButton

func _ready() -> void:
	_blade = Area2D.new()
	_blade.collision_layer = 0
	_blade.collision_mask = 4
	var s := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	s.shape = c
	_blade.add_child(s)
	add_child(_blade)
	_button = SawButton.new()
	_button.saw = self
	add_child(_button)

## Inverte o sentido de giro (com um pequeno intervalo para não inverter várias vezes seguidas).
func reverse() -> void:
	if _cooldown > 0.0:
		return
	_dir = -_dir
	_cooldown = 0.4
	_flash = 0.3

func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	_flash = maxf(0.0, _flash - delta)
	_angle += _dir * angular_speed * delta
	_spin += 12.0 * delta
	var pos := Vector2.RIGHT.rotated(_angle) * arm_length
	_blade.position = pos
	_button.position = pos
	for b in _blade.get_overlapping_bodies():
		var p := b as Player
		if p:
			var away := (p.global_position - _blade.global_position).normalized()
			p.take_damage(damage, _blade.global_position, away * 280.0 + Vector2(0.0, -140.0))
	queue_redraw()

func _draw() -> void:
	var pos := Vector2.RIGHT.rotated(_angle) * arm_length
	draw_line(Vector2.ZERO, pos, Color(0.4, 0.4, 0.45), 4.0)           # braço
	draw_circle(Vector2.ZERO, 6.0, Color(0.3, 0.3, 0.35))             # pivô
	var n := 10
	var pts := PackedVector2Array()
	for i in n * 2:
		var a := _spin + i * PI / n
		var r := radius if i % 2 == 0 else radius * 0.72
		pts.append(pos + Vector2.RIGHT.rotated(a) * r)
	draw_colored_polygon(pts, Color(0.85, 0.85, 0.9))
	draw_circle(pos, 6.0, Color(1, 1, 1) if _flash > 0.0 else Color(0.85, 0.15, 0.15))   # botão
