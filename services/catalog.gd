class_name Catalog
extends RefCounted

## How long it takes for a cached version list to become stale (in seconds)
const STALE_IN_SECONDS: float = 6 * 60 * 60 # 6 hours
## How many releases are fetched from GitHub in one page (max=100)
const PAGE_SIZE: int = 100

var cache: Dictionary[String, Release] ## Cached Dictionary of Godot releases
var updated_at: float = 0.0 ## Unix timestamp of when the cache in memory was updated.


## Loads the remote version list from cache/catalog.json into memory (Catalog.cache).
## Returns an empty string "" if successful or if file doesn't exist. 
## Returns an error message if something went wrong.
func load_cache() -> String:
	var file_path: String = Paths.CATALOG_CACHE_FILE # Path to cache/catalog.json
	if not FileAccess.file_exists(file_path):
		# Missing catalog file
		return ""
	var catalog_file: FileAccess = FileAccess.open(file_path, FileAccess.ModeFlags.READ)
	if catalog_file == null:
		return "Could not open catalog file: " + file_path
	# Read file as text and parse JSON
	var text_content: String = catalog_file.get_as_text()
	var json: JSON = JSON.new() # JSON object for parsing the json file
	var err: Error = json.parse(text_content)
	if err != OK:
		return "Could not parse json from catalog file: " + error_string(err)
	# File should be a dictionary with keys updated_at and releases
	if typeof(json.data) != TYPE_DICTIONARY:
		return ("Catalog file is malformed. Expected: dictionary, got: " 
				+ type_string(typeof(json.data)))
	# File is a dictionary
	var catalog: Dictionary = json.data
	var new_updated_at: float = catalog["updated_at"]
	if new_updated_at == null:
		return "File did not contain an updated at timestamp."
	var releases: Dictionary = catalog["releases"]
	if releases == null:
		return "File did not contain Godot releases."
	self.updated_at = new_updated_at
	self.cache = releases
	return ""


## Checks if the local version list self.cache is stale
## = [const STALE_IN_SECONDS] seconds have elapsed after last refresh.
## Checks the timestamp of the member variable. Do load_cache() first
## if you want to check if cache/catalog.json file is stale.
## Returns true if cache is stale (old), false if cache is fresh.
func is_stale() -> bool:
	# Check how much time has elapsed since last refresh
	var current_time: float = Time.get_unix_time_from_system()
	var time_since_refresh: float = current_time - self.updated_at
	return time_since_refresh > STALE_IN_SECONDS


## Fetches a list of Godot releases from GitHub page by page. If fetch is successful
## replaces [member cache] and cache/catalog.json with the new list.
## If an error happens, keeps the old cached list.
## Returns "" or and error message if something goes wrong.
func refresh() -> String:
	pass


## Returns a list of Godot releases.
## [param include_rc] Include release candidate versions in list.
## [param include_beta] Include beta versions in list.
## [param include_alpha] Include alpha versions in list.
## [param include_dev] Include dev versions in list.
## [param include_stable] Include stable versions in list.
func list(
		include_rc: bool = false,
		include_beta: bool = false,
		include_alpha: bool = false,
		include_dev: bool = false,
		include_stable: bool = true,) -> Array[String]:
	pass


## Returns a Release object containing information about the given version.
## [param tag] Godot version tag like "4.8-stable".
## Returns null if a Release was not found with [param tag].
func find(tag: String) -> Release:
	pass
