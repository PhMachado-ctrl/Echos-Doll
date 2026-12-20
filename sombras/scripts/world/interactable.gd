class_name Interactable extends Area2D
## Base de objetos com os quais o jogador interage apertando E (NPCs, cartas, placas...).
## Mostra "E - ação" quando o jogador está perto. A origem do nó fica NO CHÃO.
## Subclasses sobrescrevem interact(). Só funciona com o jogador parado ou andando e sem janelas abertas.

@export var prompt := "Interagir"
@export var reach := Vector2(48, 44)

var _near := false
var _t := 0.0

func _ready() -> void:
	collision_layer = 0
	collision_mask = 4                          # jogador
	add_to_group("interactables")
	var s := CollisionShape2D.new()
	var r := RectangleShape2D.new()
	r.size = reach
	s.shape = r
	s.position = Vector2(0, -reach.y / 2.0)     # a área fica acima do chão
	add_child(s)

func _physics_process(delta: float) -> void:
	_t += delta
	var p: Player = null
	for b in get_overlapping_bodies():
		if b is Player:
			p = b
			break
	var near_now := p != null and Game.ui_open_count == 0
	if near_now != _near:
		_near = near_now
	queue_redraw()
	if p and _near and p.can_interact() and Input.is_action_just_pressed("interact"):
		interact(p)

## Sobrescreva nas subclasses.
func interact(_p: Player) -> void:
	pass

func _draw_prompt(y: float) -> void:
	if _near:
		var f := ThemeDB.fallback_font
		draw_string_outline(f, Vector2(-40, y), "E - " + prompt, HORIZONTAL_ALIGNMENT_CENTER, 80, 9, 3, Color.BLACK)
		draw_string(f, Vector2(-40, y), "E - " + prompt, HORIZONTAL_ALIGNMENT_CENTER, 80, 9, Color(1, 0.95, 0.7))
