class_name GamePlatform extends AnimatableBody2D
## Plataforma configurável (one-way: dá para subir atravessando por baixo).
## - travel != (0,0): ela se move entre o ponto inicial e (inicial + travel), ida e volta.
##   Use travel = (0, -120) para subir/descer; (120, 0) para ir de lado; diagonais também funcionam.
## - crumbles = true: ao ser pisada, treme, quebra depois de crumble_delay segundos e volta após
##   respawn_time segundos. Funciona tanto em plataforma estática quanto móvel.
## O jogador em cima é carregado junto (AnimatableBody2D com sync_to_physics).

@export var size := Vector2(64, 10)
@export var travel := Vector2.ZERO
@export var speed := 50.0
@export var wait := 0.5              # pausa nas pontas
@export var crumbles := false
@export var crumble_delay := 1.0     # tempo pisando até quebrar
@export var respawn_time := 4.0      # tempo até a plataforma voltar

var _origin := Vector2.ZERO
var _going := true                   # true = indo para o ponto B (origem + travel)
var _wait_t := 0.0
var _crumble_t := -1.0               # >= 0: contagem para quebrar
var _broken_t := -1.0                # >= 0: plataforma quebrada, contando para voltar
var _rect: ColorRect
var _shape: CollisionShape2D
var _sensor: Area2D
var _base_color := Color(0.4, 0.28, 0.18)

func _ready() -> void:
	sync_to_physics = true
	collision_layer = 2              # camada de plataformas
	collision_mask = 0
	_origin = position
	if crumbles:
		_base_color = Color(0.55, 0.42, 0.3)
	elif travel != Vector2.ZERO:
		_base_color = Color(0.3, 0.4, 0.5)
	_shape = CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	_shape.shape = r
	_shape.one_way_collision = true
	add_child(_shape)
	_rect = ColorRect.new()
	_rect.size = size
	_rect.position = -size / 2.0
	_rect.color = _base_color
	add_child(_rect)
	if crumbles:
		# Sensor fininho em cima: detecta o jogador pisando na plataforma.
		_sensor = Area2D.new()
		_sensor.collision_layer = 0
		_sensor.collision_mask = 4
		_sensor.position = Vector2(0, -size.y / 2.0 - 3.0)
		var ss := CollisionShape2D.new()
		var sr := RectangleShape2D.new()
		sr.size = Vector2(size.x - 4.0, 6.0)
		ss.shape = sr
		_sensor.add_child(ss)
		add_child(_sensor)

func _physics_process(delta: float) -> void:
	_move(delta)
	if crumbles:
		_crumble(delta)

# Vai e volta entre a origem e origem + travel. Continua se movendo mesmo quebrada (volta no lugar certo).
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

func _crumble(delta: float) -> void:
	if _broken_t >= 0.0:                         # quebrada: espera para voltar
		_broken_t -= delta
		if _broken_t <= 0.0:
			_restore()
		return
	if _crumble_t < 0.0:                         # intacta: espera alguém pisar
		for b in _sensor.get_overlapping_bodies():
			var p := b as Player
			if p and p.is_on_floor():
				_crumble_t = crumble_delay
				break
	else:                                        # pisada: treme e fica avermelhada
		_crumble_t -= delta
		var k := 1.0 - maxf(_crumble_t, 0.0) / crumble_delay
		_rect.position.x = -size.x / 2.0 + randf_range(-1.5, 1.5) * k
		_rect.color = _base_color.lerp(Color(0.85, 0.3, 0.2), k)
		if _crumble_t <= 0.0:
			_break()

func _break() -> void:
	_shape.set_deferred("disabled", true)        # sem colisão: quem estava em cima cai
	_rect.visible = false
	_crumble_t = -1.0
	_broken_t = respawn_time
	for i in 6:                                  # estilhaços
		var d := ColorRect.new()
		d.size = Vector2(4, 4)
		d.color = _base_color
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-size.x / 2.0, size.x / 2.0), randf_range(-3.0, 3.0))
		var tw := d.create_tween()
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-10.0, 10.0), randf_range(30.0, 70.0)), 0.6)
		tw.parallel().tween_property(d, "modulate:a", 0.0, 0.6)
		tw.tween_callback(d.queue_free)

func _restore() -> void:
	_broken_t = -1.0
	_shape.set_deferred("disabled", false)
	_rect.visible = true
	_rect.position = -size / 2.0
	_rect.color = _base_color
