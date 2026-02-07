extends PanelContainer

# --- DATOS ---
var my_building_data: BuildingData
var current_level: int = -1 
var current_stage_data: BuildingStage

# Timer interno
var production_timer: float = 0.0
var is_producing: bool = false

# --- REFERENCIAS UI (Nombres Únicos %) ---
@onready var icon_rect = %Icon
@onready var name_label = %NameLabel
@onready var output_label = %OutputLabel
@onready var timer_bar = %TimerBar
@onready var upgrade_button = %UpgradeButton
@onready var cost_container = %CostContainer

# Cache para optimización
var cost_labels_cache: Dictionary = {}

func _ready():
	# --- CORRECCIÓN 1: FORZAR TEXTO BLANCO EN BOTÓN DESACTIVADO ---
	# Esto hace que cuando el botón esté 'disabled' (MAX), el texto siga siendo blanco.
	upgrade_button.add_theme_color_override("font_disabled_color", Color.WHITE)

func setup(data: BuildingData):
	my_building_data = data
	refresh_ui_state()

func _process(delta: float):
	if my_building_data == null: return

	# 1. LOGICA DE PRODUCCIÓN
	if is_producing and current_stage_data:
		production_timer += delta
		if current_stage_data.production_interval > 0:
			var progress = production_timer / current_stage_data.production_interval
			timer_bar.value = clamp(progress * 100, 0, 100)
		
		if production_timer >= current_stage_data.production_interval:
			production_timer = 0.0
			produce_resources()

	# 2. LOGICA DE ESTADO DEL BOTÓN
	update_button_state()
	
	# 3. ACTUALIZACIÓN DE COLORES
	update_cost_colors()

func produce_resources():
	if current_stage_data and current_stage_data.output_item:
		current_stage_data.output_item.amount += current_stage_data.output_amount

func update_button_state():
	if my_building_data == null: return

	var next_lvl_index = current_level + 1
	
	# Caso MAX LEVEL
	if next_lvl_index >= my_building_data.stages.size():
		upgrade_button.disabled = true
		upgrade_button.text = "MAX"
		return

	# Caso Upgrade Disponible
	var next_stage = my_building_data.stages[next_lvl_index]
	var can_afford = true
	
	for resource in next_stage.construction_cost:
		var required = next_stage.construction_cost[resource]
		if resource and resource.amount < required:
			can_afford = false
			break
	
	upgrade_button.disabled = not can_afford

# --- ACTUALIZACIÓN DE COLORES (OPTIMIZADA) ---
func update_cost_colors():
	if current_level + 1 >= my_building_data.stages.size():
		return

	var next_stage = my_building_data.stages[current_level + 1]
	
	for resource in next_stage.construction_cost:
		if cost_labels_cache.has(resource):
			var label_node = cost_labels_cache[resource]
			var cost_needed = next_stage.construction_cost[resource]
			
			if resource.amount < cost_needed:
				label_node.modulate = Color(1, 0.4, 0.4) # Rojo si falta
			else:
				label_node.modulate = Color(1, 1, 1)     # Blanco si alcanza

# --- GENERACIÓN DE UI (PESADA) ---
func refresh_ui_state():
	if my_building_data == null: return
	
	if current_level == -1:
		var first_stage = my_building_data.stages[0]
		
		icon_rect.texture = first_stage.icon
		icon_rect.modulate = Color(0.5, 0.5, 0.5, 0.5) 
		name_label.text = "Not Built: " + first_stage.stage_name
		output_label.text = "Output: Locked"
		timer_bar.visible = false
		upgrade_button.text = "Build"
		is_producing = false
		
		draw_cost_visuals(first_stage)
		
	else:
		current_stage_data = my_building_data.stages[current_level]
		
		icon_rect.texture = current_stage_data.icon
		icon_rect.modulate = Color.WHITE
		name_label.text = current_stage_data.stage_name + " (Lvl %d)" % (current_level + 1)
		output_label.text = "+%d %s / %.1fs" % [
			current_stage_data.output_amount,
			current_stage_data.output_item.display_name,
			current_stage_data.production_interval
		]
		timer_bar.visible = true
		is_producing = true
		
		var next_idx = current_level + 1
		if next_idx < my_building_data.stages.size():
			upgrade_button.text = "Upgrade"
			draw_cost_visuals(my_building_data.stages[next_idx])
		else:
			upgrade_button.text = "MAXED"
			cost_container.visible = false

func draw_cost_visuals(stage_data: BuildingStage):
	cost_container.visible = true
	cost_container.alignment = BoxContainer.ALIGNMENT_BEGIN 
	
	for child in cost_container.get_children():
		child.queue_free()
	cost_labels_cache.clear()
	
	# 2. Añadir Texto "Cost:"
	var prefix_label = Label.new()
	prefix_label.text = "Cost:" 
	
	# --- CORRECCIÓN 2: TEXTO BLANCO PURO ---
	prefix_label.modulate = Color.WHITE 
	
	cost_container.add_child(prefix_label)
	
	# 3. Generar iconos
	for resource in stage_data.construction_cost:
		var amount_needed = stage_data.construction_cost[resource]
		
		var item_box = HBoxContainer.new()
		cost_container.add_child(item_box)
		
		var icon = TextureRect.new()
		icon.texture = resource.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(20, 20)
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		item_box.add_child(icon)
		
		var label = Label.new()
		label.text = str(amount_needed)
		item_box.add_child(label)
		
		cost_labels_cache[resource] = label

# --- SEÑALES ---
func _on_upgrade_button_pressed():
	if my_building_data == null: return

	var next_idx = current_level + 1
	if next_idx >= my_building_data.stages.size(): return
	
	var stage_target = my_building_data.stages[next_idx]
	
	for res in stage_target.construction_cost:
		if res.amount < stage_target.construction_cost[res]:
			return 
			
	for res in stage_target.construction_cost:
		res.amount -= stage_target.construction_cost[res]
		
	current_level = next_idx
	refresh_ui_state()
