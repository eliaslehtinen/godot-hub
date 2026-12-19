extends Node


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	pass # Replace with function body.


func launch_godot_binary(version: String, arguments: PackedStringArray) -> int:
	# TODO: Parse string to a file path
	var path_to_binary: String = version
	# Open the selected godot version
	var process_id: int = OS.create_process(path_to_binary, arguments)
	return process_id;
