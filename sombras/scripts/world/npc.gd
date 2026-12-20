class_name Npc extends Interactable
## Personagem (ou placa) que abre um diálogo ao interagir. dialogue_id vem de DialogueDB.DIALOGUES.
## style: "person" desenha uma figura que olha para o jogador; "sign" desenha uma placa.

@export var dialogue_id := "vigia"
@export var style := "person"
@export var tint := Color(0.35, 0.4, 0.55)

func _ready() -> void:
	super._ready()
	if prompt == "Interagir":
		prompt = "Falar" if style == "person" else "Examinar"

func interact(_p: Player) -> void:
	Game.dialogue_ui.start(dialogue_id)

func _draw() -> void:
	if style == "sign":
		draw_rect(Rect2(-2, -22, 4, 22), Color(0.35, 0.25, 0.15))
		draw_rect(Rect2(-13, -34, 26, 14), Color(0.55, 0.42, 0.25))
		draw_rect(Rect2(-13, -34, 26, 14), Color(0.25, 0.17, 0.1), false, 1.0)
		draw_line(Vector2(-9, -30), Vector2(9, -30), Color(0.2, 0.12, 0.06), 1.0)
		draw_line(Vector2(-9, -26), Vector2(5, -26), Color(0.2, 0.12, 0.06), 1.0)
	else:
		var look := 1.0
		var pl := get_tree().get_first_node_in_group("player") as Node2D
		if pl:
			look = 1.0 if pl.global_position.x >= global_position.x else -1.0
		draw_rect(Rect2(-6, -24, 12, 24), tint)                    # corpo
		draw_circle(Vector2(0, -30), 6.0, Color(0.85, 0.72, 0.58)) # cabeça
		draw_circle(Vector2(2.5 * look, -31), 1.2, Color.BLACK)    # olho
	_draw_prompt(-44.0)
