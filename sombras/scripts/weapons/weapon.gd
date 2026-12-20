class_name Weapon extends Node2D
## Instância de uma arma (munição própria). Fica como filho do Marker2D da mão do jogador.

signal fired
signal reload_finished

# Máscara do raycast: mundo(1) + plataformas(2) + inimigos(8)
# Camadas que o raio do tiro enxerga (soma de bits): 1 = mundo, 2 = plataformas, 8 = inimigos.
const RAY_MASK := 1 | 2 | 8 | 64   # 64 = boneca assombrada

var data: WeaponData
var ammo_in_mag := 0
var reserve_ammo := 0

## Reserva máxima que o jogador pode carregar para esta arma (8 pentes).
func max_reserve() -> int:
	return data.mag_size * 8
var cooldown := 0.0
var reloading := false
var reload_left := 0.0

func setup(d: WeaponData, reserve: int) -> void:
	data = d
	ammo_in_mag = d.mag_size
	reserve_ammo = reserve
	var body := ColorRect.new()
	body.size = Vector2(d.length, 4)
	body.position = Vector2(0, -2)
	body.color = d.color
	add_child(body)

# Todo frame: reduz o tempo de espera entre tiros (cadência) e conta o tempo da recarga.
func _process(delta: float) -> void:
	cooldown = maxf(0.0, cooldown - delta)
	if reloading:
		reload_left -= delta
		if reload_left <= 0.0:
			_finish_reload()

# Tenta atirar na direção de target_pos (posição do mouse). Retorna true se o tiro saiu.
# Se o pente estiver vazio, começa a recarregar sozinha.
func try_fire(target_pos: Vector2) -> bool:
	if reloading or cooldown > 0.0:
		return false
	if ammo_in_mag <= 0:
		start_reload()
		return false
	ammo_in_mag -= 1
	cooldown = data.fire_interval
	var origin := global_position
	var base_dir := (target_pos - origin).normalized()
	# Um raio por projétil (a shotgun dispara vários, cada um com um desvio aleatório).
	for i in data.pellets:
		var dir := base_dir.rotated(deg_to_rad(randf_range(-data.spread_deg, data.spread_deg)))
		_fire_ray(origin, dir)
	fired.emit()
	return true

# RAYCAST: lança uma linha invisível do cano até o alcance máximo.
# O primeiro objeto atingido recebe o dano.
func _fire_ray(origin: Vector2, dir: Vector2) -> void:
	var to := origin + dir * data.range_px
	var q := PhysicsRayQueryParameters2D.create(origin, to, RAY_MASK)
	q.collide_with_areas = true   # necessário para acertar a cabeça do boss (Area2D)
	# intersect_ray devolve um dicionário vazio quando não acerta nada.
	var hit := get_world_2d().direct_space_state.intersect_ray(q)
	var end := to
	if not hit.is_empty():
		end = hit["position"]
		var c: Object = hit["collider"]
		# Qualquer objeto que tenha take_damage() pode ser atingido (inimigos e a cabeça do boss).
		if c != null and c.has_method("take_damage"):
			var dist := origin.distance_to(end)
			c.take_damage(roll_damage(dist), origin)
	_spawn_tracer(origin, end)

# Dano = sorteio entre mínimo e máximo. Se saiu o MÁXIMO, soma um bônus crítico de 0 até crit_bonus_max.
func roll_damage(dist: float) -> int:
	var dmg := randi_range(data.damage_min, data.damage_max)
	var bonus := 0
	if dmg == data.damage_max:                       # chance de dano na máxima => crítico
		bonus = randi_range(0, data.crit_bonus_max)
	var total := float(dmg + bonus)
	# Shotgun: multiplicador vai de 1.7 (colado no inimigo) até 0.3 (no alcance máximo).
	if data.proximity_scaling:                        # shotgun: perto = mais dano e crítico
		var t := clampf(dist / data.range_px, 0.0, 1.0)
		total *= lerpf(1.7, 0.3, t)
	return maxi(1, roundi(total))

# Desenha uma linha que some rápido, só para ver a trajetória do tiro.
func _spawn_tracer(a: Vector2, b: Vector2) -> void:
	var line := Line2D.new()
	line.width = 1.5
	line.default_color = Color(1.0, 0.95, 0.6)
	line.add_point(a)
	line.add_point(b)
	get_tree().current_scene.add_child(line)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.08)
	tw.tween_callback(line.queue_free)

# Só recarrega se o pente não estiver cheio e ainda houver munição de reserva.
func start_reload() -> void:
	if reloading or ammo_in_mag >= data.mag_size or reserve_ammo <= 0:
		return
	reloading = true
	reload_left = data.reload_time

func cancel_reload() -> void:
	reloading = false

# Passa balas da reserva para o pente.
func _finish_reload() -> void:
	reloading = false
	var taken := mini(data.mag_size - ammo_in_mag, reserve_ammo)
	ammo_in_mag += taken
	reserve_ammo -= taken
	reload_finished.emit()
