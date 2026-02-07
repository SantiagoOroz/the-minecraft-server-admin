extends PanelContainer

signal member_hired(member_data: PartyMemberData)

var my_data: PartyMemberData

# Referencias UI (Usa % Nombres Únicos)
@onready var face_icon = %FaceIcon
@onready var name_label = %NameLabel
@onready var stats_label = %StatsLabel
@onready var equip_container = %EquipContainer
@onready var hire_button = %HireButton
@onready var cost_container = %CostContainer

func setup(data: PartyMemberData):
	my_data = data
	refresh_visuals()

func refresh_visuals():
	# 1. Datos Básicos
	face_icon.texture = my_data.face_icon
	name_label.text = my_data.member_name + " [" + my_data.role_description + "]"
	
	# 2. Resumen de Stats (Solo mostramos lo que tenga > 0)
	var stats_text = ""
	if my_data.dps_bonus > 0: stats_text += "DPS: +%.1f " % my_data.dps_bonus
	if my_data.defense_bonus > 0: stats_text += "DEF: +%.1f " % my_data.defense_bonus
	if my_data.double_loot_chance > 0: stats_text += "LUCK: %.0f%% " % (my_data.double_loot_chance * 100)
	if my_data.death_save_chance > 0: stats_text += "SAVE: %.0f%% " % (my_data.death_save_chance * 100)
	stats_label.text = stats_text
	
	# 3. Iconos de Equipamiento
	for child in equip_container.get_children(): child.queue_free()
	for equip_tex in my_data.equipment_icons:
		var icon = TextureRect.new()
		icon.texture = equip_tex
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(16, 16)
		equip_container.add_child(icon)
	
	# 4. Estado del Botón
	if my_data.is_hired:
		hire_button.text = "HIRED"
		hire_button.disabled = true
		cost_container.visible = false
	else:
		hire_button.text = "HIRE"
		hire_button.disabled = false
		draw_costs()

func draw_costs():
	cost_container.visible = true
	for child in cost_container.get_children(): child.queue_free()
	
	for res in my_data.hire_cost:
		var cost = my_data.hire_cost[res]
		var hbox = HBoxContainer.new()
		cost_container.add_child(hbox)
		
		var icon = TextureRect.new()
		icon.texture = res.icon
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(16,16)
		hbox.add_child(icon)
		
		var lbl = Label.new()
		lbl.text = str(cost)
		if res.amount < cost: lbl.modulate = Color(1, 0.4, 0.4) # Rojo
		hbox.add_child(lbl)

func _on_hire_button_pressed():
	if my_data.is_hired: return
	
	# Verificar Pago
	for res in my_data.hire_cost:
		if res.amount < my_data.hire_cost[res]: return
	
	# Pagar
	for res in my_data.hire_cost:
		res.amount -= my_data.hire_cost[res]
	
	my_data.is_hired = true
	refresh_visuals()
	
	# Avisar al GameUI para que recalcule stats globales
	member_hired.emit(my_data)
