class_name Saw extends Area2D
## Serra giratória. Encostar causa dano alto + knockback.
## - Fixa (travel = 0) e stoppable = true: se você ATIRA nela, ela para por STOP_TIME segundos e nesse
##   tempo não causa dano (dá para passar como se não tivesse colisão).
## - Patrulha (travel != 0): vai e volta na direção de travel (horizontal, vertical ou diagonal).
##   Use stoppable = false para a serra "sem botão" que não pode ser parada.

const STOP_TIME := 3.0

@export var radius := 16.0
@export var damage := 25
@export var travel := Vector2.ZERO
@export var speed := 60.0
@export var wait := 0.0
@export var stoppable := true

var _origin := Vector2.ZERO
var _going := true
var _wait_t := 0.0
var _angle := 0.0
var _stop_t := 0.0

func _ready() -> void:
	_origin = position
	# Camada 8 = os tiros (raycast) enxergam a serra; sem stoppable ela é ignorada pelos tiros.
	collision_layer = 8 if stoppable else 0
	collision_mask = 4              # detecta o jogador
	var s := CollisionShape2D.new()
	var c := CircleShape2D.new()
	c.radius = radius
	s.shape = c
	add_child(s)

func is_stopped() -> bool:
	return _stop_t > 0.0

## Chamado pelo raycast da arma de fogo.
func take_damage(_amount: int, _from_pos := Vector2.ZERO) -> void:
	if stoppable:
		_stop_t = STOP_TIME

func _physics_process(delta: float) -> void:
	if _stop_t > 0.0:
		_stop_t -= delta                  # parada: não gira, não anda, não causa dano
	else:
		_angle += 12.0 * delta
		_move(delta)
		for b in get_overlapping_bodies():
			var p := b as Player
			if p:
				var away := (p.global_position - global_position).normalized()
				p.take_damage(damage, global_position, away * 280.0 + Vector2(0.0, -140.0))
	queue_redraw()

func _move(delta: float) -> void:
	if travel == Vector2.ZERO:
		return
	if _wait_t > 0.0:
		_wait_t -= delta
		return
	var target := _origin + (travel if _going else Vector2.ZERO)
	position = position.move_toward(target, speed * delta)
	if position.is_equal_approx(target):
		_going = not _going
		_wait_t = wait

func _draw() -> void:
	var stopped := _stop_t > 0.0
	var col := Color(0.45, 0.45, 0.5) if stopped else Color(0.85, 0.85, 0.9)
	var n := 10
	var pts := PackedVector2Array()
	for i in n * 2:
		var a := _angle + i * PI / n
		var r := radius if i % 2 == 0 else radius * 0.72
		pts.append(Vector2.RIGHT.rotated(a) * r)
	draw_colored_polygon(pts, col)
	draw_circle(Vector2.ZERO, radius * 0.25, Color(0.25, 0.25, 0.3))
