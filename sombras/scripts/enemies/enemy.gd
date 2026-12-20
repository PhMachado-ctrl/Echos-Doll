class_name Enemy extends CharacterBody2D
## Base de todos os inimigos: vida, dano, velocidade. Subclasses sobrescrevem _ai(delta).

@export var max_health := 20
@export var contact_damage := 10
@export var move_speed := 60.0
@export var gravity := 900.0
@export var affected_by_gravity := true
@export var size := Vector2(16, 24)
@export var body_color := Color(0.6, 0.2, 0.25)
## Chance (0 a 1) de largar um coletável ao morrer. Bosses e marionetes não largam nada.
@export var loot_chance := 0.35

var health := 0
var attack_cd := 0.0
var stun := 0.0
var body_rect: ColorRect
var attack_area: Area2D
var _player: Player

# Camadas: o inimigo fica na 8 e colide com mundo e plataformas.
# Subclasses ajustam vida, dano, tamanho e cor no próprio _init.
func _init() -> void:
	collision_layer = 8          # inimigos
	collision_mask = 1 | 2       # mundo + plataformas

# Monta colisão, visual e a área de ataque por contato (detecta o jogador, camada 4).
func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = size
	s.shape = r
	add_child(s)
	body_rect = ColorRect.new()
	body_rect.size = size
	body_rect.position = -size / 2.0
	body_rect.color = body_color
	add_child(body_rect)
	attack_area = Area2D.new()
	attack_area.collision_layer = 0
	attack_area.collision_mask = 4
	var as_ := CollisionShape2D.new()
	var ar := RectangleShape2D.new()
	ar.size = size + Vector2(6, 6)
	as_.shape = ar
	attack_area.add_child(as_)
	add_child(attack_area)
	_setup()

# Gancho para as subclasses adicionarem coisas depois da montagem.
func _setup() -> void:
	pass

# Busca o jogador (grupo "player") e guarda a referência.
func get_player() -> Player:
	if not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as Player
	return _player

# Loop comum: gravidade -> atordoamento -> IA própria (_ai) -> mover -> ataque por contato.
func _physics_process(delta: float) -> void:
	attack_cd = maxf(0.0, attack_cd - delta)
	stun = maxf(0.0, stun - delta)
	body_rect.self_modulate = Color(0.55, 0.7, 1.0) if stun > 0.0 else Color.WHITE   # azulado = paralisado
	if affected_by_gravity and not is_on_floor():
		velocity.y += gravity * delta
	if stun > 0.0:
		velocity = velocity.move_toward(Vector2(0, velocity.y if affected_by_gravity else 0.0), 400.0 * delta)
	else:
		_ai(delta)
	move_and_slide()
	_try_contact_attack()

# Inimigos que destroem a armadilha depois de serem paralisados por ela (ex.: Protetora) retornam true.
func breaks_traps() -> bool:
	return false

# Armadilha de urso: paralisa o inimigo por alguns segundos (ele não age enquanto stun > 0).
func on_trap(seconds: float) -> void:
	stun = maxf(stun, seconds)
	velocity.x = 0.0

# Cada inimigo implementa seu comportamento aqui.
func _ai(_delta: float) -> void:
	pass

# Permite à subclasse impedir o ataque (ex.: boneca quando o jogador está mirando).
func can_hurt() -> bool:
	return true

func _try_contact_attack() -> void:
	if contact_damage <= 0 or attack_cd > 0.0 or stun > 0.0 or not can_hurt():
		return
	for b in attack_area.get_overlapping_bodies():
		var p := b as Player
		if p:
			_hit_player(p)
			break

func _hit_player(p: Player) -> void:
	p.take_damage(contact_damage, global_position)
	attack_cd = 1.0

# Entrada do dano (as balas chamam isto). Os bosses sobrescrevem para aplicar armadura.
func take_damage(amount: int, from_pos := Vector2.ZERO) -> void:
	apply_damage(amount, from_pos)

# Aplica o dano final: reduz vida, mostra número, pisca em branco e morre se chegar a 0.
func apply_damage(amount: int, from_pos := Vector2.ZERO) -> void:
	if health <= 0:
		return
	health -= amount
	_spawn_number(amount)
	body_rect.modulate = Color(3, 3, 3)
	create_tween().tween_property(body_rect, "modulate", Color.WHITE, 0.12)
	_on_hurt(from_pos)
	if health <= 0:
		_die()

func _on_hurt(_from_pos: Vector2) -> void:
	pass

func _die() -> void:
	_drop_loot()
	queue_free()

## Sorteia o que cai: 60% munição, 30% kit de cura, 10% tônico de vida máxima.
func _drop_loot() -> void:
	if loot_chance <= 0.0 or randf() > loot_chance:
		return
	var pk := Pickup.new()
	var roll := randf()
	if roll < 0.6:
		pk.kind = "ammo"
		var p := get_player()
		# Munição da arma que o jogador está usando (ou pistola, se não houver arma de fogo equipada).
		pk.weapon_id = p.weapon.data.id if p and p.weapon else "pistol"
	elif roll < 0.9:
		pk.kind = "heal"
	else:
		pk.kind = "max_health"
	pk.position = position
	get_parent().add_child.call_deferred(pk)

func _spawn_number(amount: int) -> void:
	var l := Label.new()
	l.text = str(amount)
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", Color(1, 0.9, 0.3))
	l.z_index = 100
	get_parent().add_child(l)
	l.global_position = global_position + Vector2(-6, -size.y)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", l.position.y - 18.0, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)
