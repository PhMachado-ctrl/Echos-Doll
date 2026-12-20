extends Node
## Autoload "Game": registra as teclas, guarda o nível atual e o estado global da história
## (flags, documentos adquiridos) e controla a pausa das janelas de diálogo/leitura.

var current_level := 1

# --- Estado da história (sobrevive a recarregar a fase) ---
var flags := {}              # flags ligadas por diálogos/documentos (ex.: "leu_carta_mae")
var documents: Array = []    # ids dos documentos já adquiridos, em ordem
var docs_read := {}          # ids dos documentos já lidos

# --- Janelas de UI (criadas aqui para existirem em qualquer fase) ---
var dialogue_ui
var document_ui
var ui_open_count := 0       # > 0 = alguma janela aberta (jogo pausado)

func _ready() -> void:
	_register_inputs()
	dialogue_ui = load("res://scripts/ui/dialogue_ui.gd").new()
	document_ui = load("res://scripts/ui/document_ui.gd").new()
	add_child(dialogue_ui)
	add_child(document_ui)

func set_flag(flag_name: String, value := true) -> void:
	flags[flag_name] = value

func has_flag(flag_name: String) -> bool:
	return flags.get(flag_name, false)

# Chamados pelas janelas ao abrir/fechar: pausam o jogo enquanto houver alguma aberta.
func ui_opened() -> void:
	ui_open_count += 1
	get_tree().paused = true

func ui_closed() -> void:
	ui_open_count = maxi(0, ui_open_count - 1)
	if ui_open_count == 0:
		get_tree().paused = false

# Cria as ações de input por código, assim o projeto não depende de configurar o Mapa de Entrada no editor.
# Para mudar uma tecla, altere o dicionário abaixo.
func _register_inputs() -> void:
	var keys := {
		"move_left": KEY_A, "move_right": KEY_D, "move_up": KEY_W, "move_down": KEY_S,
		"run": KEY_SHIFT, "jump": KEY_SPACE, "reload": KEY_R, "interact": KEY_E,
		"melee": KEY_F, "inventory": KEY_I, "journal": KEY_J,
	}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev := InputEventKey.new()
		ev.physical_keycode = keys[action]
		InputMap.action_add_event(action, ev)
	# Botões do mouse: direito = mirar, esquerdo = atirar (e se soltar da possessão).
	var buttons := {"aim": MOUSE_BUTTON_RIGHT, "shoot": MOUSE_BUTTON_LEFT}
	for action in buttons:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		var ev2 := InputEventMouseButton.new()
		ev2.button_index = buttons[action]
		InputMap.action_add_event(action, ev2)
