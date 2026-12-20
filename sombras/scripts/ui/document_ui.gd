class_name DocumentUI extends CanvasLayer
## Leitor de cartas e documentos (com várias páginas) + diário (tecla J) com tudo que você já pegou.
## Pausa o jogo enquanto aberto. Documentos ficam em DialogueDB.DOCUMENTS.
##
## Documento: A/D ou botões ◀ ▶ viram a página; E avança (na última página fecha); Esc fecha.
## Diário: W/S escolhem, E/Enter abre, Esc ou J fecha.

var _active := false
var _mode := ""             # "doc" ou "archive"
var _pages: Array = []
var _page := 0
var _from_archive := false
var _open_ms := 0

var _stage: Control
var _doc_panel: PanelContainer
var _doc_style: StyleBoxFlat
var _title: Label
var _kind: Label
var _body: RichTextLabel
var _prev: Button
var _nextb: Button
var _page_label: Label
var _archive_panel: PanelContainer
var _list: ItemList
var _toast: Label
var _toast_tween: Tween

const PAPER := {
	"letter": Color(0.86, 0.79, 0.62),
	"document": Color(0.88, 0.88, 0.84),
	"diary": Color(0.62, 0.48, 0.36),
	"note": Color(0.92, 0.88, 0.5),
}
const KIND_NAME := {"letter": "Carta", "document": "Documento", "diary": "Diário", "note": "Bilhete"}

func is_active() -> bool:
	return _active

func _ready() -> void:
	layer = 55
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	_stage.visible = false

func _build() -> void:
	_stage = Control.new()
	_stage.set_anchors_preset(Control.PRESET_FULL_RECT)
	_stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_stage)
	var dim := ColorRect.new()                       # escurece o fundo
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0, 0, 0, 0.6)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage.add_child(dim)

	# ----- painel do documento (papel)
	_doc_panel = PanelContainer.new()
	_doc_panel.anchor_left = 0.22
	_doc_panel.anchor_right = 0.78
	_doc_panel.anchor_top = 0.08
	_doc_panel.anchor_bottom = 0.92
	_doc_style = StyleBoxFlat.new()
	_doc_style.set_border_width_all(3)
	_doc_style.border_color = Color(0.25, 0.18, 0.1)
	_doc_style.set_corner_radius_all(3)
	_doc_style.set_content_margin_all(22)
	_doc_panel.add_theme_stylebox_override("panel", _doc_style)
	_stage.add_child(_doc_panel)
	var vb := VBoxContainer.new()
	_doc_panel.add_child(vb)
	_kind = Label.new()
	_kind.add_theme_font_size_override("font_size", 11)
	_kind.add_theme_color_override("font_color", Color(0.35, 0.25, 0.15))
	vb.add_child(_kind)
	_title = Label.new()
	_title.add_theme_font_size_override("font_size", 22)
	_title.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	vb.add_child(_title)
	vb.add_child(HSeparator.new())
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body.add_theme_color_override("default_color", Color(0.12, 0.08, 0.04))
	_body.add_theme_font_size_override("normal_font_size", 16)
	_body.add_theme_font_size_override("bold_font_size", 16)
	_body.add_theme_font_size_override("italics_font_size", 16)
	vb.add_child(_body)
	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hb)
	_prev = Button.new()
	_prev.text = "◀"
	_prev.pressed.connect(_flip.bind(-1))
	hb.add_child(_prev)
	_page_label = Label.new()
	_page_label.add_theme_color_override("font_color", Color(0.15, 0.1, 0.05))
	hb.add_child(_page_label)
	_nextb = Button.new()
	_nextb.text = "▶"
	_nextb.pressed.connect(_flip.bind(1))
	hb.add_child(_nextb)
	var hint := Label.new()
	hint.text = "[A/D] virar página   [E] continuar   [Esc] fechar"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 10)
	hint.add_theme_color_override("font_color", Color(0.35, 0.25, 0.15))
	vb.add_child(hint)

	# ----- painel do diário (lista)
	_archive_panel = PanelContainer.new()
	_archive_panel.anchor_left = 0.3
	_archive_panel.anchor_right = 0.7
	_archive_panel.anchor_top = 0.15
	_archive_panel.anchor_bottom = 0.85
	var asb := StyleBoxFlat.new()
	asb.bg_color = Color(0.07, 0.06, 0.09, 0.97)
	asb.border_color = Color(0.6, 0.5, 0.35)
	asb.set_border_width_all(2)
	asb.set_content_margin_all(16)
	_archive_panel.add_theme_stylebox_override("panel", asb)
	_stage.add_child(_archive_panel)
	var avb := VBoxContainer.new()
	_archive_panel.add_child(avb)
	var at := Label.new()
	at.text = "Diário - cartas e documentos"
	at.add_theme_font_size_override("font_size", 18)
	at.add_theme_color_override("font_color", Color(0.95, 0.8, 0.45))
	avb.add_child(at)
	_list = ItemList.new()
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.item_activated.connect(_open_from_archive)
	avb.add_child(_list)
	var ah := Label.new()
	ah.text = "[W/S] escolher   [E] abrir   [Esc/J] fechar"
	ah.add_theme_font_size_override("font_size", 10)
	ah.add_theme_color_override("font_color", Color(0.7, 0.7, 0.75))
	avb.add_child(ah)

	# ----- aviso (toast) no topo da tela, visível mesmo sem abrir nada
	_toast = Label.new()
	_toast.anchor_left = 0.0
	_toast.anchor_right = 1.0
	_toast.offset_top = 14
	_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast.add_theme_font_size_override("font_size", 15)
	_toast.add_theme_color_override("font_color", Color(1.0, 0.9, 0.5))
	_toast.add_theme_color_override("font_outline_color", Color.BLACK)
	_toast.add_theme_constant_override("outline_size", 4)
	_toast.modulate.a = 0.0
	add_child(_toast)

## Mostra um aviso curto no topo da tela.
func toast(text: String) -> void:
	_toast.text = text
	_toast.modulate.a = 1.0
	if _toast_tween:
		_toast_tween.kill()
	_toast_tween = create_tween()
	_toast_tween.tween_interval(2.6)
	_toast_tween.tween_property(_toast, "modulate:a", 0.0, 0.6)

## Adiciona o documento ao diário (sem abrir). mark_read = true marca como lido.
func acquire(id: String, mark_read := false) -> void:
	var d := DialogueDB.get_document(id)
	if d.is_empty():
		push_warning("Documento não encontrado: " + id)
		return
	if not Game.documents.has(id):
		Game.documents.append(id)
		if not mark_read:
			toast("Novo documento: %s   (J = diário)" % d["title"])
	if mark_read:
		Game.docs_read[id] = true

## Abre um documento para leitura (e o adiciona ao diário).
func show_document(id: String) -> void:
	if _active and _mode != "archive":
		return
	if Game.ui_open_count > 0 and not _active:
		return
	var d := DialogueDB.get_document(id)
	if d.is_empty():
		push_warning("Documento não encontrado: " + id)
		return
	acquire(id, true)
	if d.has("set_flag"):
		Game.set_flag(d["set_flag"])
	_open_session()
	_from_archive = _mode == "archive"
	_mode = "doc"
	_pages = d["pages"]
	_page = 0
	var kind: String = d.get("kind", "document")
	_doc_style.bg_color = PAPER.get(kind, PAPER["document"])
	_kind.text = KIND_NAME.get(kind, "Documento")
	_title.text = d["title"]
	_doc_panel.visible = true
	_archive_panel.visible = false
	_render()

func open_archive() -> void:
	if _active or Game.ui_open_count > 0:
		return
	_open_session()
	_mode = "archive"
	_from_archive = false
	_refresh_list()
	_doc_panel.visible = false
	_archive_panel.visible = true

func _refresh_list() -> void:
	_list.clear()
	if Game.documents.is_empty():
		_list.add_item("(nenhum documento ainda)")
		_list.set_item_disabled(0, true)
		return
	for id in Game.documents:
		var d := DialogueDB.get_document(id)
		var tag := "" if Game.docs_read.has(id) else "   [NOVO]"
		_list.add_item("%s - %s%s" % [KIND_NAME.get(d.get("kind", "document"), "Documento"), d["title"], tag])
	_list.select(0)
	_list.grab_focus()

func _open_from_archive(index: int) -> void:
	if index >= 0 and index < Game.documents.size():
		show_document(Game.documents[index])

func _render() -> void:
	_body.text = _pages[_page]
	_page_label.text = "  Página %d/%d  " % [_page + 1, _pages.size()]
	var multi := _pages.size() > 1
	_prev.visible = multi
	_nextb.visible = multi
	_prev.disabled = _page == 0
	_nextb.disabled = _page == _pages.size() - 1

func _flip(step: int) -> void:
	_page = clampi(_page + step, 0, _pages.size() - 1)
	_render()

# Fecha o documento: volta para o diário se veio de lá, senão fecha tudo.
func _close_doc() -> void:
	if _from_archive:
		_mode = "archive"
		_from_archive = false
		_refresh_list()
		_doc_panel.visible = false
		_archive_panel.visible = true
	else:
		_close_session()

func _open_session() -> void:
	if not _active:
		_active = true
		_open_ms = Time.get_ticks_msec()
		_stage.visible = true
		Game.ui_opened()

func _close_session() -> void:
	_active = false
	_mode = ""
	_stage.visible = false
	Game.ui_closed()

func _unhandled_input(event: InputEvent) -> void:
	if not _active:
		if event.is_action_pressed("journal") and Game.ui_open_count == 0:
			open_archive()
			get_viewport().set_input_as_handled()
		return
	if Time.get_ticks_msec() - _open_ms < 150:
		return
	if _mode == "doc":
		if event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
			_flip(1)
		elif event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
			_flip(-1)
		elif event.is_action_pressed("interact"):
			if _page < _pages.size() - 1:
				_flip(1)
			else:
				_close_doc()
		elif event.is_action_pressed("ui_cancel"):
			_close_doc()
		else:
			return
		get_viewport().set_input_as_handled()
	elif _mode == "archive":
		if event.is_action_pressed("move_down"):
			_move_sel(1)
		elif event.is_action_pressed("move_up"):
			_move_sel(-1)
		elif event.is_action_pressed("interact"):
			var sel := _list.get_selected_items()
			if sel.size() > 0 and not Game.documents.is_empty():
				_open_from_archive(sel[0])
		elif event.is_action_pressed("ui_cancel") or event.is_action_pressed("journal"):
			_close_session()
		else:
			return
		get_viewport().set_input_as_handled()

func _move_sel(step: int) -> void:
	if Game.documents.is_empty():
		return
	var sel := _list.get_selected_items()
	var i := clampi((sel[0] if sel.size() > 0 else 0) + step, 0, Game.documents.size() - 1)
	_list.select(i)
	_list.ensure_current_is_visible()
