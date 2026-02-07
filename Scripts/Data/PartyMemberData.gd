extends Resource
class_name PartyMemberData

@export_group("Identity")
@export var member_name: String = "Steve"
@export var role_description: String = "Miner"
@export var face_icon: Texture2D
# Lista de imágenes del equipo (Espada, Pico, Casco...)
@export var equipment_icons: Array[Texture2D] = []

@export_group("Hiring")
@export var is_hired: bool = false
@export var hire_cost: Dictionary = {} # { Wood: 100, Gold: 50 }

@export_group("Stats & Effects")
@export var dps_bonus: float = 0.0          # Ayuda a romper estructuras automáticamente
@export var defense_bonus: float = 0.0      # Reduce el daño de la armadura (Hazard)
@export var double_loot_chance: float = 0.0 # 0.0 a 1.0 (Probabilidad de duplicar loot)
@export var death_save_chance: float = 0.0  # 0.0 a 1.0 (Probabilidad de huir en vez de morir)
