extends Resource
class_name BuildingStage

@export_group("Visuals")
@export var stage_name: String = "Basic Farm"
@export var icon: Texture2D

@export_group("Cost (To Unlock This Stage)")
# Diccionario: { Key: Wood.tres, Value: 100 }
@export var construction_cost: Dictionary = {}

@export_group("Production (Output)")
# Qué item produce
@export var output_item: ItemData
# Cuántos produce por ciclo
@export var output_amount: int = 1
# Cuánto tarda en producir (segundos)
@export var production_interval: float = 5.0
