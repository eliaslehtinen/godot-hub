class_name Cli
extends RefCounted

var commands: Dictionary[String, Dictionary] = {
	"list": {
		"handler": Callable(self, "_list_handler"),
		"usage": "list",
		"description": "List installed Godot versions",
	},
	"run": {
		"handler": Callable(self, "_run_handler"),
		"usage": "run <version> [-- <godot args>]",
		"description": "Runs the specified Godot version (with the arguments).",
	},
}
var version_store: VersionStore
var launcher: Launcher
#var catalog: Catalog
#var http: Http
#var installer: Installer


## Creates a new CLI object
## [param p_version_store] Version Store service
## [param p_launcher] Launcher service
func _init(p_version_store: VersionStore, p_launcher: Launcher) -> void:
	self.version_store = p_version_store
	self.launcher = p_launcher


## Async function which loops through user arguments and executes actions.
## [param args] User arguments in an array.
## Returns an exit code
func run(args: PackedStringArray) -> int:
	if args.is_empty():
		# TODO: Print help here
		return 2
	# Find the command
	var command: Variant = commands.get(args[0], null)
	if command == null:
		printerr("Unrecognized command: " + args[0])
		return 2
	var handler: Variant = command.get("handler", null)
	if handler == null:
		# Missing handler for command
		return 1
	# Call handler with all arguments that came after command
	return handler.call(args.slice(1)) # Handlers return exit codes


## Handles the "list" command.
## [param options] All command line arguments after "list"
## Returns an exit code (0=success, 1=failed to execute, 2=incorrect command/options
func _list_handler(args: PackedStringArray) -> int:
	if not args.is_empty():
		printerr("Unrecognized option: " + args[0])
		printerr("Usage: " + commands["list"]["usage"])
		return 2
	var installed_versions: PackedStringArray = version_store.list()
	for version: String in installed_versions:
		print(version)
	return 0


## Handles the "run" command.
## [param args] All command line arguments after "run"
## Returns an exit code (0=success, 1=failed to execute, 2=incorrect command/options
func _run_handler(args: PackedStringArray) -> int:
	if args.is_empty():
		printerr("Run requires a version to start")
		printerr("Usage: " + commands["run"]["usage"])
		return 2
	# Get the version tag from arguments
	var version_tag: String = args[0]
	# Find metadata for that version and print an error if it doesn't exist
	var installed_version: InstalledVersion = version_store.find(version_tag)
	if installed_version == null:
		printerr("Godot version " + version_tag + " not found.\nRun 'godothub list' to see a list of installed versions.")
		return 1
	var arg_count: int = args.size()
	## If there are arguments after the version tag, the first on has to be "--"
	if arg_count > 1 and args[1] != "--":
		printerr("Unrecongized argument: " + args[1])
		printerr("Usage: " + commands["run"]["usage"])
		return 2
	# Launch the specified version:
	var error_msg: String = launcher.launch(installed_version, args.slice(2))
	if error_msg != "":
		# If error happens, print error message and return code 1
		printerr("Launch error: " + error_msg)
		return 1
	# If everything is fine, return code 0
	return 0


## Returns the usage text for the given command 
## or "" if command or usage text not found.
## [param command] Command as string. For example: "list", "run"
func get_usage_text(command: String) -> String:
	var command_dict: Dictionary = commands[command]
	if command_dict == null:
		return ""
	return command_dict["usage"] if command_dict["usage"] != null else ""
