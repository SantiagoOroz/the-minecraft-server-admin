extends Control

# --- CONFIGURACIÓN (Inspector) ---
@export_group("Scene References")
@export var resource_row_scene: PackedScene 
@export var slot_scene: PackedScene 

@export_group("Game Data")
@export var game_items: Array[ItemData] = []
@export var available_structures: Array[StructureData] = []
@export var starting_structure: StructureData
@export_group("Buildings Data")
@export var building_list: Array[BuildingData] = [] # Arrastra tus .tres aquí (LumberMill.tres)
@export var building_row_scene: PackedScene # Arrastra BuildingRow.tscn

@export_group("Player Stats")
@export var max_armor_durability: float = 100.0 

@export_group("Party System")
@export var party_members_list: Array[PartyMemberData] = [] # Arrastra tus Steves aquí
@export var party_row_scene: PackedScene

# --- REFERENCIAS UI (Nombres Únicos %) ---
@onready var location_name_label = %LocationNameLabel
@onready var location_image = %LocationImage
@onready var health_bar = %StructureHealthBar
@onready var btn_loot = %Btn_Loot 
@onready var durability_bar = %DurabilityBar
@onready var btn_flee = %Btn_Flee
@onready var buildings_container = %BuildingsContainer # Crea un VBoxContainer en tu UI derecha
@onready var party_container = %PartyContainer # Crea este VBox en tu UI

# Paneles de Inventario
@onready var resource_container = %ResourceList
@onready var inventory_grid = %InventoryGrid
@onready var game_log = %GameLog 

# Referencia al Reloj (Asumiendo que es hijo directo de GameUI)
@onready var game_clock = $GameClock 
@onready var day_label = %DayLabel # Referencia al Label del número (Nombre Único)

# --- VARIABLES DE ESTADO ---
var current_structure_data: StructureData
var current_health: int = 0
var current_durability: float = 0.0
var current_hazard_dps: float = 0.0
var is_expedition_active: bool = false
var wait_base: int = 0

# Variables del "Damage Accumulator System"
var damage_accumulator: float = 0.0
var damage_cost_per_resource: float = 1.0

# Mochila temporal
var expedition_inventory: Dictionary = {} 

# Variables acumuladas de la Party
var total_party_dps: float = 0.0
var total_party_def: float = 0.0
var total_party_luck: float = 0.0 # Chance de loot doble
var total_party_save: float = 0.0 # Chance de salvarse
# Variable auxiliar para el DPS pasivo
var _passive_dmg_accumulator: float = 0.0

func _ready():
	# --- DYNAMIC RESOURCE LOADING ---
	# Load all resources from Data folders to ensure new content appears without manual assignment
	_merge_resources(game_items, _load_resources_from_dir("res://Data/Resources"))
	_merge_resources(available_structures, _load_resources_from_dir("res://Data/Structures"))
	_merge_resources(building_list, _load_resources_from_dir("res://Data/Buildings"))
	_merge_resources(party_members_list, _load_resources_from_dir("res://Data/Party"))

	# 1. Inicializar UI Global (Lista de Recursos)
	# Generamos una fila por cada item definido en game_items.
	# La fila se encargará de mostrar el crafteo si el item tiene receta.
	for item in game_items:
		add_resource_row(item)
	
	# 3. Arrancar el juego
	if starting_structure:
		load_structure(starting_structure)
	elif available_structures.size() > 0:
		spawn_next_structure()
	else:
		game_log.text = ">> WARNING: No starting structure or available structures defined.\n"
	
	# NUEVO: Inicializar edificios
	for building_data in building_list:
		var row = building_row_scene.instantiate()
		buildings_container.add_child(row)
		row.setup(building_data) # El row se encarga del resto
	
	# --- CONEXIÓN DEL RELOJ ---
	if game_clock:
		# 1. Conectar la señal: Cuando el reloj cambie, ejecuta _on_day_changed
		game_clock.day_changed.connect(_update_day_ui)
		
		# 2. Inicializar el texto ahora mismo (para que no salga vacío al iniciar)
		_update_day_ui(game_clock.current_day)
	
	# INICIALIZAR PARTY
	setup_party_ui()
	recalculate_party_stats()

func _process(delta: float) -> void:
	# --- MOTOR DE DURABILIDAD (HAZARD ENGINE) ---
	if is_expedition_active and current_durability > 0:
		current_durability -= current_hazard_dps * delta
		durability_bar.value = current_durability
		
		if current_durability <= 0:
			die_expedition()
	
	if is_expedition_active and current_durability > 0:
		# 1. EFECTO DEFENSA (Reducir Hazard)
		# El daño final no puede ser menor que 0 (no te curan, solo protegen)
		var final_hazard = max(0.0, current_hazard_dps - total_party_def)
		
		current_durability -= final_hazard * delta
		durability_bar.value = current_durability
		
		# 2. EFECTO DPS (Daño automático a la estructura)
		if total_party_dps > 0:
			# Para no spammear la función damage_structure cada frame con números decimales,
			# usamos el acumulador de daño directamente aquí o llamamos a damage con int.
			# Opción limpia: Acumular daño interno y soltarlo cuando sea >= 1
			_apply_passive_damage(delta)
			
		if current_durability <= 0:
			attempt_death_or_save() # Nueva función para lógica de salvación

# ==========================================================
#       CORE LOOP: ESTRUCTURA Y COMBATE
# ==========================================================

func load_structure(data: StructureData):
	current_structure_data = data
	current_health = data.max_health
	
	is_expedition_active = true
	current_durability = max_armor_durability
	current_hazard_dps = data.hazard_dps 
	damage_accumulator = 0.0
	
	var pool_size = max(1, data.total_resource_pool)
	damage_cost_per_resource = float(data.max_health) / float(pool_size)
	
	location_name_label.text = data.structure_name
	location_image.texture = data.structure_image
	
	health_bar.max_value = data.max_health
	health_bar.value = current_health
	health_bar.visible = true
	
	durability_bar.max_value = max_armor_durability
	durability_bar.value = current_durability
	durability_bar.visible = true
	
	btn_loot.visible = true
	btn_flee.visible = true
	btn_flee.disabled = false
	
	game_log.text = ">> DEPLOYED: " + data.structure_name + " (Hazard: " + str(current_hazard_dps) + "/s)\n" + game_log.text

func damage_structure(damage_amount: int):
	if not is_expedition_active: return

	current_health -= damage_amount
	health_bar.value = current_health
	
	damage_accumulator += damage_amount
	while damage_accumulator >= damage_cost_per_resource:
		damage_accumulator -= damage_cost_per_resource
		give_loot_reward()
		
	if current_health <= 0:
		conquer_structure()

func give_loot_reward():
	if current_structure_data.loot_table.size() > 0:
		var item_data = current_structure_data.loot_table.pick_random()
		
		# Lógica de Duplicación (Party Luck)
		var final_amount = 1
		if total_party_luck > 0 and randf() < total_party_luck:
			final_amount = 2
			# Opcional: Feedback visual ("x2!")
			
		add_item_to_expedition(item_data.display_name, final_amount)

# ==========================================================
#       RESOLUCIÓN: CONQUISTAR vs HUIR vs MORIR
# ==========================================================

func conquer_structure():
	is_expedition_active = false
	game_log.text = ">> CONQUEST! Structure destroyed. 100% Loot secured.\n" + game_log.text
	bank_items(expedition_inventory)
	finish_expedition_sequence()

func _on_btn_flee_pressed():
	if not is_expedition_active: return
	is_expedition_active = false
	
	game_log.text = ">> RETREATING! Keeping 50% of loot...\n" + game_log.text
	
	var fled_inventory = {}
	for item_name in expedition_inventory:
		var total_amount = expedition_inventory[item_name]
		var safe_amount = floor(total_amount * 0.5)
		if safe_amount > 0:
			fled_inventory[item_name] = safe_amount
			
	bank_items(fled_inventory)
	finish_expedition_sequence()

func die_expedition():
	is_expedition_active = false
	game_log.text = ">> ARMOR BROKEN! Emergency teleport. ALL LOOT LOST.\n" + game_log.text
	finish_expedition_sequence()

func finish_expedition_sequence():
	expedition_inventory.clear()
	update_inventory_ui()
	
	btn_loot.visible = false
	btn_flee.visible = false
	health_bar.visible = false
	durability_bar.visible = false
	location_image.texture = null
	location_name_label.text = "Returning to base..."
	if wait_base!=0:
		await get_tree().create_timer(wait_base).timeout
	spawn_next_structure()

# ==========================================================
#       SISTEMA DE BANCO (TRANSFERENCIA)
# ==========================================================

func bank_items(items_to_bank: Dictionary):
	for item_name in items_to_bank:
		var amount = items_to_bank[item_name]
		var global_item = find_global_item(item_name)
		
		if global_item:
			global_item.amount += amount
		else:
			printerr("ERROR: Item " + item_name + " not found in global DB.")

func spawn_next_structure():
	if available_structures.size() > 0:
		var next_struct = available_structures.pick_random()
		load_structure(next_struct)
	else:
		if starting_structure:
			load_structure(starting_structure)

# ==========================================================
#       UI HELPERS & SEÑALES
# ==========================================================

func add_resource_row(item: ItemData):
	if resource_row_scene:
		var new_row = resource_row_scene.instantiate()
		new_row.setup(item) 
		resource_container.add_child(new_row)

func add_item_to_expedition(item_name: String, amount: int):
	if expedition_inventory.has(item_name):
		expedition_inventory[item_name] += amount
	else:
		expedition_inventory[item_name] = amount
	update_inventory_ui()

func update_inventory_ui():
	for child in inventory_grid.get_children():
		child.queue_free()
	
	for item_name in expedition_inventory:
		if slot_scene:
			var new_slot = slot_scene.instantiate()
			inventory_grid.add_child(new_slot)
			var amount = expedition_inventory[item_name]
			var icon = get_item_icon(item_name)
			new_slot.set_item(icon, amount)

func find_global_item(search_name: String) -> ItemData:
	for item in game_items:
		if item.display_name == search_name: return item
	return null

func get_item_icon(search_name: String) -> Texture2D:
	var item = find_global_item(search_name)
	return item.icon if item else null

func _on_btn_loot_action_triggered():
	damage_structure(1)

# Función simple que solo actualiza el texto
func _update_day_ui(new_day: int):
	day_label.text = str(new_day)

# ===================================================================
#      Player functions
# ===================================================================
func setup_party_ui():
	for member in party_members_list:
		var row = party_row_scene.instantiate()
		party_container.add_child(row)
		row.setup(member)
		# Conectar señal para recalcular cuando contrates a alguien
		row.member_hired.connect(_on_member_hired)

func _on_member_hired(_member):
	recalculate_party_stats()

func recalculate_party_stats():
	total_party_dps = 0.0
	total_party_def = 0.0
	total_party_luck = 0.0
	total_party_save = 0.0
	
	for m in party_members_list:
		if m.is_hired:
			total_party_dps += m.dps_bonus
			total_party_def += m.defense_bonus
			total_party_luck += m.double_loot_chance
			# La probabilidad de salvación no se suma linealmente (sería OP), 
			# usaremos la del mejor miembro o acumulativa simple si prefieres.
			# Acumulativa simple para empezar (cuidado que no pase de 1.0):
			total_party_save += m.death_save_chance

func _apply_passive_damage(delta: float):
	_passive_dmg_accumulator += total_party_dps * delta
	if _passive_dmg_accumulator >= 1.0:
		var damage_to_apply = int(_passive_dmg_accumulator)
		_passive_dmg_accumulator -= damage_to_apply
		damage_structure(damage_to_apply)
		
# Modificamos la muerte para la SALVACIÓN
func attempt_death_or_save():
	# Si ya estamos muertos, evitar llamar esto varias veces
	if not is_expedition_active: return
	
	# Lógica "Second Chance"
	if total_party_save > 0 and randf() < total_party_save:
		game_log.text = ">> SAVED BY PARTY! Emergency escape triggered!\n" + game_log.text
		# Ejecutamos Huida en vez de Muerte
		_on_btn_flee_pressed() 
	else:
		# Muerte normal
		die_expedition()

# ===================================================================
#      DYNAMIC RESOURCE LOADING HELPERS
# ===================================================================

func _load_resources_from_dir(path: String) -> Array:
	var res_array = []
	var dir = DirAccess.open(path)
	if dir:
		dir.list_dir_begin()
		var file_name = dir.get_next()
		while file_name != "":
			if not dir.current_is_dir():
				# Check for .tres (and .remap for exported builds)
				if file_name.ends_with(".tres") or file_name.ends_with(".remap"):
					var clean_name = file_name.replace(".remap", "")
					var full_path = path + "/" + clean_name
					
					# Prevent loading self if mistakenly scanning self (unlikely here but good practice)
					# Also, avoid loading validation/temp files if any. 
					
					var res = load(full_path)
					if res:
						res_array.append(res)
			file_name = dir.get_next()
	return res_array

func _merge_resources(target_array: Array, new_resources: Array):
	for res in new_resources:
		if not target_array.has(res):
			target_array.append(res)
