class_name StateMachine extends Node

# Estado ativo agora, e dicionário nome -> estado.
var current: State
var states := {}

# Cria uma instância de cada script de estado, injeta player/machine e adiciona como nó filho.
func setup(p: Player, scripts: Dictionary) -> void:
	for n in scripts:
		var s: State = (scripts[n] as GDScript).new()
		s.name = n
		s.player = p
		s.machine = self
		add_child(s)
		states[n] = s

# Troca de estado: chama exit() no atual e enter() no novo.
func change(state_name: String, msg := {}) -> void:
	if current:
		current.exit()
	current = states[state_name]
	current.enter(msg)

# Repassa cada frame de física ao estado ativo.
func _physics_process(delta: float) -> void:
	if current:
		current.physics_update(delta)
