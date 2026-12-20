class_name DialogueDB extends RefCounted
## Banco de diálogos e documentos. EDITE AQUI para escrever o seu conteúdo.
##
## DIÁLOGO = dicionário de nós. O primeiro nó é sempre "start". Campos de cada nó (todos opcionais):
##   speaker   : quem fala. Vazio = narração (aparece em itálico, sem nome)
##   text      : o texto (aceita BBCode: [b], [i], [color=red]...)
##   next      : id do próximo nó ("end" ou ausente = fecha o diálogo)
##   choices   : lista de escolhas { text, goto, set_flag?, if_flag?, if_not_flag? }
##   branch    : { flag, yes, no } -> vai para "yes" se a flag estiver ligada, senão "no" (nó sem texto)
##   set_flag  : liga uma flag ao entrar no nó (flags ficam em Game.flags)
##   give_doc  : entrega um documento ao diário (id de DOCUMENTS)
##
## DOCUMENTO: { title, kind ("letter"|"document"|"diary"|"note"), pages: [texto, ...], set_flag? }

static func get_dialogue(id: String) -> Dictionary:
	return DIALOGUES.get(id, {})

static func get_document(id: String) -> Dictionary:
	return DOCUMENTS.get(id, {})

const DIALOGUES := {
	"vigia": {
		# Nó de decisão: se já conversou antes, vai para "retorno"; senão, "intro".
		"start": {"branch": {"flag": "falou_vigia", "yes": "retorno", "no": "intro"}},
		"intro": {
			"speaker": "Vigia",
			"text": "Você não devia estar aqui... Ninguém atravessa esta casa à noite e volta o mesmo.",
			"set_flag": "falou_vigia",
			"next": "menu",
		},
		"retorno": {"speaker": "Vigia", "text": "De novo você. O que mais quer saber?", "next": "menu"},
		"menu": {
			"speaker": "Vigia",
			"text": "Pergunte logo. A noite é curta.",
			"choices": [
				{"text": "Quem é você?", "goto": "quem"},
				{"text": "O que aconteceu nesta casa?", "goto": "casa"},
				# Só aparece depois de ler a carta e antes de mostrá-la ao Vigia:
				{"text": "Achei uma carta amassada.", "goto": "carta", "if_flag": "leu_carta_mae", "if_not_flag": "vigia_viu_carta"},
				{"text": "Já sei o bastante. Vou indo.", "goto": "adeus"},
			],
		},
		"quem": {"speaker": "Vigia", "text": "Eu só vigio. Alguém precisa ficar de olho enquanto o relógio anda.", "next": "menu"},
		"casa": {
			"speaker": "Vigia",
			"text": "A família se desfez depois do acidente. Desde então, a casa guarda o que eles não quiseram lembrar.",
			"set_flag": "soube_da_casa",
			"next": "casa2",
		},
		"casa2": {"speaker": "", "text": "As paredes parecem respirar quando ele fala.", "next": "menu"},
		"carta": {
			"speaker": "Vigia",
			"text": "Essa letra... é da mãe da menina. Pegue isto: indica onde fica a biblioteca. Não demore.",
			"set_flag": "vigia_viu_carta",
			"give_doc": "bilhete_vigia",
			"next": "menu",
		},
		"adeus": {
			"speaker": "Vigia",
			"text": "Boa sorte. Cuidado com as bonecas: se você ficar parado, ou mirar andando devagar, elas não atacam.",
			"next": "end",
		},
	},
	"placa": {
		"start": {"speaker": "", "text": "Uma placa torta, escrita à mão: \"Não acorde o que dorme. Não corra diante delas.\"", "next": "end"},
	},
}

const DOCUMENTS := {
	"carta_mae": {
		"title": "Carta amassada",
		"kind": "letter",
		"set_flag": "leu_carta_mae",
		"pages": [
			"[i]Querida Helena,[/i]\n\nA casa está silenciosa demais desde aquela noite. Guardei as suas bonecas no porão, mas ainda ouço passos lá embaixo.\n\nSe você voltar, não corra. Elas só se movem quando você se move sem olhar para elas.",
			"Deixei a chave da biblioteca com o Vigia. Ele sabe o que fazer.\n\nNão deixe o relógio da sala tocar à meia-noite.\n\n[right]Com amor,\nsua mãe[/right]",
		],
	},
	"bilhete_vigia": {
		"title": "Bilhete do Vigia",
		"kind": "note",
		"pages": ["Biblioteca: terceira estante, atrás do relógio parado.\n\n[i]Não confie no ponteiro que anda para trás.[/i]"],
	},
	"diario_pagina": {
		"title": "Diário rasgado",
		"kind": "diary",
		"pages": [
			"[b]12 de março[/b]\n\nHoje o relógio da sala parou, mas eu continuo ouvindo o tique-taque. Vem de dentro das paredes.",
			"[b]14 de março[/b]\n\nHá algo que me observa. Não pisca, não respira. Quando olho de volta, ele vai embora... mas deixa a sensação de que levou um pedaço de mim.",
			"[b]16 de março[/b]\n\nO que mais dói não é o medo. É a culpa. Ela flutua pela casa e se enforca nas vigas toda noite, e eu acordo com a corda no pescoço.",
		],
	},
	"relatorio_medico": {
		"title": "Relatório - Paciente 07",
		"kind": "document",
		"pages": [
			"[b]CLÍNICA SANTA MARGARIDA[/b]\nPaciente: 07\nDiagnóstico: luto complicado, episódios dissociativos\n\n[b]Observações:[/b]\nA paciente relata que as bonecas \"se aproximam quando ninguém olha\". Dorme com as luzes acesas.",
			"[b]Conduta:[/b]\nManter acompanhamento. Evitar objetos que lembrem a perda.\n\n[i]Anotação à mão: ela não melhora. A casa piora com ela.[/i]",
		],
	},
}
