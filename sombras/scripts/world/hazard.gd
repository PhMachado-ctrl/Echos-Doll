class_name Hazard extends Area2D
## Perigos de cenário: "fire" (fogo no chão, dano periódico), "bear_trap" (armadilha de urso)
## e "spikes" (espinhos: dano muito alto + knockback forte para cima e para longe).
## Armadilha de urso: prende o jogador (1.5s) e PARALISA inimigos (3s, ex.: a Protetora Distorcida).
## Algumas começam desarmadas: o jogador arma com E ficando ao lado delas.

const TRAP_STUN := 3.0          # segundos de paralisia nos inimigos
const ARM_FRAMES := 20          # frames de física que o jogador leva para armar a armadilha

@export var kind := "fire"
@export var size := Vector2(40, 12)
@export var damage := 8
@export var lifetime := 0.0     # 0 = permanente
@export var armed := true       # só vale para bear_trap

var _tick := 0.0
var _t := 0.0
var _arming := 0         # frames restantes para terminar de armar (0 = não está armando)
var _breaks_in := -1.0   # >0: a armadilha será quebrada por um inimigo (ex.: Protetora) nesse tempo

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4 | 8 | 64     # jogador, inimigos e boneca
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	add_child(s)

func _physics_process(delta: float) -> void:
	_t += delta
	_tick -= delta
	queue_redraw()
	if lifetime > 0.0 and _t >= lifetime:
		queue_free()
		return
	if _breaks_in > 0.0:                      # a Protetora está presa e vai destruir a armadilha ao se soltar
		_breaks_in -= delta
		if _breaks_in <= 0.0:
			_shatter()
			return
	if kind == "bear_trap" and not armed:
		if _breaks_in <= 0.0:
			_try_arm()
		return
	for b in get_overlapping_bodies():
		if kind == "fire":
			var p := b as Player
			if p and _tick <= 0.0:
				_tick = 0.7
				p.take_damage(damage, global_position)
		elif kind == "spikes":
			# Encostou: dano alto (>= limiar de dano pesado, então derruba da escada) e knockback
			# para cima e para o lado oposto ao centro dos espinhos.
			var sp := b as Player
			if sp:
				var dir := signf(sp.global_position.x - global_position.x)
				if dir == 0.0:
					dir = -float(sp.facing)
				sp.take_damage(damage, global_position, Vector2(dir * 230.0, -300.0))
		elif armed:
			_trigger_trap(b)

## Dispara a armadilha: jogador leva dano e fica preso; inimigos ficam paralisados.
func _trigger_trap(b: Node) -> void:
	var p := b as Player
	if p:
		armed = false
		p.take_damage(damage, global_position)
		p.root_time = 1.5
	elif b.has_method("on_trap") and not (b is Marionette):
		armed = false
		b.on_trap(TRAP_STUN)
		if b.has_method("breaks_traps") and b.breaks_traps():
			_breaks_in = TRAP_STUN         # quebra a armadilha quando a paralisia acabar

## Armar: aperte E ao lado da armadilha (fora da área dela, senão você mesmo a dispara).
## Leva ARM_FRAMES (20) frames de física; se você sair do alcance ou levar dano, cancela.
func _try_arm() -> void:
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null:
		_arming = 0
		return
	var dx := absf(p.global_position.x - global_position.x)
	var dy := absf((p.global_position.y + 20.0) - (global_position.y + size.y / 2.0))
	var in_range := dx >= size.x / 2.0 + 8.0 and dx < size.x / 2.0 + 34.0 and dy < 30.0
	if _arming > 0:
		if not in_range or p.state_name() == "Hurt":
			_arming = 0                       # cancelou
			return
		_arming -= 1
		if _arming == 0:
			armed = true
	elif in_range and Input.is_action_just_pressed("interact"):
		_arming = ARM_FRAMES

## Armadilha destruída (por um inimigo): estilhaços e some.
func _shatter() -> void:
	for i in 6:
		var d := ColorRect.new()
		d.size = Vector2(3, 3)
		d.color = Color(0.6, 0.6, 0.65)
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-10.0, 10.0), randf_range(-4.0, 2.0))
		var tw := d.create_tween()
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-24.0, 24.0), randf_range(-24.0, -6.0)), 0.4)
		tw.parallel().tween_property(d, "modulate:a", 0.0, 0.4)
		tw.tween_callback(d.queue_free)
	queue_free()

func _draw() -> void:
	var hy := size.y / 2.0
	if kind == "fire":
		var n := int(size.x / 8.0)
		for i in n:
			var h := 14.0 + 6.0 * sin(_t * 9.0 + i * 1.7)
			var x := -size.x / 2.0 + i * 8.0 + 4.0
			draw_colored_polygon(PackedVector2Array([Vector2(x - 4, hy), Vector2(x, hy - h), Vector2(x + 4, hy)]), Color(1.0, 0.5, 0.1, 0.9))
	elif kind == "spikes":
		var n3 := int(size.x / 8.0)
		for i in n3:
			var x3 := -size.x / 2.0 + i * 8.0
			draw_colored_polygon(PackedVector2Array([Vector2(x3, hy), Vector2(x3 + 4, -hy), Vector2(x3 + 8, hy)]), Color(0.75, 0.75, 0.8))
		draw_rect(Rect2(-size.x / 2.0, hy - 2.0, size.x, 2.0), Color(0.3, 0.3, 0.35))
	else:
		var c := Color(0.6, 0.6, 0.65) if armed else Color(0.38, 0.38, 0.42)
		draw_rect(Rect2(-size.x / 2.0, hy - 3.0, size.x, 3.0), c)
		if armed:
			var n2 := int(size.x / 6.0)
			for i in n2:
				var x2 := -size.x / 2.0 + i * 6.0
				draw_colored_polygon(PackedVector2Array([Vector2(x2, hy - 3), Vector2(x2 + 3, hy - 10), Vector2(x2 + 6, hy - 3)]), c)
		elif _arming > 0:      # barra de progresso enquanto arma
			var prog := 1.0 - float(_arming) / float(ARM_FRAMES)
			draw_rect(Rect2(-10, -hy - 6, 20, 3), Color(0.2, 0.2, 0.2))
			draw_rect(Rect2(-10, -hy - 6, 20.0 * prog, 3), Color(0.9, 0.8, 0.3))
		else:
			draw_string(ThemeDB.fallback_font, Vector2(-4, -hy - 2), "E", HORIZONTAL_ALIGNMENT_CENTER, -1, 10)
