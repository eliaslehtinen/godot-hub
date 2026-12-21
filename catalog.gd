extends Node
## Catalog fetches information about the list of available Godot versions
## by fetching information from GitHub using the GitHub API.

signal catalog_updated

const CATALOG_UPDATE_INTERVAL: float = 6 * 60 * 60 # 6 hours in seconds
const GODOT_RELEASES_URL: String = "https://api.github.com/repos/godotengine/godot-builds/releases"
const VERSIONS_LIST_FILEPATH: String = LocalVersions.VERSIONS_LIST_FILEPATH
const RESTULTS_PER_PAGE: int = 100

var request_headers: PackedStringArray = PackedStringArray(
		["Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2026-03-10"])
var http_request: HTTPRequest = HTTPRequest.new()
var all_release_tags: PackedStringArray = PackedStringArray()
var stable_release_tags: PackedStringArray = PackedStringArray()
var rc_release_tags: PackedStringArray = PackedStringArray()
var beta_release_tags: PackedStringArray = PackedStringArray()
var dev_release_tags: PackedStringArray = PackedStringArray()
var is_fetching_versions: bool = false
var next_page_url_regex: RegEx = RegEx.create_from_string("<[^<>]+>; rel=\\\"next\\\"")


func _ready() -> void:
	add_child(http_request) # Add the HTTPRequest node as child so it can be used
	http_request.use_threads = true # Enable threads for http request
	http_request.request_completed.connect(_on_http_request_completed)
	catalog_updated.connect(_on_catalog_updated)

	# Load version list from config file
	all_release_tags = LocalVersions.get_all_versions_from_config_file()
	stable_release_tags = PackedStringArray(
			Array(all_release_tags).filter(func(s: String) -> bool: return s.contains("stable")))
	rc_release_tags = PackedStringArray(
			Array(all_release_tags).filter(func(s: String) -> bool: return s.contains("rc")))
	beta_release_tags = PackedStringArray(
			Array(all_release_tags).filter(func(s: String) -> bool: return s.contains("beta")))
	dev_release_tags = PackedStringArray(
			Array(all_release_tags).filter(func(s: String) -> bool: return s.contains("dev")))

	var version_updated_unix_timestamp: float = LocalVersions.get_catalog_last_updated_timestamp()
	var current_unix_time: float = Time.get_unix_time_from_system()
	var time_since_last_update: float = current_unix_time - version_updated_unix_timestamp
	if time_since_last_update >= CATALOG_UPDATE_INTERVAL:
		get_versions() # Update the version list


## Returns a list of Godot versions available for download.
## Currently only Godot 4 is supported
## [param include_rc] Include rc versions in the list
## [param include_beta] Include beta versions in the list
## [param include_dev] Include dev versions in the list
## [param include_stable] Include stable versions in the list
func list_remote_versions(
	include_rc: bool = false,
	include_beta: bool = false,
	include_dev: bool = false,
	include_stable: bool = true,
) -> PackedStringArray:
	var list: Array = Array()
	if include_stable:
		list = stable_release_tags
	if include_rc:
		list.append_array(rc_release_tags)
	if include_beta:
		list.append_array(beta_release_tags)
	if include_dev:
		list.append_array(dev_release_tags)
	# Limit listed versions to Godot 4
	list = list.filter(func(s: String) -> bool: return s.begins_with("4."))
	var packed_list: PackedStringArray = PackedStringArray(list)
	GodotReleaseTag.insertion_sort(packed_list, true)
	return packed_list


func get_versions() -> void:
	if is_fetching_versions:
		return # Don't fetch versions if already
	is_fetching_versions = true
	all_release_tags.clear()
	stable_release_tags.clear()
	rc_release_tags.clear()
	beta_release_tags.clear()
	dev_release_tags.clear()
	# Fetch first page:
	fetch_releases_from_github(get_api_request_url(RESTULTS_PER_PAGE, 1))


func fetch_releases_from_github(url: String) -> void:
	var err: Error = http_request.request(
		url,
		request_headers,
		HTTPClient.METHOD_GET,
	)
	print("HTTP GET: " + url)
	if err != OK:
		printerr("Error: Failed to fetch releases from Godot GitHub repo.")
		print_debug(err)


func _on_http_request_completed(
	result: int,
	response_code: int,
	headers: PackedStringArray,
	body: PackedByteArray,
) -> void:
	# Check if request was successful (response 200 OK)
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		printerr("HTTP Request was not successful. Result: "
				+ str(result)
				+ " Response code: "
				+ str(response_code))
		return
	print("Status code: " + str(response_code))
	# Convert the response body into JSON and save the required data (release tags) to an array
	var json: Variant = JSON.parse_string(body.get_string_from_utf8())
	for release: Dictionary in json:
		var release_tag: String = release.name
		#all_release_tags.append(release_tag)
		if release_tag.ends_with("stable"):
			stable_release_tags.append(release_tag)
		elif release_tag.contains("rc"):
			rc_release_tags.append(release_tag)
		elif release_tag.contains("beta"):
			beta_release_tags.append(release_tag)
		elif release_tag.contains("dev"):
			dev_release_tags.append(release_tag)

	# Fetch the next page if it exists
	var next_page_url: String = get_next_page_url(headers)
	if next_page_url.is_empty():
		# If next url is empty, all versions have been fetched
		catalog_updated.emit()
	else:
		# If not null, fetch the next page
		fetch_releases_from_github(next_page_url)


func _on_catalog_updated() -> void:
	is_fetching_versions = false
	var current_unix_time: float = Time.get_unix_time_from_system()
	LocalVersions.set_catalog_last_updated_timestamp(current_unix_time)
	all_release_tags.append_array(stable_release_tags)
	all_release_tags.append_array(rc_release_tags)
	all_release_tags.append_array(beta_release_tags)
	all_release_tags.append_array(dev_release_tags)
	LocalVersions.all_versions = all_release_tags
	LocalVersions.update_remote_versions_to_file(all_release_tags)
	LocalVersions.set_local_versions_as_installed()
	print("Remote version list updated!")
	GodotReleaseTag.insertion_sort(stable_release_tags, true)
	GodotReleaseTag.insertion_sort(rc_release_tags, true)
	GodotReleaseTag.insertion_sort(beta_release_tags, true)
	GodotReleaseTag.insertion_sort(dev_release_tags, true)
	GodotReleaseTag.insertion_sort(all_release_tags, true)
	#print("Stable versions: \n" + ",\n".join(stable_release_tags))
	#print("RC versions: \n" + ",\n".join(rc_release_tags))
	#print("Beta versions: \n" + ",\n".join(beta_release_tags))
	#print("Dev versions: \n" + ",\n".join(dev_release_tags))
	#print("All versions: \n" + ",\n".join(all_release_tags))


func get_api_request_url(page_size: int, page_number: int) -> String:
	return (GODOT_RELEASES_URL
			+ "?per_page={per_page}&page={page}"
			.format({ "per_page": page_size, "page": page_number }))


## Finds the Link header and returns the link address to the next page.
## Returns empty string "" if next link can't be found.
func get_next_page_url(headers: PackedStringArray) -> String:
	var result: RegExMatch = next_page_url_regex.search(" ".join(headers))
	if result == null: # No match was found -> no link to next page
		return ""
	var next_link: String = result.get_string() # String <linktonextpage>; rel=\"next\"
	# Get the actual url from the link string
	next_link = next_link.trim_prefix("<")
	next_link = next_link.trim_suffix(">; rel=\"next\"")
	return next_link
