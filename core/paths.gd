class_name Paths
extends RefCounted
## Constants and static helpers for file paths

const VERSIONS_DIRECTORY: String = "user://versions"
const CACHE_DIRECTORY: String = "user://cache"
const CATALOG_CACHE_FILE: String = CACHE_DIRECTORY + "/catalog.json"


static func get_version_directory_path(version: String) -> String:
	return VERSIONS_DIRECTORY + "/" + version


static func get_version_partial_directory_path(version: String) -> String:
	return get_version_directory_path(version) + ".partial"


static func get_version_metadata_path(version: String) -> String:
	return get_version_directory_path(version) + "/" + "meta.cfg"


static func globalize(path: String) -> String:
	return ProjectSettings.globalize_path(path)
