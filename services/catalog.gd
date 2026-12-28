class_name Catalog
extends RefCounted

## How long it takes for a cached version list to become stale (in seconds)
const STALE_IN_SECONDS: float = 6 * 60 * 60 # 6 hours
## How many releases are fetched from GitHub in one page (max=100)
const PAGE_SIZE: int = 100
## Timeout for API fetch requests (in seconds)
const TIMEOUT: int = 30

var http: Http
var cache: Dictionary[String, Release] ## Cached Dictionary of Godot releases
var updated_at: float = 0.0 ## Unix timestamp of when the cache in memory was updated.
var api_request_headers: PackedStringArray = PackedStringArray(
		["Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2026-03-10"])


## Creates a new Catalog service object.
## [param p_http] Http service for sending HTTP requests.
func _init(p_http: Http) -> void:
	self.http = p_http


## Loads the remote version list from cache/catalog.json into memory (Catalog.cache).
## Returns an empty string "" if successful or if file doesn't exist. 
## Returns an error message if something went wrong.
func load_cache() -> String:
	var variant: Variant # Variable used for checking data types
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
	variant = catalog.get("updated_at", null)
	if variant == null or (typeof(variant) != TYPE_FLOAT and typeof(variant) != TYPE_INT):
		return 'Could not find key "updated_at" with a numeric value from catalog file.'
	var new_updated_at: float = float(variant)
	if new_updated_at == null:
		return "File did not contain an updated at timestamp."
	var releases: Array[Dictionary]
	variant = catalog.get("releases", null)
	if variant == null or typeof(variant) != TYPE_ARRAY:
		return 'Could not find key "releases" with a dictionary value from the catalog file.'
	# Check that values are dictionaries and add only those that are
	for v: Variant in variant:
		if typeof(v) == TYPE_DICTIONARY:
			releases.append(v)
		else:
			return "Local catalog file contains a malformed release entry."
	if releases == null:
		return "File did not contain Godot releases."
	var releases_dict: Dictionary[String, Release]
	for release_d: Dictionary in releases:
		var release: Release = Release.parse_release_dict(release_d)
		if release == null:
			return "Local catalog file contains a malformed release entry."
		releases_dict.set(release.tag, release)
	self.updated_at = new_updated_at
	self.cache = releases_dict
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
	# Fetch first page
	var new_cache: Dictionary[String, Release]
	var err: Error
	# Here next page link is the url for the first page
	var next_page_url: String = ("https://api.github.com/repos/godotengine/godot-builds/releases"
			 + "?per_page={per_page}&page=1".format({ "per_page": PAGE_SIZE}))
	var response: HTTPResponse
	# Fetch all pages of releases and parse Release objects from them
	while true:
		response = await http.fetch(next_page_url, api_request_headers, TIMEOUT)
		if response.error != OK:
			return "Failed to refresh list from GitHub: " + error_string(response.error)
		if (response.result != HTTPRequest.RESULT_SUCCESS 
				or response.response_code != HTTPClient.RESPONSE_OK):
			return ("GitHub API fetch request HTTP Status code: " 
					+ str(response.response_code))
		var json: JSON = JSON.new() # JSON object for parsing the json data from the response
		err = json.parse(response.body.get_string_from_utf8()) # Parse response body
		if err != OK:
			return "Could not parse json from response body: " + error_string(err)
		if typeof(json.data) != TYPE_ARRAY:
			return ("Response body is malformed. Expected: array, got: " 
					+ type_string(typeof(json.data)))
		var release_tag: String
		for release_json: Dictionary in json.data:
			release_tag = release_json["tag_name"]
			var asset: Dictionary = get_godot4_linux_x86_64_asset(release_json)
			if asset == null:
				continue # Skip this release if an asset couldn't be found.
			var release: Release = Release.parse(release_tag, asset)
			if release == null:
				continue # Skip this release if there was a problem with parsing.
			new_cache.set(release.tag, release) # Add this release to new in memory cache.
		next_page_url = get_next_page_url(response.headers)
		if next_page_url.is_empty():
			break # End loop if there is no next page to fetch
	# After fetching all releases, write a new catalog file
	var current_timestamp: float = Time.get_unix_time_from_system()
	var new_catalog_file_content: Dictionary
	new_catalog_file_content.set("updated_at", current_timestamp)
	var releases: Array[Dictionary]
	for rel: Release in new_cache.values():
		var release_dict: Dictionary
		release_dict.set("tag", rel.tag)
		release_dict.set("asset_name", rel.asset_name)
		release_dict.set("download_url", rel.download_url)
		release_dict.set("size", rel.size)
		releases.append(release_dict)
	new_catalog_file_content.set("releases", releases)
	var new_catalog_file_path: String = Paths.globalize(Paths.CATALOG_CACHE_FILE + ".tmp")
	var new_catalog_file: FileAccess = FileAccess.open(new_catalog_file_path, FileAccess.WRITE)
	if new_catalog_file == null:
		return "Could not open a new catalog file: " + new_catalog_file_path
	var new_catalog_as_json_string: String = JSON.stringify(new_catalog_file_content)
	var success: bool = new_catalog_file.store_string(new_catalog_as_json_string)
	if not success:
		return "Could not write to a new catalog file: " + new_catalog_file_path
	new_catalog_file.flush()
	new_catalog_file.close()
	# After file has been written successfully, replace the old catalog file with the new file.
	err = DirAccess.rename_absolute(new_catalog_file_path, Paths.globalize(Paths.CATALOG_CACHE_FILE))
	if err != OK:
		# If renaming failed, use old file.
		if FileAccess.file_exists(new_catalog_file_path):
			DirAccess.remove_absolute(new_catalog_file_path) # Remove new file
		return ("Could not replace file " + Paths.globalize(Paths.CATALOG_CACHE_FILE) 
				+ " with " + new_catalog_file_path)
	# Finally replace the old in memory cache and timestamp with the new ones
	self.cache = new_cache
	self.updated_at = current_timestamp
	return ""


## Returns a list of Godot releases. Currently limited to Godot 4.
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
	# Create an array from the Release objects in cache.
	var releases_arr: Array[Release]
	releases_arr.assign(self.cache.values())
	# Create an array of version status filters to apply
	var included_statuses: Array[ReleaseTag.Status]
	if include_rc:
		included_statuses.append(ReleaseTag.Status.RC)
	if include_beta:
		included_statuses.append(ReleaseTag.Status.BETA)
	if include_alpha:
		included_statuses.append(ReleaseTag.Status.ALPHA)
	if include_dev:
		included_statuses.append(ReleaseTag.Status.DEV)
	if include_stable:
		included_statuses.append(ReleaseTag.Status.STABLE)
	# Filter array to only those releases that match the include flags.
	var filtered_release_tags: Array[ReleaseTag]
	for release: Release in releases_arr:
		var release_tag: ReleaseTag = ReleaseTag.parse(release.tag)
		if release_tag == null:
			continue
		if release_tag.status in included_statuses and release_tag.major == 4:
			filtered_release_tags.append(release_tag)
	# Sort the array in descending order so that the newest is first.
	filtered_release_tags.sort_custom(
			func(a: ReleaseTag, b: ReleaseTag) -> bool: return a.is_less_than(b))
	filtered_release_tags.reverse()
	var release_tag_names: Array[String]
	for tag: ReleaseTag in filtered_release_tags:
		release_tag_names.append(tag.whole_tag)
	# Return array
	return release_tag_names


## Returns a Release object containing information about the given version.
## [param tag] Godot version tag like "4.8-stable".
## Returns null if a Release was not found with [param tag].
func find(tag: String) -> Release:
	var release: Release = cache.get(tag, null)
	return release


## Returns the unix timestamp of when the version list in in-memory cache was updated
func get_updated_at() -> float:
	return self.updated_at


## Returns true if the in memory cache version list is empty
func is_empty() -> bool:
	return cache.is_empty()


## Finds the Link header and returns the link address to the next page.
## Returns empty string "" if next link can't be found.
func get_next_page_url(headers: PackedStringArray) -> String:
	var result: RegExMatch = Assets.next_page_url_regex.search(" ".join(headers))
	if result == null: # No match was found -> no link to next page
		return ""
	var next_link: String = result.get_string() # String <linktonextpage>; rel=\"next\"
	# Get the actual url from the link string
	next_link = next_link.trim_prefix("<")
	next_link = next_link.trim_suffix(">; rel=\"next\"")
	return next_link


## Finds the correct asset from release for Linux x86 64bit.
## [param release] The release data as a dictionary.
## Returns the correct asset as a dictionary or empty dictionary if asset couldn't be found.
func get_godot4_linux_x86_64_asset(release: Dictionary) -> Dictionary:
	var correct_asset: Dictionary
	for asset: Dictionary in release["assets"]:
		var file_regex: RegEx = Assets.godot4_linux_x86_64_zip_regex
		var regex_match: Variant = file_regex.search(asset.name)
		if regex_match == null:
			continue
		else: # If regex match isn't null, this is the correct asset
			correct_asset = asset
			break
	return correct_asset
