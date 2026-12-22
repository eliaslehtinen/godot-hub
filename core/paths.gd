class_name Paths
extends RefCounted
## Constants and static helpers for file paths

const VERSIONS_DIRECTORY: String = "user://versions"
const CACHE_DIRECTORY: String = "user://cache"
const CATALOG_CACHE_FILE: String = CACHE_DIRECTORY + "/catalog.json"


## Returns the filepath to the directory of the given version.
## [param version] Release tag of the version.
static func get_version_directory_path(version: String) -> String:
	return VERSIONS_DIRECTORY + "/" + version


## Returns the filepath to the partial directory (install in progress) of the given version.
## [param version] Release tag of the version.
static func get_version_partial_directory_path(version: String) -> String:
	return get_version_directory_path(version) + ".partial"


## Returns the filepath to the metadata file of the given version.
## [param version] Release tag of the version.
static func get_version_metadata_path(version: String) -> String:
	return get_version_directory_path(version) + "/" + "meta.cfg"


## Converts a godot filepath like "user://..." or "res://..."
## to an absolute native OS file path
## [param path] Relative filepath as a String
## Returns the absolute native OS filepath
static func globalize(path: String) -> String:
	return ProjectSettings.globalize_path(path)
