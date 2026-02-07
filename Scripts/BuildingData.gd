extends Resource
class_name BuildingData

@export var id: String = "building_id" # Útil para guardado
@export var description: String = "Generates resources over time."

# AQUÍ ESTÁ LA MAGIA: Una lista de etapas.
# Index 0 = Nivel 1, Index 1 = Nivel 2, etc.
@export var stages: Array[BuildingStage] = []
