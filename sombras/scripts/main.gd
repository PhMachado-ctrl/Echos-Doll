extends Node2D
## Monta as fases por código (não precisa de arte nem de editor de cenas para testar).
## F1 = fase de teste | F2 = boss Trauma Melancólico | F3 = boss Protetora Distorcida

var player: Player
var hud: Label

func _ready() -> void:
	RenderingServer.set_default_clear_color(Color(0.06, 0.05, 0.08))
	match Game.current_level:
		2: _build_trauma_arena()
		3: _build_protector_arena()
		4: _build_platform_level()
		_: _build_test_level()
	_build_hud()

# F1/F2/F3/F4 trocam de fase; F5 reinicia a atual.
func _unhandled_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k and k.pressed and not k.echo:
		var lv := 0
		match k.keycode:
			KEY_F1: lv = 1
			KEY_F2: lv = 2
			KEY_F3: lv = 3
			KEY_F4: lv = 4
			KEY_F5: lv = Game.current_level
		if lv > 0:
			Game.current_level = lv
			get_tree().reload_current_scene()

# ------------------------------------------------------------ helpers de construção

# Cria um corpo estático retangular (chão/plataforma) com colisão e visual.
# one_way = true: só colide por cima, dá para subir atravessando por baixo.
func _body(rect: Rect2, layer: int, color: Color, one_way := false) -> void:
	var b := StaticBody2D.new()
	b.collision_layer = layer
	b.collision_mask = 0
	b.position = rect.position + rect.size / 2.0
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = rect.size
	s.shape = r
	s.one_way_collision = one_way
	b.add_child(s)
	var v := ColorRect.new()
	v.size = rect.size
	v.position = -rect.size / 2.0
	v.color = color
	b.add_child(v)
	add_child(b)

func _solid(rect: Rect2) -> void:
	_body(rect, 1, Color(0.2, 0.17, 0.22))

func _platform(rect: Rect2) -> void:
	_body(rect, 2, Color(0.4, 0.28, 0.18), true)

func _ladder(x: float, top: float, bottom: float) -> void:
	var l := Ladder.new()
	l.size = Vector2(16, bottom - top)
	l.position = Vector2(x, (top + bottom) / 2.0)
	add_child(l)

func _spawn_player(pos: Vector2) -> void:
	player = Player.new()
	player.position = pos
	add_child(player)
	player.equip_weapon("pistol")

func _add(node: Node2D, pos: Vector2) -> Node2D:
	node.position = pos
	add_child(node)
	return node

func _hazard(kind: String, x: float, ground_y: float, w: float, dmg: int, armed := true) -> void:
	var h := Hazard.new()
	h.kind = kind
	h.armed = armed
	h.size = Vector2(w, 16 if kind == "spikes" else 12)
	h.damage = dmg
	_add(h, Vector2(x, ground_y - h.size.y / 2.0))   # apoiado no chão

func _label(text: String, pos: Vector2) -> void:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", 8)
	add_child(l)

# Espinhos em qualquer superfície. rot_deg: 0 = chão, 180 = teto, 90 = parede esquerda, -90 = parede direita.
func _spikes(surface: Vector2, width: float, rot_deg: float, dmg := 35) -> void:
	var h := Hazard.new()
	h.kind = "spikes"
	h.damage = dmg
	h.size = Vector2(width, 16)
	h.rotation_degrees = rot_deg
	var normal := Vector2.UP.rotated(deg_to_rad(rot_deg))
	_add(h, surface + normal * 8.0)

# Plataforma especial: travel != 0 se move; crumbles = quebra ao ser pisada e volta depois.
func _game_platform(center: Vector2, sz: Vector2, travel := Vector2.ZERO, spd := 50.0, crumbles := false) -> void:
	var p := GamePlatform.new()
	p.size = sz
	p.travel = travel
	p.speed = spd
	p.crumbles = crumbles
	_add(p, center)

# Serra fixa: para por 3s quando levar tiro (dá para passar nesse tempo).
func _saw(pos: Vector2, r := 16.0) -> void:
	var s := Saw.new()
	s.radius = r
	_add(s, pos)

# Serra sem botão que vai e volta por travel (horizontal, vertical ou diagonal). Não para com tiro.
func _patrol_saw(pos: Vector2, travel: Vector2, spd := 60.0, r := 16.0) -> void:
	var s := Saw.new()
	s.radius = r
	s.travel = travel
	s.speed = spd
	s.stoppable = false
	_add(s, pos)

# Serra com braço girando em torno de pivot; atire no botão do centro para inverter o sentido.
func _arm_saw(pivot: Vector2, arm := 70.0, spd := 1.5) -> void:
	var a := ArmSaw.new()
	a.arm_length = arm
	a.angular_speed = spd
	_add(a, pivot)

# Objeto quebrável (caixa/barricada/barreira) apoiado no chão em ground_y.
func _breakable(kind: String, x: float, ground_y: float, sz: Vector2) -> void:
	var b := Breakable.new()
	b.kind = kind
	b.size = sz
	_add(b, Vector2(x, ground_y - sz.y / 2.0))

# Personagem/placa que abre um diálogo (id de DialogueDB.DIALOGUES). Origem no chão.
func _npc(dialogue_id: String, x: float, ground_y: float, style := "person") -> void:
	var n := Npc.new()
	n.dialogue_id = dialogue_id
	n.style = style
	_add(n, Vector2(x, ground_y))

# Carta/documento no cenário (id de DialogueDB.DOCUMENTS). Origem no chão.
func _readable(doc_id: String, x: float, ground_y: float) -> void:
	var r := ReadableItem.new()
	r.doc_id = doc_id
	_add(r, Vector2(x, ground_y))

# Coletável apoiado no chão em ground_y. kind: "heal", "max_health" ou "ammo" (com weapon_id).
func _pickup(kind: String, x: float, ground_y: float, weapon_id := "pistol") -> void:
	var p := Pickup.new()
	p.kind = kind
	p.weapon_id = weapon_id
	_add(p, Vector2(x, ground_y - 10.0))

# ------------------------------------------------------------ fases

# Fase de teste: chão, duas plataformas, duas escadas, inimigos e armadilhas em sequência.
func _build_test_level() -> void:
	_solid(Rect2(-100, 300, 2400, 60))
	_solid(Rect2(-120, -300, 20, 660))
	_solid(Rect2(2300, -300, 20, 660))
	_platform(Rect2(250, 200, 380, 10))
	_platform(Rect2(520, 100, 380, 10))
	_ladder(270, 192, 300)
	_ladder(560, 92, 200)
	_spawn_player(Vector2(0, 279))
	_add(ScaredDoll.new(), Vector2(800, 289))
	# Coletáveis de teste: cura, tônico de vida máxima e munição de cada arma.
	_npc("vigia", 140, 300)
	_readable("carta_mae", 60, 300)
	_readable("diario_pagina", 330, 200)           # em cima da plataforma
	_pickup("heal", 250, 300)
	_pickup("ammo", 330, 300, "pistol")
	_pickup("ammo", 360, 300, "shotgun")
	_pickup("ammo", 390, 300, "revolver")
	_pickup("ammo", 520, 300, "magnum")
	_pickup("max_health", 600, 300)
	_pickup("heal", 1750, 300)
	_add(DisturbedSpirit.new(), Vector2(1250, 200))
	_add(ClockWatcher.new(), Vector2(1700, 220))
	_hazard("fire", 1050, 300, 56, 8)
	_hazard("bear_trap", 1450, 300, 24, 15)                  # armada
	_hazard("spikes", 1350, 300, 48, 35)                       # espinhos: dano 35 + knockback
	_hazard("bear_trap", 1580, 300, 24, 15, false)           # desarmada: chegue ao lado e aperte E
	# Quebráveis: armas de fogo ou barra de ferro (tecla 5) quebram. Com punhos aparece "Precisa de uma arma!".
	_breakable("crate", 430, 300, Vector2(28, 28))
	_breakable("crate", 430, 272, Vector2(28, 28))
	_breakable("barricade", 2050, 300, Vector2(14, 90))
	_breakable("reinforced", 2150, 300, Vector2(16, 100))      # muro reforçado: só ataque forte (carga cheia)
	_label("Muro reforçado: segure o botão esq. (mirando com a barra) e solte", Vector2(2020, 180))
	_solid(Rect2(1900, 240, 14, 60))                           # parede comum: não quebra
	_label("Caixas e barricada: tiros ou barra de ferro (5)", Vector2(380, 230))
	_label("Barricada ->", Vector2(1960, 230))
	_label("Fase de teste: boneca -> fogo -> perturbada -> armadilha -> observador", Vector2(-80, 240))

# Arena do Trauma Melancólico: cordas de forca no teto, velas e caixotes inflamáveis.
func _build_trauma_arena() -> void:
	_solid(Rect2(-100, 300, 1300, 60))
	_solid(Rect2(-120, -300, 20, 660))
	_solid(Rect2(1200, -300, 20, 660))
	for x in [150.0, 550.0, 950.0]:
		var r := GallowsRope.new()
		r.length = 110.0
		_add(r, Vector2(x, 20))
	for pair in [[300.0, 270.0], [540.0, 510.0], [800.0, 770.0]]:
		_add(Flammable.new(), Vector2(pair[0], 288))
		_add(Candle.new(), Vector2(pair[1], 300))
	_spawn_player(Vector2(0, 279))
	_add(TraumaBoss.new(), Vector2(700, 150))
	_pickup("heal", 60, 300)
	_pickup("ammo", 100, 300, "pistol")
	_readable("relatorio_medico", 200, 300)
	_pickup("max_health", 1000, 300)
	_label("Acenda a vela (E) com o boss perto dos caixotes para quebrar a armadura", Vector2(-60, 250))

# Fase 4: plataformas móveis/que quebram, espinhos em parede/teto e os três tipos de serra.
func _build_platform_level() -> void:
	_solid(Rect2(-100, 300, 500, 60))            # chão da esquerda (topo y = 300)
	_solid(Rect2(400, 380, 300, 40))             # fundo do poço
	_solid(Rect2(700, 300, 1100, 60))            # chão da direita
	_solid(Rect2(-120, -300, 20, 700))
	_solid(Rect2(1800, -300, 20, 700))
	_spikes(Vector2(550, 380), 288, 0)           # espinhos no fundo do poço
	_game_platform(Vector2(440, 305), Vector2(64, 10), Vector2(0, -110), 45.0)           # sobe e desce
	_game_platform(Vector2(560, 195), Vector2(64, 10), Vector2.ZERO, 0.0, true)          # estática que quebra
	_game_platform(Vector2(670, 195), Vector2(64, 10), Vector2(0, 105), 40.0, true)      # móvel que quebra
	_spikes(Vector2(560, 110), 48, 180)          # espinhos de teto sobre a plataforma que quebra
	_spikes(Vector2(-100, 220), 64, 90)          # espinhos na parede esquerda
	_spawn_player(Vector2(0, 279))
	_saw(Vector2(900, 282), 18)                  # serra fixa: atire para parar por 3s
	_patrol_saw(Vector2(1050, 284), Vector2(200, 0), 60.0)       # vai e volta na horizontal
	_patrol_saw(Vector2(1400, 284), Vector2(0, -150), 70.0)      # vai e volta na vertical
	_arm_saw(Vector2(1600, 200), 70.0, 1.5)      # com braço: atire no botão vermelho
	_label("Poço com espinhos: use as plataformas", Vector2(380, 130))
	_pickup("heal", 300, 300)
	_pickup("ammo", 340, 300, "pistol")
	_npc("placa", 120, 300, "sign")
	_label("Serra fixa: atire para parar", Vector2(850, 230))
	_label("Atire no botão vermelho da serra", Vector2(1520, 100))
	_breakable("reinforced", 1740, 300, Vector2(16, 100))      # saída bloqueada: precisa de ataque forte

# Arena da Protetora Distorcida: vários andares de plataformas ligados por escadas.
func _build_protector_arena() -> void:
	_solid(Rect2(-100, 420, 1300, 60))
	_solid(Rect2(-120, -300, 20, 780))
	_solid(Rect2(1100, -300, 20, 780))
	for y in [310.0, 200.0, 90.0]:
		_platform(Rect2(40, y, 1020, 10))
	_ladder(70, 302, 420)
	_ladder(1030, 192, 310)
	_ladder(70, 82, 200)
	_spawn_player(Vector2(60, 399))
	_add(DistortedProtector.new(), Vector2(600, 398))
	_pickup("heal", 100, 420)
	_pickup("ammo", 140, 420, "magnum")
	_pickup("max_health", 1000, 420)
	_pickup("heal", 500, 310)
	# Armadilhas: uma já armada no térreo e três desarmadas (E ao lado delas para armar).
	_hazard("bear_trap", 430, 420, 24, 15)
	_hazard("spikes", 600, 420, 48, 35)
	_hazard("bear_trap", 760, 420, 24, 15, false)
	_hazard("bear_trap", 300, 310, 24, 15, false)
	_hazard("bear_trap", 900, 200, 24, 15, false)
	_label("Mire na cabeça!", Vector2(0, 380))

# ------------------------------------------------------------ HUD

# Textos de status e ajuda de controles.
func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	hud = Label.new()
	hud.position = Vector2(12, 8)
	hud.add_theme_font_size_override("font_size", 16)
	layer.add_child(hud)
	var help := Label.new()
	help.text = "WASD mover | Shift correr | Espaço pular | Botão dir. mirar (ou atacar sem arma de fogo) | Botão esq. atirar | R recarregar | F golpe | E interagir/acender vela/armar armadilha | J diário | 1-4 armas, 5 barra de ferro (botão dir. mira, segurar o esq. carrega), 0 punhos | F1-F4 fases"
	help.position = Vector2(12, 620)
	help.add_theme_font_size_override("font_size", 12)
	layer.add_child(help)

# Atualiza o HUD: vida, estado, arma/munição, barra de possessão e vida do boss.
func _process(_delta: float) -> void:
	if hud == null or not is_instance_valid(player):
		return
	var t := "HP %d/%d  (máx. base %d)   Estado: %s\n" % [player.health, player.max_health, player.base_max_health, player.state_name()]
	var w := player.weapon
	if w == null:
		var md := player.melee_data
		var how := "dir. mira, segure o esq. para carregar" if md.can_aim else "dir. ataca"
		t += "Sem arma de fogo: %s (dano %d, %.1f ataques/s%s) - botão %s\n" % [md.display_name, md.damage, md.attack_speed, ", quebra barreiras" if md.can_break else "", how]
		if md.can_aim and player.melee_charge > 0.0:
			t += "Carga: %d%%  (dano %d)\n" % [int(player.melee_charge / md.charge_time * 100.0), roundi(md.damage * (1.0 + player.melee_charge / md.charge_time * md.charge_mult))]
	if w:
		t += "%s  %d/%d  [reserva %d]%s\n" % [w.data.display_name, w.ammo_in_mag, w.data.mag_size, w.reserve_ammo, "  RECARREGANDO..." if w.reloading else ""]
	if player.struggle_ratio > 0.0 or player.state_name() == "Possessed":
		t += "POSSUÍDO! Clique rápido com o botão esquerdo: %d%%\n" % int(player.struggle_ratio * 100.0)
	for b in get_tree().get_nodes_in_group("boss"):
		var e := b as Enemy
		t += "BOSS %d/%d" % [e.health, e.max_health]
		if e is TraumaBoss:
			t += "   dano efetivo: %d%%" % int((e as TraumaBoss).armor_multiplier() * 100.0)
		t += "\n"
	if player.health <= 0:
		t += "VOCÊ MORREU..."
	hud.text = t
