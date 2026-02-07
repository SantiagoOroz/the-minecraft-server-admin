extends PanelContainer

# --- CONFIGURACIÓN ---
var my_item_data: ItemData

# --- REFERENCIAS UI STANDARD (Nombres Únicos %) ---
@onready var icon_rect = %Icon
@onready var name_label = %NameLabel
@onready var amount_label = %AmountLabel
@onready var rate_label = %RateLabel

# --- REFERENCIAS UI CRAFTING (Nombres Únicos %) ---
@onready var crafting_container = %CraftingContainer
@onready var ingredients_grid = %IngredientGrid
@onready var craft_slider = %CraftSlider
@onready var prediction_label = %PredictionLabel
@onready var craft_button = %CraftButton
@onready var crafteable_menu_button = %CrafteableMenuButton

# Variable interna para saber el máximo posible actual
var current_max_craftable: int = 0
var has_recipe: bool = false

func setup(item: ItemData):
	my_item_data = item

func _ready():
	if my_item_data:
		# 1. Determinar si mostramos lógica de crafteo
		has_recipe = not my_item_data.crafting_recipe.is_empty()
		
		# 2. Actualizar textos estáticos
		update_static_visuals()
		
		# 3. Lógica de visibilidad y botón
		if has_recipe:
			# Si hay receta, mostramos el botón de abrir menú, pero ocultamos el contenedor al inicio
			crafteable_menu_button.visible = true
			crafteable_menu_button.disabled = false
			crafting_container.visible = false 
			
			# Conectamos el botón para abrir/cerrar
			if not crafteable_menu_button.toggled.is_connected(_on_crafteable_menu_toggled):
				crafteable_menu_button.toggled.connect(_on_crafteable_menu_toggled)
			
			setup_crafting_ui()
		else:
			# Si no hay receta, ocultamos el botón de menú y el contenedor
			crafteable_menu_button.visible = false
			crafteable_menu_button.disabled = true
			crafting_container.visible = false
			craft_button.disabled = true

func _process(_delta):
	if my_item_data:
		amount_label.text = str(my_item_data.amount)
		
		# Solo calculamos lógica si hay receta Y el menú está visible (optimización)
		if has_recipe and crafting_container.visible:
			update_crafting_logic()

# --- LÓGICA VISUAL BÁSICA ---
func update_static_visuals():
	name_label.text = my_item_data.display_name
	icon_rect.texture = my_item_data.icon
	rate_label.text = "(+%s/s)" % my_item_data.rate
	rate_label.modulate = Color.GREEN_YELLOW

# --- LÓGICA DE CRAFTEO ---

# NUEVA FUNCIÓN: Maneja la visibilidad al presionar el botón
func _on_crafteable_menu_toggled(toggled_on: bool):
	crafting_container.visible = toggled_on
	
	# Opcional: Cambiar el icono del botón o rotarlo si quieres feedback visual
	# if toggled_on: crafteable_menu_button.text = "v" else: crafteable_menu_button.text = ">"

func setup_crafting_ui():
	# Configurar el botón para que sea toggleable (por si no lo está en el inspector)
	crafteable_menu_button.toggle_mode = true
	
	# 1. Conectar señales del slider y botón de crear
	if not craft_slider.value_changed.is_connected(_on_slider_changed):
		craft_slider.value_changed.connect(_on_slider_changed)
	if not craft_button.pressed.is_connected(_on_craft_pressed):
		craft_button.pressed.connect(_on_craft_pressed)
	
	# 2. Dibujar iconos de ingredientes necesarios
	for child in ingredients_grid.get_children():
		child.queue_free()
		
	for ingredient_data in my_item_data.crafting_recipe:
		var cost = my_item_data.crafting_recipe[ingredient_data]
		
		var icon_display = TextureRect.new()
		icon_display.texture = ingredient_data.icon
		icon_display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_display.custom_minimum_size = Vector2(24, 24)
		icon_display.tooltip_text = "Requires: %s (%d)" % [ingredient_data.display_name, cost]
		
		ingredients_grid.add_child(icon_display)

func update_crafting_logic():
	var max_possible = 999999
	
	for ingredient in my_item_data.crafting_recipe:
		var cost_per_unit = my_item_data.crafting_recipe[ingredient]
		if cost_per_unit > 0:
			var afford = ingredient.amount / cost_per_unit
			if afford < max_possible:
				max_possible = afford
	
	current_max_craftable = max_possible
	
	if current_max_craftable == 0:
		craft_slider.editable = false
		craft_slider.value = 0
		craft_button.disabled = true
		prediction_label.text = "+0"
	else:
		craft_slider.editable = true
		craft_button.disabled = false
		craft_slider.max_value = current_max_craftable
		
		if craft_slider.value > current_max_craftable:
			craft_slider.value = current_max_craftable

func _on_slider_changed(value):
	var final_amount = value * my_item_data.craft_output_amount
	prediction_label.text = "+%d" % final_amount

func _on_craft_pressed():
	var times_to_craft = int(craft_slider.value)
	
	if times_to_craft <= 0:
		return

	for ingredient in my_item_data.crafting_recipe:
		var cost_per_unit = my_item_data.crafting_recipe[ingredient]
		var total_cost = cost_per_unit * times_to_craft
		ingredient.amount -= total_cost
		
	var total_gain = times_to_craft * my_item_data.craft_output_amount
	my_item_data.amount += total_gain
	
	craft_slider.value = 0
	_on_slider_changed(0)
