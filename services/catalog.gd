class_name Catalog
extends RefCounted

## How long it takes for a cached version list to become stale (in seconds)
const STALE_IN_SECONDS: float = 6 * 60 * 60 # 6 hours
## How many releases are fetched from GitHub in one page (max=100)
const PAGE_SIZE: int = 100

var cache: Dictionary[String, Release] ## Cached Dictionary of Godot releases
var updated_at: float = 0.0 ## Unix timestamp of when the cache in memory was updated.


## Loads the remote version list from cache/catalog.json into memory (Catalog.cache).
## Returns an empty string "" if successful or an error message if something went wrong.
func load_cache() -> String:
	pass


## Checks if the local version list self.cache is stale
## = [const STALE_IN_SECONDS] seconds have elapsed after last refresh.
## Checks the timestamp of the member variable. Do load_cache() first
## if you want to check if cache/catalog.json file is stale.
## Returns true if cache is stale (old), false if cache is fresh.
func is_stale() -> bool:
	pass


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
## [param tag] Godot version tag like "4.8-stable"
## Returns null if a Release was not found with [param tag].
func find(tag: String) -> Release:
	pass
