# Sombras do Trauma — base do jogo (Godot 4.3+)

Abra a pasta no Godot 4.3 (ou superior) e aperte F5. Tudo é montado por código, então não precisa de arte para testar.

## Controles
WASD mover/escada · Shift correr · Espaço pular · Botão direito mirar · Botão esquerdo atirar (e se soltar da possessão)
R recarregar · F golpe corpo a corpo · E acender vela / armar armadilha de urso
1-4 armas de fogo · 5 barra de ferro · 0 desarmado (punhos) — provisório, até existir o inventário
Sem arma de fogo equipada, o botão direito do mouse ataca corpo a corpo (segure para encadear golpes).
F1 fase de teste · F2 boss Trauma Melancólico · F3 boss Protetora Distorcida

## Estrutura
- scripts/player/ — player.gd + state machine (Idle, Walk, Run, Jump, Attack, Hurt, Climb, Possessed)
- scripts/weapons/ — weapon_data.gd (pistola, shotgun, revólver, magnum) e weapon.gd (munição própria, cadência, crítico, recarga, raycast)
- scripts/enemies/ — enemy.gd (base) + Boneca, Perturbada, Observador do Relógio, Marionete
- scripts/bosses/ — Trauma Melancólico, cordas de forca, Protetora Distorcida (cabeça = ponto fraco)
- scripts/world/ — escada, fogo/armadilha de urso, objetos inflamáveis, vela, objetos quebráveis (breakable.gd)

## Trocar para sprites separados
Em player.gd, _build_visual(): cada ColorRect (cabeça, tronco, braços, pernas) pode virar um Sprite2D. Os pivôs (arm_pivot, leg_*_pivot) já giram; a arma fica no Marker2D "WeaponMarker".

## Camadas de física
1 mundo · 2 plataformas (one-way) · 3 jogador · 4 inimigos · 5 escadas · 6 obstáculos (marionetes) · 7 boneca assombrada · 8 corpo do chefe (atravessável correndo)

## Ainda não feito
Inventário 12x12 estilo RE1 (equipar com duplo clique chamaria player.equip_weapon(id)), itens de cura/vida máxima (player.heal e restore_max_health já existem), bancada de combinação, arma branca definitiva e arte/animações reais.

## Regras recentes
- Correr atravessa o corpo do boss Protetora (o dano continua), mas NÃO atravessa marionetes.
- Boneca assombrada não ataca se você mirar, ou se ficar parado (Idle) a 70px ou mais dela.
- Armar armadilha de urso (E ao lado dela) leva 20 frames. A Protetora paralisada por uma armadilha a destrói ao se soltar.
- Armas de fogo e a barra de ferro quebram objetos quebráveis; punhos não.
- Espinhos (Hazard kind "spikes"): dano 35 e knockback forte para cima e para longe ao encostar.
- Muro reforçado (Breakable kind "reinforced"): só quebra com ataque forte (barra de ferro, mirando, carga a partir de 80%). Tiros e golpes fracos não o ferem.
- Coletáveis (pickup.gd): kit de cura (+40 HP), tônico (+20 vida máxima) e munição por arma. Não são consumidos se você já está cheio. Inimigos comuns largam itens (35%); bosses e marionetes não.

## Diálogos, cartas e documentos
- Escreva o conteúdo em scripts/dialogue/dialogue_db.gd (formato explicado no topo do arquivo).
- E interage com NPCs, placas e papéis; J abre o diário com tudo que você já pegou. O jogo pausa enquanto a janela está aberta.
- Colocar em uma fase: _npc("id_do_dialogo", x, y_do_chão) e _readable("id_do_documento", x, y_do_chão) em main.gd.
- Flags (Game.set_flag / has_flag) permitem ramificar diálogos e liberar coisas depois de ler algo.
