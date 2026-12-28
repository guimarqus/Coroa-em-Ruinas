class_name FreezeAbilityDefinition
extends Resource
## Habilidade Congelar do Mago do Gelo (GDD seção 12). Números são hipóteses de playtest.

@export var duration_seconds: float = 6.0
@export var cooldown_seconds: float = 12.0
## Contrapartida: superfície escorregadia durante o efeito e por este tempo após o degelo.
@export var slippery_after_seconds: float = 3.0
@export var frozen_friction: float = 0.05
