@tool
extends EditorPlugin

func _enter_tree() -> void:
	add_custom_type(
			"ASS", "Control",
			load("res://addons/ASS-Godot/ASSDisplay.gd"),
			load("res://addons/ASS-Godot/ASSA.png"))

func _exit_tree() -> void:
	remove_custom_type("ASS")


	
