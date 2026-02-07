extends Button

# Signals that the Main Game listens for
signal action_triggered

# Configuration variables
@export var title_text: String = "ACTION"
@export var subtitle_text: String = ""
@export var cooldown_time: float = 1.0

# Internal variables
var current_time: float = 0.0
var is_cooldown: bool = false

@onready var title_label = $VBoxContainer/TitleLabel
@onready var subtitle_label = $VBoxContainer/SubtitleLabel
@onready var progress_bar = $ProgressBar

func _ready():
	# Set initial text
	title_label.text = title_text
	if subtitle_text:
		subtitle_label.text = subtitle_text
	else:
		subtitle_label.hide()
	
	# Configure bar
	if cooldown_time!=0:
		progress_bar.max_value = cooldown_time
		progress_bar.value = 0
	
	# Connect the button's own "pressed" signal to itself
	pressed.connect(_on_pressed)

func _on_pressed():
	if is_cooldown:
		return # Do nothing if busy
		
	# Start the action!
	is_cooldown = true
	disabled = true # Prevent double clicking
	# We perform the visual countdown
	var tween = create_tween()
	# Animate the bar from 0 to Full over 'cooldown_time' seconds
	tween.tween_property(progress_bar, "value", cooldown_time, cooldown_time)
	
	# Wait for the timer to finish
	await tween.finished
	
	# Action Complete!
	_finish_action()

func _finish_action():
	# Reset everything
	progress_bar.value = 0
	is_cooldown = false
	disabled = false
	
	# Tell the game "Hey, I finished! Give the player their wood!"
	action_triggered.emit()
