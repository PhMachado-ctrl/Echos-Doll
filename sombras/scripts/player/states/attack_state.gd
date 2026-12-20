extends State
## Ataque corpo a corpo. Usa a arma branca atual (player.melee_data): punhos ou barra de ferro.
## Só no chão. Duração do golpe = 1 / attack_speed.
## Golpe mirado (msg "aimed"): o hitbox aponta para o mouse e o dano é multiplicado pela carga.

var t := 0.0
var duration := 0.5
var hit_ids := {}
var aimed := false
var dir := Vector2.RIGHT
var damage_mult := 1.0
var strong := false                  # golpe forte (carga quase cheia): quebra obstáculos reforçados
const STRONG_CHARGE := 0.8           # fração da carga (0 a 1) a partir da qual o golpe é forte

# Progresso do golpe de 0 a 1; a animação do braço usa isto.
var progress: float:
	get:
		return clampf(t / duration, 0.0, 1.0)

func enter(msg := {}) -> void:
	t = 0.0
	hit_ids.clear()
	duration = 1.0 / player.melee_data.attack_speed
	aimed = msg.get("aimed", false)
	var charge: float = msg.get("charge", 0.0)
	damage_mult = 1.0 + charge * player.melee_data.charge_mult
	strong = aimed and charge >= STRONG_CHARGE
	dir = Vector2(player.facing, 0.0)
	player.attack_aimed = false
	if aimed:
		# Golpe mirado: vira para o lado do mouse e aponta o hitbox na direção dele.
		var d: Vector2 = msg.get("dir", dir)
		if d != Vector2.ZERO:
			dir = d.normalized()
		if absf(dir.x) > 0.05:
			player.facing = 1 if dir.x > 0.0 else -1
		player.attack_aimed = true
		player.attack_aim_angle = Vector2(dir.x * player.facing, dir.y).angle()
	elif Input.is_action_pressed("aim"):
		# Soco com o botão direito: vira para o lado do mouse.
		var mx := player.get_global_mouse_position().x
		if absf(mx - player.global_position.x) > 2.0:
			player.facing = 1 if mx > player.global_position.x else -1
		dir = Vector2(player.facing, 0.0)

func exit() -> void:
	player.attack_aimed = false
	player.melee_hitbox.rotation = 0.0

func physics_update(delta: float) -> void:
	t += delta
	player.apply_gravity(delta)
	player.move_horizontal(0.0, delta)
	player.move_and_slide()
	player.melee_hitbox.rotation = dir.angle()
	player.melee_hitbox.position = dir * player.melee_center
	# Janela ativa do golpe (30% a 75% da duração): cada alvo é atingido uma única vez por golpe.
	if t > duration * 0.3 and t < duration * 0.75:
		var m := player.melee_data
		var dmg := maxi(1, roundi(m.damage * damage_mult))
		for b in player.melee_hitbox.get_overlapping_bodies():
			var id := b.get_instance_id()
			if hit_ids.has(id):
				continue
			if b.has_method("melee_hit"):          # barreiras: só quebram se a arma tiver can_break
				hit_ids[id] = true
				b.melee_hit(dmg, player.global_position, m.can_break, strong)
			elif b.has_method("take_damage"):      # inimigos
				hit_ids[id] = true
				b.take_damage(dmg, player.global_position)
	if t >= duration:
		player.ground_transitions("Attack")
