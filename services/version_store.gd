class_name VersionStore
extends RefCounted

const METADATA_SECTION: String = "version"
const TAG_KEY: String = "tag"
const BINARY_KEY: String = "binary"
const TIMESTAMP_KEY: String = "installed_at"
const METADATA_FILE_NAME: String = "meta.cfg"


## Lists installed versions, newest first.
## A version is installed if its folder contains a valid metadata file meta.cfg.
## Returns a PackedStringArray containing a list of version tag strings.
func list() -> Array[String]:
	var installed_versions: Array[ReleaseTag]
	var installed_versions_str: Array[String]
	# Open the versions directory
	var versions_dir: DirAccess = DirAccess.open(Paths.VERSIONS_DIRECTORY)
	if versions_dir == null:
		# If versions directory couldn't be opened, return an empty array
		return installed_versions_str
	# Get a list of all directories inside it
	var versions: PackedStringArray = versions_dir.get_directories()
	# Loop over all directory names and add those that are installed to a list
	for v: String in versions:
		if (not v.ends_with(".partial")) and is_installed(v):
			var tag: ReleaseTag = ReleaseTag.parse(v)
			if tag != null:
				installed_versions.append(tag)
	# Sort the list in ascending order
	installed_versions.sort_custom(
			func(a: ReleaseTag, b: ReleaseTag) -> bool: return a.is_less_than(b))
	# Reverse the list to get the newest version first
	installed_versions.reverse()
	# Convert the ReleaseTag objects to just strings and return the array
	installed_versions_str.assign(installed_versions.map(
			func(tag: ReleaseTag) -> String: return tag.to_string()
	))
	return installed_versions_str


## Finds the metadata for this installed version.
## [param tag] Release tag of the version.
## Returns IntalledVersion object with the metadata.
## Returns null if the version isn't installed.
func find(tag: String) -> InstalledVersion:
	# Load metadata file
	if ReleaseTag.parse(tag) == null:
		# Tag is not a valid Godot release tag
		return null
	var version_directory_path: String = Paths.get_version_directory_path(tag)
	var metadata_path: String = version_directory_path + "/" + METADATA_FILE_NAME
	var metadata_file: ConfigFile = ConfigFile.new()
	var err: Error = metadata_file.load(metadata_path)
	if err != OK:
		return null
	# Read metadata from file
	var meta_tag: String = metadata_file.get_value(METADATA_SECTION, TAG_KEY, "")
	var meta_binary: String = metadata_file.get_value(METADATA_SECTION, BINARY_KEY, "")
	var meta_installed: Variant = metadata_file.get_value(METADATA_SECTION, TIMESTAMP_KEY, null)
	# Check if all values are valid:
	if (meta_tag.is_empty()
			or meta_binary.is_empty()
			or not is_relative_path(meta_binary)
			or meta_installed == null
			or meta_tag != tag # Metadata tag matches version tag
			or (typeof(meta_installed) != TYPE_FLOAT and typeof(meta_installed) != TYPE_INT)): # Timestamp is numeric
		return null
	var absolute_binary_path: String = Paths.globalize(version_directory_path + "/" + meta_binary)
	# Return an InstalledVersion object containing the metadata
	return InstalledVersion.new(
		meta_tag,
		absolute_binary_path, # Absolute path to file
		float(meta_installed),
	)


## [param tag] The release tag of the version we want to check.
## Returns true if the version is installed currently and false if not.
func is_installed(tag: String) -> bool:
	return find(tag) != null


## Writes the metadata for an installed Godot version.
## [param folder] Path to the folder where the version is installed.
## [param tag] Release tag of the installed version.
## [param binary] Name of the Godot binary file.
## Returns an error message id there was a problem or "" if operation was successful.
func write_metadata(folder: String, tag: String, binary: String) -> String:
	# Create the metadata file
	var metadata: ConfigFile = ConfigFile.new()
	# Write metadata to the file
	var current_unixtime: float = Time.get_unix_time_from_system()
	metadata.set_value(METADATA_SECTION, TAG_KEY, tag) # Set the tag
	metadata.set_value(METADATA_SECTION, BINARY_KEY, binary) # Set the binary path
	metadata.set_value(METADATA_SECTION, TIMESTAMP_KEY, current_unixtime) # Set unix timestamp
	# Save the file
	var metadata_file_path: String = folder + "/" + METADATA_FILE_NAME
	var err: Error = metadata.save(Paths.globalize(metadata_file_path))
	if err != OK:
		return error_string(err)
	return ""


## Moves the version folder to trash.
## Effectively removes that version from the system.
## [param tag] Release tag of the version to be removed.
## "" if operation was successful and the error message if operation failed
func remove(tag: String) -> String:
	# Find and delete the directory for the specified version
	var version_directory_path: String = Paths.globalize(Paths.get_version_directory_path(tag))
	# Move the version directory to trash
	var err: Error = OS.move_to_trash(version_directory_path)
	if err != OK:
		return error_string(err)
	return ""


## Checks if [param path] is a relative path that does not traverse upwards with ".."
## Returns true if path does not escape it's folder with "../,
## is not a godot URI like user:// or res://
## and is not an absolute path.
## Else returns false.
func is_relative_path(path: String) -> bool:
	if path.is_empty():
		return false
	if path.is_absolute_path() or path.contains("://"):
		return false
	var normalized_path: String = path.simplify_path()
	if (normalized_path == "."
			or normalized_path == ".."
			or normalized_path.begins_with("../")):
		return false
	return true
