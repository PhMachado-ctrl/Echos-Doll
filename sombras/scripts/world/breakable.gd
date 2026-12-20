class_name Breakable extends StaticBody2D
## Objeto quebrável: caixa de madeira desgastada, barricada, barreira ou muro reforçado.
## Bloqueia o caminho (colisão do mundo). Quebra com ARMAS DE FOGO e com arma corpo a corpo que tenha
## can_break (barra de ferro). Punhos NÃO quebram.
## "reinforced" (muro reforçado): muito mais resistente e SÓ quebra com ATAQUE FORTE, isto é, golpe corpo a corpo
## com a carga quase cheia (segure o botão esquerdo mirando com a barra de ferro). Tiros e golpes fracos não o ferem.

@export var kind := "crate"          # "crate", "barricade", "barrier" ou "reinforced"
@export var size := Vector2(28, 28)

var max_health := 8
var health := 8
var _color := Color(0.5, 0.35, 0.18)
var _needs_strong := false      # true: só um ataque forte causa dano

func _ready() -> void:
	collision_layer = 1              # mesma camada do mundo: bloqueia jogador e inimigos
	collision_mask = 0
	add_to_group("breakables")
	match kind:
		"barricade":
			max_health = 16
			_color = Color(0.42, 0.3, 0.2)
		"barrier":
			max_health = 24
			_color = Color(0.35, 0.33, 0.3)
		"reinforced":
			max_health = 36             # ~3 golpes de carga cheia com a barra de ferro (12 de dano cada)
			_color = Color(0.3, 0.3, 0.36)
			_needs_strong = true
		_:
			max_health = 8
			_color = Color(0.5, 0.35, 0.18)
	health = max_health
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	add_child(s)

## As balas chegam aqui pelo raycast (weapon.gd): armas de fogo quebram o objeto.
func take_damage(amount: int, from_pos := Vector2.ZERO) -> void:
	melee_hit(amount, from_pos, true)

## Chamado pelo ataque corpo a corpo do jogador (attack_state.gd). strong = golpe com carga forte.
func melee_hit(amount: int, _from_pos: Vector2, can_break: bool, strong := false) -> void:
	if not can_break:
		_float_text("Precisa de uma arma!")
		return
	if _needs_strong and not strong:
		_float_text("Precisa de um ataque forte!")   # tiros e golpes fracos não machucam o muro reforçado
		return
	health -= amount
	_float_text("-%d" % amount)
	modulate = Color(2, 2, 2)
	create_tween().tween_property(self, "modulate", Color.WHITE, 0.12)
	queue_redraw()
	if health <= 0:
		_break()

func _break() -> void:
	# Estilhaços simples: pedacinhos que caem e somem.
	for i in 7:
		var d := ColorRect.new()
		d.size = Vector2(4, 4)
		d.color = _color
		get_parent().add_child(d)
		d.global_position = global_position + Vector2(randf_range(-size.x / 2.0, size.x / 2.0), randf_range(-size.y / 2.0, size.y / 2.0))
		var tw := d.create_tween()
		tw.tween_property(d, "position", d.position + Vector2(randf_range(-30.0, 30.0), randf_range(10.0, 40.0)), 0.5)
		tw.parallel().tween_property(d, "modulate:a", 0.0, 0.5)
		tw.tween_callback(d.queue_free)
	queue_free()

func _float_text(text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 9)
	l.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	l.z_index = 100
	get_parent().add_child(l)
	l.global_position = global_position + Vector2(-30.0, -size.y / 2.0 - 14.0)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 14.0, 0.7)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)

func _draw() -> void:
	var hurt := 1.0 - float(health) / float(max_health)       # 0 = novo, 1 = quase quebrando
	var c := _color.darkened(0.5 * hurt)
	var rect := Rect2(-size / 2.0, size)
	draw_rect(rect, c)
	var line := c.darkened(0.45)
	match kind:
		"barricade":          # tábuas horizontais
			var n := int(size.y / 14.0)
			for i in range(1, n):
				draw_line(Vector2(-size.x / 2.0, -size.y / 2.0 + i * 14.0), Vector2(size.x / 2.0, -size.y / 2.0 + i * 14.0), line, 2.0)
		"barrier":            # entulho com tábuas cruzadas
			draw_line(rect.position, rect.end, line, 3.0)
			draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y), line, 3.0)
		"reinforced":         # placas de metal com rebites
			for fy in [0.25, 0.75]:
				draw_rect(Rect2(-size.x / 2.0, -size.y / 2.0 + size.y * fy - 3.0, size.x, 6.0), c.lightened(0.15))
			var ry := -size.y / 2.0 + 8.0
			while ry < size.y / 2.0:
				draw_circle(Vector2(0.0, ry), 1.8, line)
				ry += 16.0
		_:                    # caixa com X
			draw_line(rect.position, rect.end, line, 2.0)
			draw_line(Vector2(rect.position.x, rect.end.y), Vector2(rect.end.x, rect.position.y), line, 2.0)
	draw_rect(rect, line, false, 2.0)
