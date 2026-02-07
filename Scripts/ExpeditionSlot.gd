extends PanelContainer

@onready var icon_node = $TextureRect # Ajusta la ruta a tus nodos
@onready var amount_node = $Label

func set_item(texture: Texture2D, amount: int):
	icon_node.texture = texture
	amount_node.text = str(amount)
