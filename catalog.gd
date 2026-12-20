extends Node
## Catalog fetches information about the list of available Godot versions
## by fetching information from GitHub using the GitHub API.

const CATALOG_UPDATE_INTERVAL: float = 6 * 60 * 60 # 6 hours in seconds
const GODOT_RELEASES_URL: String = "https://api.github.com/repos/godotengine/godot-builds/releases"
const VERSIONS_LIST_FILEPATH: String = LocalVersions.VERSIONS_LIST_FILEPATH

var request_headers: PackedStringArray = PackedStringArray(
		["Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2026-03-10"])
var http_request: HTTPRequest = HTTPRequest.new()
var all_release_tags: PackedStringArray = PackedStringArray()
var is_fetching_versions: bool = false
var next_page_url_regex: RegEx = RegEx.create_from_string("<[^<>]+>; rel=\\\"next\\\"")


func _ready() -> void:
	add_child(http_request) # Add the HTTPRequest node as child so it can be used
	http_request.use_threads = true # Enable threads for http request
	http_request.request_completed.connect(_on_http_request_completed)

	var version_updated_unix_timestamp: float = LocalVersions.get_catalog_last_updated_timestamp()
	var current_unix_time: float = Time.get_unix_time_from_system()
	var time_since_last_update = current_unix_time - version_updated_unix_timestamp
	if time_since_last_update >= CATALOG_UPDATE_INTERVAL:
		LocalVersions.all_versions = get_versions() # Update the version list


func get_versions() -> Variant:
	if is_fetching_versions:
		return null # Don't fetch versions if already
	is_fetching_versions = true
	all_release_tags.clear()
	var current_unix_time = Time.get_unix_time_from_system()
	fetch_releases_from_github(1, 1) # TODO: REmove
	return PackedStringArray()


func fetch_releases_from_github(page: int, page_size: int) -> void:
	var err: Error = http_request.request(
		get_api_request_url(page_size, page),
		request_headers,
		HTTPClient.METHOD_GET,
	)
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
	# Convert the response body into JSON and save the required data (release tags) to an array
	var json: Variant = JSON.parse_string(body.get_string_from_utf8())
	for release: Dictionary in json:
		all_release_tags.append(release.name)
	# Fetch the next page if it exists
	var next_page_url = get_next_page_url(headers)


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
	var next_link = result.get_string() # String <linktonextpage>; rel=\"next\"
	# Get the actual url from the link string
	next_link = next_link.trim_prefix("<")
	next_link = next_link.trim_suffix(">; rel=\"next\"")
	print(next_link)
	return next_link
