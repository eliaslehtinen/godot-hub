extends Node

var godot4_linux_x86_64_regex: RegEx = RegEx.create_from_string("Godot_v.+_linux\\.x86_64")
var godot3_linux_x86_64_regex: RegEx = RegEx.create_from_string("Godot_v.+_x11\\.64")


func launch_godot_binary(version: String, arguments: PackedStringArray) -> int:
	var path_to_folder: String = LocalVersions.VERSIONS_DIRECTORY + "/" + version + "/"
	var path_to_binary: String
	var regex: RegEx
	if version[0].to_int() >= 4:
		regex = godot4_linux_x86_64_regex
	else:
		regex = godot3_linux_x86_64_regex
	var files: PackedStringArray = DirAccess.get_files_at(path_to_folder)
	for file_name: String in files:
		var regex_match: Variant = regex.search(file_name)
		if regex_match == null:
			continue
		else: # If regex match isn't null, this is the correct file
			path_to_binary = path_to_folder + file_name
			break
	# Open the selected godot version
	print("Starting " + path_to_binary)
	var process_id: int = OS.create_process(
		ProjectSettings.globalize_path(path_to_binary),
		arguments,
	)
	return process_id
