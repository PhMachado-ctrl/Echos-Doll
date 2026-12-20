class_name Pickup extends Area2D
## Coletável: o jogador pega encostando.
##   "heal"       -> Kit de cura: restaura vida ATUAL (+heal_amount)
##   "max_health" -> Tônico: restaura a vida MÁXIMA perdida (a possessão do Observador diminui o teto)
##   "ammo"       -> Munição de uma arma de fogo (weapon_id); amount = 0 usa o tamanho de 1 pente
## Se o jogador já está "cheio" (vida, teto ou reserva de munição), o item NÃO é consumido.

@export var kind := "heal"
@export var weapon_id := "pistol"
@export var amount := 0
@export var heal_amount := 40
@export var max_health_amount := 20

var _t := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4                       # jogador
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = Vector2(14, 14)
	s.shape = r
	add_child(s)
	_t = randf() * TAU
	if kind == "ammo" and amount <= 0:
		amount = WeaponData.create(weapon_id).mag_size

func _physics_process(delta: float) -> void:
	_t += delta
	queue_redraw()
	for b in get_overlapping_bodies():
		var p := b as Player
		if p and _collect(p):
			queue_free()
			return

## Aplica o efeito no jogador. Retorna true se foi consumido.
func _collect(p: Player) -> bool:
	match kind:
		"heal":
			if p.health >= p.max_health:
				return false
			var before := p.health
			p.heal(heal_amount)
			_popup("+%d HP" % (p.health - before), p, Color(0.4, 1.0, 0.5))
		"max_health":
			if p.max_health >= p.base_max_health:
				return false
			var before2 := p.max_health
			p.restore_max_health(max_health_amount)
			_popup("+%d vida máx." % (p.max_health - before2), p, Color(0.8, 0.5, 1.0))
		"ammo":
			var added := p.add_ammo(weapon_id, amount)
			if added <= 0:
				return false
			_popup("+%d munição (%s)" % [added, WeaponData.create(weapon_id).display_name], p, Color(1.0, 0.9, 0.3))
		_:
			return false
	return true

func _popup(text: String, p: Player, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", color)
	l.z_index = 100
	get_parent().add_child(l)
	l.global_position = p.global_position + Vector2(-24.0, -34.0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 16.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

func _draw() -> void:
	var bob := sin(_t * 3.0) * 2.0           # flutua para chamar atenção
	var o := Vector2(0.0, bob)
	match kind:
		"heal":          # caixa branca com cruz vermelha
			draw_rect(Rect2(o + Vector2(-7, -7), Vector2(14, 14)), Color(0.95, 0.95, 0.95))
			draw_rect(Rect2(o + Vector2(-1.5, -5), Vector2(3, 10)), Color(0.85, 0.15, 0.15))
			draw_rect(Rect2(o + Vector2(-5, -1.5), Vector2(10, 3)), Color(0.85, 0.15, 0.15))
		"max_health":    # frasco roxo
			draw_rect(Rect2(o + Vector2(-5, -3), Vector2(10, 10)), Color(0.6, 0.3, 0.85))
			draw_rect(Rect2(o + Vector2(-2, -7), Vector2(4, 5)), Color(0.85, 0.85, 0.9))
			draw_rect(Rect2(o + Vector2(-3, 0), Vector2(6, 3)), Color(0.95, 0.7, 1.0))
		_:               # caixa de munição amarela com bala
			draw_rect(Rect2(o + Vector2(-7, -5), Vector2(14, 10)), Color(0.8, 0.65, 0.15))
			draw_rect(Rect2(o + Vector2(-7, -5), Vector2(14, 10)), Color(0.4, 0.3, 0.05), false, 1.0)
			draw_rect(Rect2(o + Vector2(-1.5, -3), Vector2(3, 6)), Color(0.95, 0.9, 0.7))
