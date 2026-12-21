extends Node
## Keeps track of currently installed versions and all available versions
## by reading and editing the config file in [constant VERSIONS_LIST_FILEPATH].

const METADATA_SECTION: String = "Metadata"
const CATALOG_UPDATED_TIMESTAMP_KEY: String = "LastUpdated"
const VERSIONS_SECTION: String = "Versions"
const VERSIONS_DIRECTORY: String = "user://versions"
const VERSIONS_LIST_FILEPATH: String = VERSIONS_DIRECTORY + "/local-versions.cfg"

var version_list_file: ConfigFile = ConfigFile.new()
var all_versions: PackedStringArray = PackedStringArray()
var installed_versions: PackedStringArray = PackedStringArray()


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Connect signals
	Installer.install_completed.connect(_on_install_complete)
	# Check if versions directory exists
	if not DirAccess.dir_exists_absolute(VERSIONS_DIRECTORY):
		# Create the directory if doesn't exists
		DirAccess.make_dir_absolute(VERSIONS_DIRECTORY)
		# Create a config file for keeping a list of downloaded versions
		version_list_file.save(VERSIONS_LIST_FILEPATH)
	elif get_catalog_last_updated_timestamp() > 0.0:
		# If versions directory exists and the catalog has been updated atleast once before,
		# mark currently installed versions as installed.
		all_versions = get_all_versions_from_config_file()
		set_local_versions_as_installed()


func get_all_versions_from_config_file() -> PackedStringArray:
	open_version_list_file()
	var versions: PackedStringArray = version_list_file.get_section_keys(VERSIONS_SECTION)
	return versions


## Removes/Uninstalls the specified version by deleting the directory for that version.
## Marks that version uninstalled in the [member version_list_file] config file.
## [param version] The version tag for the version to be removed. For example: "4.8-latest"
## Returns true if removal was successful and false if there was an error or the version was not
## found installed
func remove_local_version(version: String) -> bool:
	# Find and delete the directory for the specified version
	var version_directory_path: String = VERSIONS_DIRECTORY + "/" + version
	if DirAccess.dir_exists_absolute(version_directory_path):
		if open_version_list_file(): # Returns false if version list file could not be opened
			set_version_installed(version, false) # Set status = not installed for this version
			if save_version_list_file(): # Returns false if the config file could not be saved
				# Finally if the change to config file was successful, move the version directory to
				# trash
				var err: Error = OS.move_to_trash(ProjectSettings.globalize_path(version_directory_path))
				if err != OK:
					printerr("Error while deleting version "
							+ version
							+ ": Could not move version directory ["
							+ version_directory_path
							+ "] to trash.")
					print_debug(err)
					# Because the removal was unsuccessful, try to set the version as installed
					set_version_installed(version, true)
					save_version_list_file()
					return false
				# Remove version from installed versions list
				var version_index: int = installed_versions.find(version)
				installed_versions.remove_at(version_index)
				return true # Version removal was successful so return true
	# Return false if there were any problems with deleting the version
	return false


func _on_install_complete(version: String, successful: bool) -> void:
	if successful:
		installed_versions.append(version)
		open_version_list_file()
		set_version_installed(version, true)
		save_version_list_file()
	else:
		print("Skipping setting version "
				+ version
				+ " as installed because installation was unsuccessful.")


## Returns the timestamp of last catalog update.
## Returns 0 if timestamp doesn't exist or if an error happens.
func get_catalog_last_updated_timestamp() -> float:
	if open_version_list_file(): # Returns false if file could not be opened
		var timestamp: float = version_list_file.get_value(
			METADATA_SECTION,
			CATALOG_UPDATED_TIMESTAMP_KEY,
			0.0
		)
		return timestamp
	return 0.0


func set_catalog_last_updated_timestamp(timestamp: float) -> void:
	if open_version_list_file():
		version_list_file.set_value(
			METADATA_SECTION,
			CATALOG_UPDATED_TIMESTAMP_KEY,
			timestamp
		)
		if save_version_list_file():
			return
		print_debug("New catalog timestamp could not be saved.")


func update_remote_versions_to_file(versions: PackedStringArray) -> void:
	open_version_list_file()
	for version: String in versions:
		# Check if version is already listed in the file. If not, add it as not installed
		if not version_list_file.has_section_key(VERSIONS_SECTION, version):
			version_list_file.set_value(VERSIONS_SECTION, version, false)
	save_version_list_file()
	print("Remote version list updated")


## Refreshes the property [member installed_versions] to contain the same installed versions
## as the [member version_list_file] config file.
func update_installed_versions() -> void:
	open_version_list_file() # Open version list file
	# Get keys from the versions section. (Keys are the version tags)
	all_versions = version_list_file.get_section_keys(VERSIONS_SECTION)
	installed_versions.clear() # Remove existing values from list.
	for version: String in all_versions:
		# Check if version is installed (value is true)
		if version_list_file.get_value(VERSIONS_SECTION, version):
			# Add installed versions to the list
			installed_versions.append(version)


## Iterates through Godot versions currently installed in [constant VERSIONS_DIRECTORY]
## and sets them as installed in the version list (config file).
## Prints a Error level warning if a subdirectory has a name other than a recognized Godot version.
func set_local_versions_as_installed() -> void:
	# Get list of subdirectories.
	# Each version is inside a subdirectory named like the version tag.
	# For example: "user://versions/8.4-stable"
	var subdirectories: PackedStringArray = DirAccess.get_directories_at(VERSIONS_DIRECTORY)
	open_version_list_file() # Open version list file
	installed_versions.clear() # Clear the list of currently installed versions
	for directory_name: String in subdirectories:
		if directory_name in all_versions:
			set_version_installed(directory_name, true) # Set version status as installed
			installed_versions.append(directory_name)
		else:
			printerr("Warning: Subdirectory ["
					+ ProjectSettings.globalize_path(VERSIONS_DIRECTORY)
					+ "/"
					+ directory_name
					+ "] is not a recognized Godot version.")
	save_version_list_file() # Save changes to version list file


## Sets the status (installed/not installed) of a Godot version found in the version list.
## [param version] Version tag, example: "4.8-stable", "4.7.2-stable"
## [param is_installed] Is this version installed locally
func set_version_installed(version: String, is_installed: bool) -> void:
	# Section=VERSION, key=version, value(is installed)=true if version is currently installed
	version_list_file.set_value(VERSIONS_SECTION, version, is_installed)


## Opens the config file containing a list of installed Godot versions.
## Returns true if the operation was successful, false if an error happened
func open_version_list_file() -> bool:
	var err: Error = version_list_file.load(VERSIONS_LIST_FILEPATH)
	if err != OK:
		printerr("Error: Could not open local version list ["
				+ ProjectSettings.globalize_path(VERSIONS_LIST_FILEPATH)
				+ "]. A new config file will be created.")
		print_debug(err)
		return false
	return true


## Saves the list of installed Godot versions to a config file.
## Returns true if the operation was successful, false if an error happened
func save_version_list_file() -> bool:
	var err: Error = version_list_file.save(VERSIONS_LIST_FILEPATH)
	if err != OK:
		printerr("Error: Could not save local version list to file ["
				+ ProjectSettings.globalize_path(VERSIONS_LIST_FILEPATH)
				+ "].")
		print_debug(err)
		return false
	return true
