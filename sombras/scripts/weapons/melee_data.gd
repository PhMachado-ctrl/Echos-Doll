class_name MeleeData extends Resource
## Dados das armas corpo a corpo. "fist" (punhos) é usado quando o jogador não tem nada equipado.
## Para criar outra arma branca, adicione um "case" em create().

@export var id := "fist"
@export var display_name := "Punhos"
@export var damage := 1
@export var attack_speed := 2.5     # ataques por segundo (a duração do golpe é 1 / attack_speed)
@export var reach := 18.0           # alcance do golpe em pixels
@export var can_break := false      # só armas com can_break quebram barreiras/barricadas/caixas
@export var color := Color(0.6, 0.6, 0.65)
@export var length := 0.0           # comprimento do sprite na mão (0 = não desenha nada)
@export var can_aim := false        # true: botão direito mira com a arma e esquerdo (segurar) carrega o golpe
@export var charge_time := 0.0      # segundos segurando para chegar na carga máxima
@export var charge_mult := 0.0      # bônus de dano na carga máxima (2.0 = dano x3 no máximo)

static func create(melee_id: String) -> MeleeData:
	var d := MeleeData.new()
	d.id = melee_id
	match melee_id:
		"iron_bar":
			# Barra de ferro: dano 4, velocidade de ataque 2, quebra barreiras.
			d.display_name = "Barra de ferro"
			d.damage = 4
			d.attack_speed = 2.0
			d.reach = 32.0
			d.can_break = true
			d.length = 22.0
			d.can_aim = true
			d.charge_time = 1.0
			d.charge_mult = 2.0       # carga cheia = dano base x 3
		_:
			# Punhos: fracos, rápidos e NÃO quebram barreiras.
			d.display_name = "Punhos"
	return d
