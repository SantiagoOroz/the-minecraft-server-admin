extends Resource
class_name ItemData

@export var display_name: String
@export var icon: Texture2D
@export var amount: int = 0
@export var rate: int = 0 

# --- SISTEMA DE RECETAS ---
# Key: El ItemData del ingrediente (Arrastra el archivo .tres aquí)
# Value: Cantidad requerida (int)
@export var crafting_recipe: Dictionary = {} 
@export var craft_output_amount: int = 1
