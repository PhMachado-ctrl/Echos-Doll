class_name WeaponData extends Resource
## Características de cada arma. Para criar uma arma nova, adicione um "case" em create().

@export var id := "pistol"
@export var display_name := "Pistola"
@export var damage_min := 1
@export var damage_max := 6
## Quando o dano sorteado é o MÁXIMO, soma um bônus aleatório de 0 até crit_bonus_max.
@export var crit_bonus_max := 2
@export var fire_interval := 0.4      # cadência: segundos entre tiros
@export var mag_size := 12            # tiros antes de recarregar
@export var reload_time := 1.4
@export var pellets := 1
@export var spread_deg := 0.0
@export var range_px := 600.0
@export var proximity_scaling := false # dano/crítico crescem quanto mais perto (shotgun)
@export var color := Color(0.7, 0.7, 0.75)
@export var length := 14.0

# Fábrica: devolve os dados prontos de cada arma pelo id.
# Para balancear uma arma, mexa nos números do bloco dela aqui.
static func create(weapon_id: String) -> WeaponData:
	var d := WeaponData.new()
	d.id = weapon_id
	match weapon_id:
		# Pistola: equilibrada, com crítico bem baixo.
		"pistol":
			d.display_name = "Pistola"
			d.damage_min = 1; d.damage_max = 6; d.crit_bonus_max = 2
			d.fire_interval = 0.40; d.mag_size = 12; d.reload_time = 1.4
		# Shotgun: vários projéteis (pellets) com espalhamento; dano e crítico crescem de perto; cadência mais lenta que a pistola.
		"shotgun":
			d.display_name = "Shotgun"
			d.damage_min = 2; d.damage_max = 5; d.crit_bonus_max = 8
			d.fire_interval = 1.0; d.mag_size = 6; d.reload_time = 2.4
			d.pellets = 6; d.spread_deg = 9.0; d.range_px = 320.0
			d.proximity_scaling = true; d.color = Color(0.5, 0.35, 0.2); d.length = 22.0
		# Revólver: tiros rápidos, carregador mediano, dano e crítico baixos, cadência alta.
		"revolver":
			d.display_name = "Revólver"
			d.damage_min = 1; d.damage_max = 4; d.crit_bonus_max = 2
			d.fire_interval = 0.18; d.mag_size = 8; d.reload_time = 2.0
			d.spread_deg = 1.5; d.color = Color(0.6, 0.6, 0.5)
		# Magnum: carregador pequeno, dano muito alto, crítico alto, cadência mediana.
		"magnum":
			d.display_name = "Magnum"
			d.damage_min = 6; d.damage_max = 12; d.crit_bonus_max = 14
			d.fire_interval = 0.7; d.mag_size = 5; d.reload_time = 2.4
			d.range_px = 800.0; d.color = Color(0.85, 0.8, 0.3); d.length = 17.0
	return d
