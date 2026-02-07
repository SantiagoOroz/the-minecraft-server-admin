extends Resource
class_name StructureData

@export var structure_name: String = "Unknown Location"
@export var structure_image: Texture2D
@export var max_health: int = 2 # How many times can we click it?
@export var loot_table: Array[ItemData] # What does it drop?
@export var total_resource_pool: int = 3
# Cantidad total aproximada de recursos que dará esta estructura --- Ejemplo: Si tiene 100 HP y esto es 20, darás 1 recurso cada 5 de daño.
# Daño por segundo a la armadura del jugador (Durabilidad)
@export var hazard_dps: float = 5.0
