class_name ReadableItem extends Interactable
## Carta, bilhete, diário ou documento no cenário. Ao interagir abre o leitor e adiciona ao diário (J).
## doc_id vem de DialogueDB.DOCUMENTS. Fica no lugar (dá para reler); aparece apagado depois de lido.

@export var doc_id := "carta_mae"

func _ready() -> void:
	super._ready()
	reach = Vector2(36, 36)
	if prompt == "Interagir":
		prompt = "Ler"

func interact(_p: Player) -> void:
	Game.document_ui.show_document(doc_id)

func _draw() -> void:
	var d := DialogueDB.get_document(doc_id)
	var kind: String = d.get("kind", "document")
	var dim := 0.55 if Game.docs_read.has(doc_id) else 1.0
	var bob := sin(_t * 3.0) * 1.5
	var col: Color = DocumentUI.PAPER.get(kind, Color.WHITE)
	col = Color(col.r * dim, col.g * dim, col.b * dim)
	var o := Vector2(0, -8 + bob)
	match kind:
		"diary":        # livro
			draw_rect(Rect2(o + Vector2(-8, -6), Vector2(16, 12)), col)
			draw_rect(Rect2(o + Vector2(-8, -6), Vector2(3, 12)), col.darkened(0.4))
		"letter":       # envelope
			draw_rect(Rect2(o + Vector2(-8, -5), Vector2(16, 10)), col)
			draw_line(o + Vector2(-8, -5), o + Vector2(0, 1), col.darkened(0.45), 1.0)
			draw_line(o + Vector2(8, -5), o + Vector2(0, 1), col.darkened(0.45), 1.0)
		_:              # folha / bilhete
			draw_rect(Rect2(o + Vector2(-6, -8), Vector2(12, 16)), col)
			draw_line(o + Vector2(-3, -3), o + Vector2(3, -3), col.darkened(0.5), 1.0)
			draw_line(o + Vector2(-3, 1), o + Vector2(3, 1), col.darkened(0.5), 1.0)
	_draw_prompt(-26.0)
