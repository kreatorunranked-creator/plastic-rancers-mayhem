# Handoff - Agente Godot

## Última Atualização
- **Data:** 2026-12-11
- **Status:** Corrigido preview 3D da Garagem com modo `is_showcase`.

## O que foi feito
1. **`res://scripts/toy_car.gd`**:
   - Adicionado `@export var is_showcase: bool = false`.
   - Quando `is_showcase == true`, desativa `_physics_process`, ignora inputs/IA e desativa a câmera interna do carro.
2. **`res://scripts/garage_menu.gd` e `res://scenes/garage_menu.tscn`**:
   - Ao instanciar o carrinho de pré-visualização, define `is_showcase = true` e posiciona em `Vector3(0, 0.5, 0)` sobre o `Turntable`.
   - Adicionado `StaticBody3D` (`PlatformBody`) com `CylinderShape3D` no pedestal por segurança.

## Próximo passo imediato
- Verificar no editor Godot 4 que o carrinho permanece estável e girando suavemente no pedestal da Garagem.
