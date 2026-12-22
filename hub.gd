extends Node

var catalog: Catalog
var cli: Cli
var version_store: VersionStore
var installer: Installer
var launcher: Launcher


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Create the versions directory and the cache directory if they are missing
	var versions_directory_absolute_path: String = Paths.globalize(Paths.VERSIONS_DIRECTORY)
	var cache_directory_absolute_path: String = Paths.globalize(Paths.CACHE_DIRECTORY)
	create_if_missing(versions_directory_absolute_path)
	create_if_missing(cache_directory_absolute_path)
	# Creates the services the app needs
	catalog = Catalog.new()
	cli = Cli.new()
	version_store = VersionStore.new()
	installer = Installer.new()
	launcher = Launcher.new()


## Checks if the directory exists and if not, creates it.
## [param directory] Absolute path to the directory to check
## Returns "" if operation was successful and Error message if there was a problem.
func create_if_missing(directory: String) -> String:
	# Check if the directory is missing
	if not DirAccess.dir_exists_absolute(directory):
		# If the directory is missing, create it
		var err: Error = DirAccess.make_dir_absolute(directory)
		if err != OK:
			# If error, return error message
			return error_string(err)
	return ""
