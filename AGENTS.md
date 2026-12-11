# AGENTS.md - Projeto: Toy Racing Gacha (Godot 4)

## Visão Geral do Projeto
Jogo de corrida arcade 3D em escala miniatura (carrinhos de brinquedo com bonequinhos pilotos) ambientado em cenários domésticos (quarto de criança, cozinha, quintal). Possui progressão PvE (campeonatos/XP), sistema de Gacha duplo (Carrinhos e Pilotos) e futuro modo PvP assíncrono/multiplayer.

## Diretrizes Técnicas (Economia de Tokens)
- **Engine:** Godot 4.x (GDScript estritamente tipado).
- **Estilo Visual:** 3D estilizado / Low-Poly com shaders leves (plástico brilhante para brinquedos, madeira/tecido para cenário). Sem assets ultra-realistas.
- **Modularidade:** Carrinhos e Pilotos devem ser cenas separadas (`VehicleBody3D` ou `CharacterBody3D` arcade + `Node3D` de encaixe para o boneco piloto) para facilitar a troca via sistema de Gacha e inventário.

## Estrutura de Pastas de Controle
- `/docs/planos_execucao/` -> Tarefas atuais em andamento.
- `/docs/planos_concluidos/` -> Histórico de etapas finalizadas.
- `/docs/agentes/` -> Handoffs e memórias individuais:
  - `agente_godot.md` (Física, pistas, gameplay, UI)
  - `agente_3d.md` (Modelagem procedural / importação de carrinhos, pilotos e props de quarto)
  - `agente_sistemas.md` (Economia, Gacha, XP, Salvamento JSON/Resource)

## Regra de Handoff
Ao finalizar qualquer tarefa, o agente deve atualizar seu respectivo arquivo `.md` em `/docs/agentes/` resumindo o que foi alterado e qual o próximo passo imediato.