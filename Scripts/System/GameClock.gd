extends Node
class_name GameClock

# --- CONFIGURACIÓN ---
@export var day_duration_seconds: float = 30.0 # 30 segundos para debug
@export var current_day: int = 1

# --- SEÑALES ---
# Avisamos al resto del juego que cambió el día (para la UI, o eventos futuros)
signal day_changed(new_day: int)
# Opcional: Avisar del progreso del día (para un reloj visual de sol/luna)
signal time_tick(progress_percentage: float) 

# Variable interna
var _time_accumulator: float = 0.0

func _process(delta: float):
	# Acumular tiempo
	_time_accumulator += delta
	
	# Calcular porcentaje (0.0 a 1.0) para relojes visuales
	var progress = _time_accumulator / day_duration_seconds
	time_tick.emit(progress)
	
	# Chequear si pasó el día
	if _time_accumulator >= day_duration_seconds:
		_advance_day()

func _advance_day():
	_time_accumulator -= day_duration_seconds
	current_day += 1
	
	print(">> MORNING! It is now Day ", current_day)
	day_changed.emit(current_day)

# Función útil para guardar partida
func set_data(day: int, time: float):
	current_day = day
	_time_accumulator = time
