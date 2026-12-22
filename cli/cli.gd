class_name Cli
extends RefCounted

var commands: Dictionary[String, Dictionary] = {
	"list": {
		"handler": Callable(self, "_list_handler"),
		"usage": "list",
		"description": "List installed Godot versions",
	},
}
#var catalog: Catalog
#var http: Http
#var installer: Installer
#var launcher: Launcher
var version_store: VersionStore


## Creates a new CLI object
## [param p_version_store] Version Store service
## TODO: Add the rest of params
func _init(p_version_store: VersionStore) -> void:
	self.version_store = p_version_store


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
func _list_handler(options: PackedStringArray) -> int:
	if not options.is_empty():
		printerr("Unrecognized option: " + options[0])
		return 2
	var installed_versions: PackedStringArray = version_store.list()
	for version: String in installed_versions:
		print(version)
	return 0
