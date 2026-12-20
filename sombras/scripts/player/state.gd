class_name State extends Node
## Classe base de todo estado do jogador.

# Preenchidos pela StateMachine quando o estado é criado.
var player: Player
var machine: StateMachine

# Chamado UMA vez ao entrar no estado. msg carrega dados opcionais do estado anterior.
func enter(_msg := {}) -> void:
	pass

# Chamado ao sair do estado (limpezas, restaurar colisões, etc.).
func exit() -> void:
	pass

# Chamado todo frame de física enquanto este estado está ativo. Cada estado sobrescreve.
func physics_update(_delta: float) -> void:
	pass
