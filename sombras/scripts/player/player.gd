class_name Player extends CharacterBody2D
## Jogador. Cada parte do corpo é um nó separado (cabeça, tronco, braços, pernas).
## Para usar arte própria, troque os ColorRect de _build_visual() por Sprite2D com o mesmo nome/pivô.

# Valores ajustáveis pelo Inspetor.
@export var base_max_health := 100
@export var walk_speed := 130.0
@export var run_speed := 230.0
@export var aim_walk_speed := 60.0
@export var jump_velocity := -360.0
@export var climb_speed := 90.0
@export var gravity := 900.0
@export var acceleration := 1400.0
@export var heavy_damage_threshold := 25
@export var melee_damage := 5
@export var run_iframes := 0.25

const STATE_DIR := "res://scripts/player/states/"

# max_health = teto ATUAL de vida (pode cair com a possessão). base_max_health = total original.
var max_health := 100
var health := 100
var facing := 1
# True enquanto está em modo de mira (só vale em Idle/Walk).
var aiming := false
# Tempo restante de invulnerabilidade (corrida e logo após levar dano).
var invulnerable_time := 0.0
var ladder_cooldown := 0.0
var run_iframe_cd := 0.0
var root_time := 0.0
var struggle_ratio := 0.0
var weapon: Weapon
# Cada arma criada fica guardada aqui e mantém sua própria munição.
var weapons := {}
# Corpo a corpo: sempre válido. Punhos quando não há nada equipado; barra de ferro etc. quando equipada.
var melee_data: MeleeData = MeleeData.create("fist")
var melee_visual: Node2D          # sprite da arma branca na mão
var melee_shape: RectangleShape2D # formato do hitbox (muda com o alcance da arma)
var melee_center := 15.0          # distância do centro do hitbox até o jogador
var melee_charge := 0.0           # segundos segurando o ataque (arma branca em modo de mira)
var attack_aimed := false         # o golpe atual foi mirado no mouse (usado pela animação do braço)
var attack_aim_angle := 0.0       # ângulo local do braço no golpe mirado
var charge_bar: Node2D            # barrinha de carga sobre a cabeça
var charge_fill: ColorRect
# "Fantasma": enquanto corre (e até sair de dentro de um corpo), atravessa o corpo físico do boss
# (camada 128). As marionetes continuam sólidas. O DANO continua valendo, porque ele vem de áreas e não de colisão física.
var ghosting := false
var overlap_sensor: Area2D

var machine: StateMachine
var visual: Node2D
var arm_pivot: Node2D
var arm_back_pivot: Node2D
var leg_front_pivot: Node2D
var leg_back_pivot: Node2D
var head_node: ColorRect
var weapon_marker: Marker2D
var melee_hitbox: Area2D
var ladder_sensor: Area2D
var _anim_t := 0.0
var _drain_acc := 0.0

# Configura física, constrói o corpo, os sensores, a câmera e a state machine.
func _ready() -> void:
	add_to_group("player")
	collision_layer = 4
	# Colide com: mundo (1), plataformas (2), marionetes (32) e corpo do boss (128, atravessável correndo).
	collision_mask = 1 | 2 | 32 | 128
	max_health = base_max_health
	health = max_health

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(14, 40)
	shape.shape = rect
	add_child(shape)

	_build_visual()
	_build_sensors()
	_apply_melee()
	charge_bar = Node2D.new()                 # barrinha de carga (só aparece carregando)
	charge_bar.position = Vector2(-10, -36)
	charge_bar.visible = false
	var bg := ColorRect.new()
	bg.size = Vector2(20, 3)
	bg.color = Color(0.1, 0.1, 0.1)
	charge_bar.add_child(bg)
	charge_fill = ColorRect.new()
	charge_fill.size = Vector2(0, 3)
	charge_fill.color = Color(1.0, 0.6, 0.2)
	charge_bar.add_child(charge_fill)
	add_child(charge_bar)

	var cam := Camera2D.new()
	cam.zoom = Vector2(2, 2)
	cam.position_smoothing_enabled = true
	add_child(cam)

	machine = StateMachine.new()
	add_child(machine)
	# load() em tempo de execução evita dependência circular entre os scripts.
	machine.setup(self, {
		"Idle": load(STATE_DIR + "idle_state.gd"),
		"Walk": load(STATE_DIR + "walk_state.gd"),
		"Run": load(STATE_DIR + "run_state.gd"),
		"Jump": load(STATE_DIR + "jump_state.gd"),
		"Attack": load(STATE_DIR + "attack_state.gd"),
		"Hurt": load(STATE_DIR + "hurt_state.gd"),
		"Climb": load(STATE_DIR + "climb_state.gd"),
		"Possessed": load(STATE_DIR + "possessed_state.gd"),
	})
	machine.change("Idle")

# ---------------------------------------------------------------- construção

func _pivot(parent: Node, pos: Vector2) -> Node2D:
	var n := Node2D.new()
	n.position = pos
	parent.add_child(n)
	return n

func _rect(parent: Node, pos: Vector2, sz: Vector2, color: Color) -> ColorRect:
	var r := ColorRect.new()
	r.position = pos
	r.size = sz
	r.color = color
	parent.add_child(r)
	return r

# Hierarquia visual. Ordem = ordem de desenho: perna e braço de trás, tronco, cabeça, perna da frente,
# braço da frente. Os pivôs ficam no ombro/quadril para os membros girarem corretamente.
func _build_visual() -> void:
	visual = Node2D.new()
	visual.name = "Visual"
	add_child(visual)
	leg_back_pivot = _pivot(visual, Vector2(0, 4))
	_rect(leg_back_pivot, Vector2(-2.5, 0), Vector2(5, 16), Color(0.12, 0.16, 0.32))
	arm_back_pivot = _pivot(visual, Vector2(0, -12))
	_rect(arm_back_pivot, Vector2(-2, 0), Vector2(4, 13), Color(0.55, 0.38, 0.3))
	_rect(visual, Vector2(-6, -14), Vector2(12, 19), Color(0.6, 0.15, 0.15)).name = "Torso"
	head_node = _rect(visual, Vector2(-5, -25), Vector2(10, 10), Color(0.85, 0.7, 0.55))
	head_node.name = "Head"
	leg_front_pivot = _pivot(visual, Vector2(0, 4))
	_rect(leg_front_pivot, Vector2(-2.5, 0), Vector2(5, 16), Color(0.18, 0.22, 0.42))
	arm_pivot = _pivot(visual, Vector2(0, -12))
	_rect(arm_pivot, Vector2(0, -2), Vector2(13, 4), Color(0.75, 0.55, 0.45))
	weapon_marker = Marker2D.new()           # <- as armas ficam aqui depois de equipadas
	weapon_marker.name = "WeaponMarker"
	weapon_marker.position = Vector2(13, 0)
	arm_pivot.add_child(weapon_marker)
	melee_visual = Node2D.new()               # arma branca (barra de ferro) aparece aqui
	weapon_marker.add_child(melee_visual)

# Sensor de escada (Area2D) e hitbox do ataque corpo a corpo.
func _build_sensors() -> void:
	ladder_sensor = Area2D.new()
	ladder_sensor.collision_layer = 0
	ladder_sensor.collision_mask = 16
	var ls := CollisionShape2D.new()
	var lr := RectangleShape2D.new()
	lr.size = Vector2(6, 36)
	ls.shape = lr
	ladder_sensor.add_child(ls)
	add_child(ladder_sensor)

	melee_hitbox = Area2D.new()
	melee_hitbox.collision_layer = 0
	melee_hitbox.collision_mask = 1 | 8 | 64   # mundo (barreiras quebráveis), inimigos e boneca
	var ms := CollisionShape2D.new()
	var mr := RectangleShape2D.new()
	mr.size = Vector2(24, 26)
	melee_shape = mr
	ms.shape = mr
	melee_hitbox.add_child(ms)
	add_child(melee_hitbox)

	# Sensor do "modo fantasma": detecta o corpo físico do boss (camada 128) sobreposto ao jogador.
	overlap_sensor = Area2D.new()
	overlap_sensor.collision_layer = 0
	overlap_sensor.collision_mask = 128
	var os := CollisionShape2D.new()
	var orr := RectangleShape2D.new()
	orr.size = Vector2(12, 38)
	os.shape = orr
	overlap_sensor.add_child(os)
	add_child(overlap_sensor)

# ---------------------------------------------------------------- armas

# Equipa uma arma pelo id (o inventário vai chamar isto). Armas já usadas mantêm a munição.
## Adiciona munição de reserva a uma arma (mesmo que ainda não esteja equipada).
## Retorna quantas balas realmente entraram (0 se a reserva já está cheia).
func add_ammo(id: String, amount: int) -> int:
	if not weapons.has(id):
		var w := Weapon.new()
		w.setup(WeaponData.create(id), 0)     # arma ainda não usada: começa sem reserva extra
		weapons[id] = w
	var wp: Weapon = weapons[id]
	var added := mini(amount, wp.max_reserve() - wp.reserve_ammo)
	if added > 0:
		wp.reserve_ammo += added
	return maxi(added, 0)

func equip_weapon(id: String, reserve := 60) -> void:
	if weapon:
		weapon.cancel_reload()
		weapon_marker.remove_child(weapon)
	if not weapons.has(id):
		var w := Weapon.new()
		w.setup(WeaponData.create(id), reserve)
		weapons[id] = w
	weapon = weapons[id]
	weapon_marker.add_child(weapon)
	weapon.visible = false
	melee_data = MeleeData.create("fist")   # arma de fogo equipada: o corpo a corpo volta a ser socos
	_apply_melee()

## Equipa uma arma branca pelo id (ex.: "iron_bar"). Guarda a arma de fogo.
func equip_melee(id: String) -> void:
	_holster_gun()
	melee_data = MeleeData.create(id)
	_apply_melee()

## Tira tudo da mão: o jogador passa a lutar com os punhos.
func unequip() -> void:
	_holster_gun()
	melee_data = MeleeData.create("fist")
	_apply_melee()

func _holster_gun() -> void:
	if weapon:
		weapon.cancel_reload()
		weapon_marker.remove_child(weapon)
		weapon = null

## Atualiza o sprite na mão e o tamanho/posição do hitbox conforme a arma corpo a corpo atual.
func _apply_melee() -> void:
	for c in melee_visual.get_children():
		c.queue_free()
	if melee_data.length > 0.0:
		var bar := ColorRect.new()
		bar.size = Vector2(melee_data.length, 3)
		bar.position = Vector2(0, -1.5)
		bar.color = melee_data.color
		melee_visual.add_child(bar)
	melee_shape.size = Vector2(melee_data.reach, 26)
	melee_center = 6.0 + melee_data.reach / 2.0

## Liga/desliga a colisão física com o corpo do boss (camada 128) conforme o modo fantasma.
func _update_ghost() -> void:
	if state_name() == "Run":
		ghosting = true
	elif ghosting and overlap_sensor.get_overlapping_bodies().is_empty():
		ghosting = false      # só volta a ser sólido quando não estiver dentro de ninguém
	set_collision_mask_value(8, not ghosting)   # bit 8 = valor 128 (corpo do boss)

# Atalhos 1-4 para testar armas enquanto o inventário não existe.
func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or k.echo:
		return
	var st := state_name()
	if st != "Idle" and st != "Walk":
		return
	if k.keycode == KEY_5:
		equip_melee("iron_bar")
		return
	if k.keycode == KEY_0:
		unequip()
		return
	var map := {KEY_1: "pistol", KEY_2: "shotgun", KEY_3: "revolver", KEY_4: "magnum"}
	if map.has(k.keycode):
		equip_weapon(map[k.keycode])   # futuramente chamado pelo inventário

# ---------------------------------------------------------------- loop

# O jogador só interage (E) parado ou andando.
func can_interact() -> bool:
	var st := state_name()
	return st == "Idle" or st == "Walk"

func state_name() -> String:
	return String(machine.current.name) if machine and machine.current else ""

# Ordem do frame: timers -> mira -> direção -> recarga -> animação.
# Os estados (nós filhos) rodam logo depois.
func _physics_process(delta: float) -> void:
	invulnerable_time = maxf(0.0, invulnerable_time - delta)
	ladder_cooldown = maxf(0.0, ladder_cooldown - delta)
	run_iframe_cd = maxf(0.0, run_iframe_cd - delta)
	root_time = maxf(0.0, root_time - delta)
	_update_ghost()
	_update_aim(delta)
	if not aiming:
		_update_facing()
	_handle_reload()
	_animate(delta)

# Modo de mira: só em Idle/Walk, com arma de fogo OU arma branca que possa mirar (barra de ferro).
# Botão esquerdo: atira (arma de fogo) ou carrega/solta o golpe (arma branca).
func _update_aim(delta: float) -> void:
	var st := state_name()
	var can_aim_now := weapon != null or melee_data.can_aim
	aiming = Input.is_action_pressed("aim") and (st == "Idle" or st == "Walk") and can_aim_now
	if weapon:
		weapon.visible = aiming
	if not aiming:
		melee_charge = 0.0
		return
	var mouse := get_global_mouse_position()
	if absf(mouse.x - global_position.x) > 2.0:
		facing = 1 if mouse.x > global_position.x else -1
	visual.scale.x = facing
	var d := mouse - arm_pivot.global_position
	# Rotação do braço. Como o personagem é espelhado (scale.x = -1) ao olhar para a esquerda,
	# invertemos o x do vetor para o ângulo ficar correto nos dois lados.
	arm_pivot.rotation = Vector2(d.x * facing, d.y).angle()   # compensa o flip do sprite
	if weapon:
		if Input.is_action_pressed("shoot"):
			weapon.try_fire(mouse)
	else:
		_update_melee_charge(mouse, delta)

# Arma branca mirada: segurar o botão esquerdo carrega (até charge_time); soltar dá o golpe na direção
# do mouse com dano multiplicado pela carga (dano base x (1 + carga * charge_mult)).
func _update_melee_charge(mouse: Vector2, delta: float) -> void:
	if Input.is_action_pressed("shoot"):
		melee_charge = minf(melee_charge + delta, melee_data.charge_time)
	elif Input.is_action_just_released("shoot") and melee_charge > 0.0:
		var ratio := melee_charge / melee_data.charge_time
		melee_charge = 0.0
		var dir := (mouse - arm_pivot.global_position).normalized()
		machine.change("Attack", {"aimed": true, "charge": ratio, "dir": dir})
	else:
		melee_charge = 0.0

# Fora da mira, o personagem olha para a direção em que anda.
func _update_facing() -> void:
	var st := state_name()
	if st == "Idle" or st == "Walk" or st == "Run" or st == "Jump":
		var x := input_x()
		if x != 0.0:
			facing = 1 if x > 0.0 else -1
	visual.scale.x = facing

# R recarrega só parado/andando. Qualquer outro estado (correr, pular, hit...) cancela a recarga.
func _handle_reload() -> void:
	if weapon == null:
		return
	var st := state_name()
	var can := st == "Idle" or st == "Walk"
	if weapon.reloading and not can:
		weapon.cancel_reload()          # correr/pular/levar dano cancela o reload
	if can and Input.is_action_just_pressed("reload"):
		weapon.start_reload()

# ---------------------------------------------------------------- helpers de movimento

func input_x() -> float:
	return Input.get_axis("move_left", "move_right")

# Gravidade com velocidade máxima de queda.
func apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + gravity * delta, 700.0)

# Acelera suavemente até a velocidade alvo. Preso na armadilha (root_time) = alvo 0.
func move_horizontal(target: float, delta: float) -> void:
	if root_time > 0.0:
		target = 0.0
	velocity.x = move_toward(velocity.x, target, acceleration * delta)

func is_running() -> bool:
	return state_name() == "Run"

# Devolve a escada que o sensor está tocando (ou null).
func get_ladder() -> Area2D:
	if ladder_cooldown > 0.0:
		return null
	var areas := ladder_sensor.get_overlapping_areas()
	return areas[0] if areas.size() > 0 else null

func can_grab_ladder_up() -> bool:
	var lad := get_ladder() as Ladder
	return lad != null and global_position.y + 20.0 > lad.top_y() + 12.0

## Chamado pelos estados de chão: decide para qual estado ir.
# Cérebro das transições no chão. Prioridade: cair -> escada -> pular -> atacar -> andar/correr/parado.
# Os estados de chão chamam isto no fim do frame.
func ground_transitions(current: String) -> void:
	if not is_on_floor():
		machine.change("Jump", {"fall": true})
		return
	var lad := get_ladder() as Ladder
	if lad:
		var feet := global_position.y + 20.0
		var up := Input.is_action_pressed("move_up") and feet > lad.top_y() + 12.0
		var down := Input.is_action_pressed("move_down") and feet < lad.bottom_y() - 6.0
		if up or down:
			machine.change("Climb")
			return
	if root_time <= 0.0:
		if Input.is_action_just_pressed("jump"):
			machine.change("Jump")
			return
		# Sem arma de fogo, o botão direito (que seria a mira) vira ataque corpo a corpo; segurar encadeia golpes.
		var punch_held := weapon == null and not melee_data.can_aim and Input.is_action_pressed("aim")
		if Input.is_action_just_pressed("melee") or punch_held:
			machine.change("Attack")
			return
	var target := "Idle"
	if input_x() != 0.0:
		if Input.is_action_pressed("run") and not Input.is_action_pressed("aim"):
			target = "Run"        # não é possível correr atirando/mirando
		else:
			target = "Walk"
	if target != current:
		machine.change(target)

# ---------------------------------------------------------------- vida

# Entrada de dano. Ignora se invulnerável. Dano >= heavy_damage_threshold é 'alto'.
# Força o estado Hurt a partir de QUALQUER estado.
# knockback opcional (ex.: espinhos) substitui o empurrão padrão do estado Hurt.
func take_damage(amount: int, from_pos := Vector2.ZERO, knockback := Vector2.ZERO) -> void:
	if invulnerable_time > 0.0 or health <= 0 or state_name() == "Possessed":
		return
	health = maxi(0, health - amount)
	if health <= 0:
		_die()
		return
	var heavy := amount >= heavy_damage_threshold
	var from_ladder := state_name() == "Climb"
	var dir := signf(global_position.x - from_pos.x)
	if dir == 0.0:
		dir = -float(facing)
	if weapon:
		weapon.cancel_reload()
	invulnerable_time = 0.8
	machine.change("Hurt", {"dir": dir, "heavy": heavy, "from_ladder": from_ladder, "knockback": knockback})

# Chamado pelo Observador do Relógio ao encostar no jogador.
func start_possession(enemy: Node) -> bool:
	if invulnerable_time > 0.0 or health <= 0 or state_name() == "Possessed":
		return false
	if weapon:
		weapon.cancel_reload()
	machine.change("Possessed", {"enemy": enemy})
	return true

func drain_health(amount: float) -> void:
	_drain_acc += amount
	var whole := int(_drain_acc)
	if whole > 0:
		_drain_acc -= whole
		health = maxi(1, health - whole)

## Falhou em se soltar: vida máxima diminui. Se já estava em 10% do total: morte instantânea.
# Falhou em se soltar: o teto de vida cai 20% do total. Se já estava em 10%, é morte instantânea.
func shrink_max_health() -> void:
	var floor_cap := int(base_max_health * 0.1)
	if max_health <= floor_cap:
		health = 0
		_die()
		return
	max_health = maxi(floor_cap, max_health - int(base_max_health * 0.2))
	health = mini(health, max_health)

func heal(n: int) -> void:
	health = mini(max_health, health + n)

func restore_max_health(n: int) -> void:   # item que restaura a vida máxima
	max_health = mini(base_max_health, max_health + n)

# Desliga o jogador e recarrega a fase após 1.2s.
func _die() -> void:
	health = 0
	process_mode = Node.PROCESS_MODE_DISABLED
	get_tree().create_timer(1.2).timeout.connect(func(): get_tree().reload_current_scene())

# ---------------------------------------------------------------- animação procedural

# Animação procedural: gira pernas e braços conforme o estado.
# Com sprites reais, troque por AnimationPlayer/AnimatedSprite2D.
func _animate(delta: float) -> void:
	_anim_t += delta
	var st := state_name()
	var swing := 0.0
	match st:
		"Walk", "Run":
			var f := 9.0 if st == "Walk" else 15.0
			var amp := 0.6 if st == "Walk" else 0.95
			swing = sin(_anim_t * f) * amp
			leg_front_pivot.rotation = swing
			leg_back_pivot.rotation = -swing
		"Jump":
			leg_front_pivot.rotation = 0.6
			leg_back_pivot.rotation = -0.35
		"Climb":
			var c := sin(global_position.y * 0.25) * 0.6
			leg_front_pivot.rotation = c
			leg_back_pivot.rotation = -c
		_:
			leg_front_pivot.rotation = lerpf(leg_front_pivot.rotation, 0.0, 0.3)
			leg_back_pivot.rotation = lerpf(leg_back_pivot.rotation, 0.0, 0.3)
	if aiming:
		arm_back_pivot.rotation = arm_pivot.rotation - PI / 2.0   # segura a arma com as duas mãos
	else:
		match st:
			"Attack":
				var p := float(machine.current.get("progress"))
				if attack_aimed:      # golpe mirado: o braço varre um arco em torno da direção do mouse
					arm_pivot.rotation = attack_aim_angle + deg_to_rad(-65.0 + 130.0 * p)
				else:
					arm_pivot.rotation = deg_to_rad(-80.0 + 170.0 * p)
			"Hurt":
				arm_pivot.rotation = deg_to_rad(-120.0)
			"Climb":
				arm_pivot.rotation = deg_to_rad(-90.0 + sin(global_position.y * 0.25) * 30.0)
			_:
				arm_pivot.rotation = deg_to_rad(80.0) - swing * 0.8
		arm_back_pivot.rotation = swing * 0.8
	# Barra e cor da arma conforme a carga do golpe.
	var cr := 0.0
	if melee_data.charge_time > 0.0:
		cr = melee_charge / melee_data.charge_time
	charge_bar.visible = cr > 0.0
	charge_fill.size.x = 20.0 * cr
	melee_visual.modulate = Color(1.0, 1.0 - 0.6 * cr, 1.0 - 0.7 * cr)
	if st == "Hurt":
		visual.modulate = Color(1, 0.45, 0.45)
	elif invulnerable_time > 0.0:
		visual.modulate = Color(1, 1, 1, 0.5 if int(_anim_t * 20.0) % 2 == 0 else 1.0)
	else:
		visual.modulate = Color.WHITE
