class_name DialogueUI extends CanvasLayer
## Caixa de diálogo: texto digitado letra a letra, nome de quem fala, escolhas e ramificações por flags.
## Pausa o jogo enquanto está aberta. Avançar: E, Espaço/Enter ou botão esquerdo do mouse.
## Escolher: W/S (ou setas) e E/Enter, ou clique no botão. Os diálogos ficam em DialogueDB.

signal finished

const CHARS_PER_SEC := 55.0

var _data := {}
var _node := {}
var _next := "end"
var _active := false
var _open_ms := 0
var _typing := false
var _shown := 0.0

var _root: Control
var _speaker: Label
var _text: RichTextLabel
var _hint: Label
var _choices: VBoxContainer

func is_active() -> bool:
	return _active

func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS   # continua funcionando com o jogo pausado
	_build()
	_root.visible = false

func _build() -> void:
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	var panel := PanelContainer.new()
	panel.anchor_left = 0.08
	panel.anchor_right = 0.92
	panel.anchor_top = 0.66
	panel.anchor_bottom = 0.96
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.04, 0.07, 0.94)
	sb.border_color = Color(0.6, 0.5, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(6)
	sb.set_content_margin_all(14)
	panel.add_theme_stylebox_override("panel", sb)
	_root.add_child(panel)
	var vb := VBoxContainer.new()
	panel.add_child(vb)
	_speaker = Label.new()
	_speaker.add_theme_font_size_override("font_size", 18)
	_speaker.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	vb.add_child(_speaker)
	_text = RichTextLabel.new()
	_text.bbcode_enabled = true
	_text.scroll_active = false
	_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_text.custom_minimum_size = Vector2(0, 64)
	_text.add_theme_font_size_override("normal_font_size", 16)
	_text.add_theme_font_size_override("italics_font_size", 16)
	_text.add_theme_font_size_override("bold_font_size", 16)
	vb.add_child(_text)
	_choices = VBoxContainer.new()
	vb.add_child(_choices)
	_hint = Label.new()
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_hint.add_theme_font_size_override("font_size", 11)
	_hint.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	vb.add_child(_hint)

## Abre o diálogo pelo id (ver DialogueDB). Ignora se já houver uma janela aberta.
func start(id: String) -> void:
	if _active or Game.ui_open_count > 0:
		return
	_data = DialogueDB.get_dialogue(id)
	if _data.is_empty():
		push_warning("Diálogo não encontrado: " + id)
		return
	_active = true
	_open_ms = Time.get_ticks_msec()
	_root.visible = true
	Game.ui_opened()
	_goto("start")

func _close() -> void:
	_active = false
	_root.visible = false
	_clear_choices()
	Game.ui_closed()
	finished.emit()

# Entra em um nó: resolve ramificações, aplica flags/documentos e começa a digitar o texto.
func _goto(id: String) -> void:
	if id == "" or id == "end" or not _data.has(id):
		_close()
		return
	var n: Dictionary = _data[id]
	if n.has("branch"):
		var b: Dictionary = n["branch"]
		_goto(b["yes"] if Game.has_flag(b["flag"]) else b["no"])
		return
	if n.has("set_flag"):
		Game.set_flag(n["set_flag"])
	if n.has("give_doc"):
		Game.document_ui.acquire(n["give_doc"])
	_node = n
	_next = n.get("next", "end")
	var sp: String = n.get("speaker", "")
	_speaker.text = sp
	_speaker.visible = sp != ""
	var txt: String = n.get("text", "")
	_text.text = txt if sp != "" else "[i]%s[/i]" % txt      # sem nome = narração em itálico
	_text.visible_characters = 0
	_shown = 0.0
	_typing = true
	_clear_choices()
	_update_hint()

func _process(delta: float) -> void:
	if not _active or not _typing:
		return
	_shown += CHARS_PER_SEC * delta
	_text.visible_characters = int(_shown)
	if int(_shown) >= _text.get_total_character_count():
		_finish_typing()

func _finish_typing() -> void:
	_typing = false
	_text.visible_characters = -1
	if _node.has("choices"):
		_show_choices()
	_update_hint()

func _show_choices() -> void:
	for c in _node["choices"]:
		if c.has("if_flag") and not Game.has_flag(c["if_flag"]):
			continue
		if c.has("if_not_flag") and Game.has_flag(c["if_not_flag"]):
			continue
		var b := Button.new()
		b.text = c["text"]
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(_on_choice.bind(c))
		_choices.add_child(b)
	if _choices.get_child_count() > 0:
		(_choices.get_child(0) as Button).grab_focus()
	else:
		_next = "end"       # nenhuma escolha disponível: encerra no próximo avanço

func _on_choice(c: Dictionary) -> void:
	if c.has("set_flag"):
		Game.set_flag(c["set_flag"])
	_goto(c.get("goto", "end"))

func _clear_choices() -> void:
	for c in _choices.get_children():
		c.queue_free()
		_choices.remove_child(c)

func _update_hint() -> void:
	if _typing:
		_hint.text = ""
	elif _choices.get_child_count() > 0:
		_hint.text = "[W/S] escolher   [E] confirmar"
	else:
		_hint.text = "[E] continuar"

func _unhandled_input(event: InputEvent) -> void:
	if not _active or Time.get_ticks_msec() - _open_ms < 150:
		return
	var has_choices := _choices.get_child_count() > 0
	if has_choices and (event.is_action_pressed("move_up") or event.is_action_pressed("move_down")):
		_move_focus(1 if event.is_action_pressed("move_down") else -1)
		get_viewport().set_input_as_handled()
		return
	if not (event.is_action_pressed("interact") or event.is_action_pressed("shoot") or event.is_action_pressed("ui_accept")):
		return
	get_viewport().set_input_as_handled()
	if _typing:
		_finish_typing()            # primeiro clique completa o texto
	elif has_choices:
		var f := get_viewport().gui_get_focus_owner() as Button
		if f:
			f.pressed.emit()        # E confirma a escolha em foco
	else:
		_goto(_next)

func _move_focus(step: int) -> void:
	var kids := _choices.get_children()
	var i := kids.find(get_viewport().gui_get_focus_owner())
	i = clampi((0 if i < 0 else i) + step, 0, kids.size() - 1)
	(kids[i] as Button).grab_focus()
