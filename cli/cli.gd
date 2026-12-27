class_name Cli
extends RefCounted

var commands: Dictionary[String, Dictionary] = {
	"list": {
		"handler": Callable(self, "_list_handler"),
		"usage": ("list [--remote [--rc] [--beta] [--alpha] [--dev] [--no-stable]]\n"
				+ "--remote       List remote versions (all Godot releases) instead of just installed ones.\n"
				+ "--rc           Include release candidate builds in the remote versions list.\n"
				+ "--beta         Include beta build in the remote versions list.\n"
				+ "--alpha        Include alpha builds in the remote versions list.\n"
				+ "--dev          Include dev builds in the remote versions list.\n"
				+ "--no-stable    Exclude stable releases from the remote versions list."),
		"description": "List installed Godot versions",
	},
	"refresh": {
		"handler": Callable(self, "_refresh_handler"),
		"usage": "refresh",
		"description": ("Force a refresh of the local list of all Godot versions."
				+ " New list is fetched from GitHub."),
	},
	"run": {
		"handler": Callable(self, "_run_handler"),
		"usage": "run <version> [-- <godot args>]",
		"description": "Runs the specified Godot version (with the arguments).",
	},
}
var version_store: VersionStore
var launcher: Launcher
var catalog: Catalog
#var http: Http
#var installer: Installer


## Creates a new CLI object
## [param p_version_store] Version Store service
## [param p_launcher] Launcher service
func _init(p_version_store: VersionStore, p_launcher: Launcher, p_catalog: Catalog) -> void:
	self.version_store = p_version_store
	self.launcher = p_launcher
	self.catalog = p_catalog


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
	return await handler.call(args.slice(1)) # Handlers return exit codes


## Handles the "list" command.
## [param options] All command line arguments after "list"
## Returns an exit code (0=success, 1=failed to execute, 2=incorrect command/options
func _list_handler(args: PackedStringArray) -> int:
	if args.is_empty():
		# List installed versions because --remote not specified
		var installed_versions: Array[String] = version_store.list()
		for version: String in installed_versions:
			print(version)
		return 0
	if args[0] == "--remote":
		var rc: bool = false
		var beta: bool = false
		var alpha: bool = false
		var dev: bool = false
		var stable: bool = true
		var version_list: Array[String]
		# Check rest of arguments
		for option: String in args.slice(1):
			match option:
				"--rc":
					rc = true
				"--beta":
					beta = true
				"--alpha":
					alpha = true
				"--dev":
					dev = true
				"--no-stable":
					stable = false
				_:
					printerr("Unrecognized argument: " + option)
					printerr(get_usage_text("list"))
					return 2
		# Print a list of remote versions:
		if catalog.is_stale():
			# Catalog can be stale because it hasn't been loaded from cache/catalog.json
			catalog.load_cache()
		# If catalog is still stale, it needs refreshing
		if catalog.is_stale():
			var code: int = await refresh_catalog()
			if code != 0: # If a problem happened while refreshing, print stale list and return exit code
				version_list = catalog.list(rc, beta, alpha, dev, stable)
				for version: String in version_list:
					print(version)
				return code
		# Print the version list
		version_list = catalog.list(rc, beta, alpha, dev, stable)
		for version: String in version_list:
			print(version)
		return 0
	else:
		printerr("Unrecognized argument: " + args[0])
		printerr(get_usage_text("list"))
		return 2


## Handles the "run" command.
## [param args] All command line arguments after "run"
## Returns an exit code (0=success, 1=failed to execute, 2=incorrect command/options
func _run_handler(args: PackedStringArray) -> int:
	if args.is_empty():
		printerr("Run requires a version to start")
		printerr(get_usage_text("run"))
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
		printerr(get_usage_text("run"))
		return 2
	# Launch the specified version:
	var error_msg: String = launcher.launch(installed_version, args.slice(2))
	if error_msg != "":
		# If error happens, print error message and return code 1
		printerr("Launch error: " + error_msg)
		return 1
	# If everything is fine, return code 0
	return 0


## Handles the "refresh" command.
## [param args] All command line arguments after "refresh"
## Returns an exit code (0=success, 1=failed to execute, 2=incorrect command/options
func _refresh_handler(args: PackedStringArray) -> int:
	catalog.load_cache()
	if not args.is_empty():
		printerr("Unrecongized argument: " + args[0])
		printerr(get_usage_text("refresh"))
		return 2
	return await refresh_catalog()


## Refreshes the catalog list of Godot versions.
## Prints necessary informative texts and error messages if an error happens.
## Returns an exit code (0=success, 1=failed to execute, 2=incorrect command/options
func refresh_catalog() -> int:
	printerr("Fetching a fresh version list from GitHub. This may take some time...")
	var error_msg: String = await catalog.refresh()
	if not error_msg.is_empty():
		# If an error happened, print the error and use the stale list.
		printerr("An error happened while fetching a new version list: " + error_msg)
		if catalog.is_empty():
			printerr("Could not use a stale version list because no list was found on disk.")
		else:
			printerr("Using a stale version list from cache. (Last updated " + 
					Time.get_datetime_string_from_unix_time(catalog.get_updated_at()) + ")")
		return 1
	printerr("Remote version list refreshed!")
	return 0


## Returns the usage text for the given command 
## or "" if command or usage text not found.
## [param command] Command as string. For example: "list", "run"
func get_usage_text(command: String) -> String:
	var command_dict: Dictionary = commands[command]
	if command_dict == null:
		return ""
	var usage_text: String = command_dict["usage"]
	if usage_text == null:
		return ""
	return "Usage: " + usage_text
	
