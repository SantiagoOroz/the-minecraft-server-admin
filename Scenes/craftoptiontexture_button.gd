extends TextureButton

# 1. Drag your specific "Hover-while-ON" image here in the Inspector.
# If you want it to look just like the normal hover, drag the Glow image here too.
@export var texture_hover_on: Texture2D

# We store the original Black & White image here automatically
var texture_pressed_original: Texture2D

func _ready():
	# Save the "B/W" image you set in the inspector so we don't lose it
	texture_pressed_original = texture_pressed
	
	# Connect the mouse signals
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	toggled.connect(_on_toggled)

func _on_mouse_entered():
	# If the button is ON, we show the special Hover-On image
	if button_pressed and texture_hover_on:
		texture_pressed = texture_hover_on

func _on_mouse_exited():
	# If the mouse leaves, we must revert to the standard B/W image
	# regardless of whether the button is on or off
	if texture_pressed_original:
		texture_pressed = texture_pressed_original

func _on_toggled(is_on: bool):
	# This handles the moment you click the button
	if is_on and is_hovered() and texture_hover_on:
		texture_pressed = texture_hover_on
	else:
		texture_pressed = texture_pressed_original
