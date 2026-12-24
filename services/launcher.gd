class_name Launcher
extends RefCounted


## Launches the specified Godot version with the given arguments
## or with "--project-manager" if no arguments are given.
## [param version] An InstalledVersion metadata object of the version to launch.
## [param args] Command line arguments to be passed to the Godot binary (optional).
## Returns "" on success or an error message if something went wrong.
func launch(version: InstalledVersion, args: PackedStringArray = PackedStringArray()) -> String:
	var godot_args: PackedStringArray = args if not args.is_empty() else PackedStringArray(["--project-manager"])
	# Get the absolute binary path from the metadata
	var binary_path: String = version.binary
	# Check if the binary exists
	if not FileAccess.file_exists(binary_path):
		return "File " + binary_path + " does not exist."
	# Launch the binary with the given arguments
	var pid: int = OS.create_process(binary_path, godot_args)
	if pid == -1:
		return "Failed to start Godot binary: " + binary_path
	return ""
