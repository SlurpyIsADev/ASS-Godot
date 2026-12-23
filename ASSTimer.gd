extends Node
class_name SubStationAlphaTimer

#Using Custom timer because the godot default is EXTREMELY SLOW
var wait_time: float = 1.0
var started = false
var paused = false
var time_left: float = 1.0
signal timeout
# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	time_left = wait_time


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta: float) -> void:
	if started && !paused:
		time_left = time_left - delta
	if time_left <= 0:
		timeout.emit()
		started = false

func start():
	time_left = wait_time
	started = true

func set_paused(ispaused: bool):
	paused = ispaused
