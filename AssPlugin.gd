@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type(
			"SubStationAlphaDisplay", "Control",
			load("res://addons/ASS_Display/ASSDisplay.gd"),
			load("res://addons/ASS_Display/ASSA.png"))

func _exit_tree() -> void:
	remove_custom_type("SubStationAlphaDisplay")


	
