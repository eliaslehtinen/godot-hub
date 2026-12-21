extends Node
## Installer downloads and unzips the Godot binary and makes it executable.
## If multiple versions are queued to be installed, they are installed one gy one

signal install_completed(version_tag: String, successful: bool)

const VERSIONS_DIRECTORY: String = LocalVersions.VERSIONS_DIRECTORY
const GODOT_RELEASE_URL: String = "https://api.github.com/repos/godotengine/godot-builds/releases/tags/"

var download_progress: float = 0.0 ## The percentage of an ongoing download
var currently_installing: bool = false
var install_queue: PackedStringArray ## A list of versions to be installed
var request_headers: PackedStringArray = PackedStringArray(
		["Accept: application/vnd.github+json",
		"X-GitHub-Api-Version: 2026-03-10"])
var http_api_request: HTTPRequest = HTTPRequest.new()
var http_download_request: HTTPRequest = HTTPRequest.new()
var godot4_linux_x86_64_zip_regex: RegEx = RegEx.create_from_string("Godot_v.+_linux\\.x86_64\\.zip")
var godot3_linux_x86_64_zip_regex: RegEx = RegEx.create_from_string("Godot_v.+_x11\\.64\\.zip")
var version_directory_path: String
var version_download_file: String
var version_tag: String


func _ready() -> void:
	install_completed.connect(_on_install_completed)
	add_child(http_api_request) # Add the HTTPRequest node as child so it can be used
	http_api_request.use_threads = true # Enable threads for http request
	http_api_request.request_completed.connect(_on_http_api_request_completed)
	add_child(http_download_request) # Add the HTTPRequest node as child so it can be used
	http_download_request.use_threads = true # Enable threads for http request
	http_download_request.request_completed.connect(_on_http_download_request_completed)


## If there are no other versions in the install queue, start installing this version.
## If currently installing another version, add version to install queue.
func queue_next_install(version: String) -> void:
	# If currently installing, add the version to the queue and stop.
	# Queue will be emptied (installed) one at a time.
	if currently_installing:
		install_queue.append(version)
		return
	# If currently not installing, start installing this version
	install_version(version)


func _on_install_completed(_version_tag: String, _successful: bool) -> void:
	# Reset version_tag member variable
	version_tag = ""
	version_directory_path = ""
	version_download_file = ""
	if not install_queue.is_empty():
		# If there are versions in the queue, start installing the next version
		var next_version: String = install_queue.get(0)
		install_queue.remove_at(0) # Remove version from the queue
		install_version(next_version)
		return
	# If there are no versions in the install queue, stop installing
	currently_installing = false


## Downloads and unzips the specified godot version into it's own directory.
## If a download is already ongoing, add the version to the install queue.
## If there are versions in the queue when install is complete,
## take the next version from the queue and install it.
## [param version] Version to be installed. For example: "4.8-stable", "4.7.2-stable"
## Returns true if install was successful and false if there was an error
## or the version could not be found.
func install_version(version: String) -> void:
	currently_installing = true
	version_tag = version
	# Create folder for this version
	version_directory_path = VERSIONS_DIRECTORY + "/" + version_tag
	if not DirAccess.dir_exists_absolute(version_directory_path):
		var err: Error = DirAccess.make_dir_absolute(version_directory_path)
		if err != OK:
			printerr("Error: Could not create new directory [" + version_directory_path + "].")
			print_debug(err)
			currently_installing = false
			install_completed.emit(version_tag, false)
	download_version()


## Downloads the version from Godot's GitHub over HTTP.
## The file is downloaded into a directory user://versions/<version-tag>/
func download_version() -> void:
	# Fetch release data and find the correct file to download
	var url: String = GODOT_RELEASE_URL + version_tag
	var err: Error = http_api_request.request(
		url,
		request_headers,
		HTTPClient.METHOD_GET,
	)
	print("HTTP GET: " + url)
	if err != OK:
		printerr("Error: Failed to fetch release " + version_tag + " data from Godot GitHub repo.")
		print_debug(err)


func _on_http_api_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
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
	var assets: Array = json.assets
	var download_url: String = ""
	var file_regex: RegEx
	match version_tag[0].to_int():
		4:
			file_regex = godot4_linux_x86_64_zip_regex
		3, 2, 1:
			file_regex = godot3_linux_x86_64_zip_regex

	for asset: Dictionary in assets:
		var regex_match: Variant = file_regex.search(asset.name)
		if regex_match == null:
			continue
		else: # If regex match isn't null, this is the correct asset
			version_download_file = version_directory_path + "/" + asset.name
			download_url = asset.browser_download_url
			break
	if download_url.length() == 0:
		printerr("Linux x86 64 binary could not be found for this version")
		return
	download_zip(download_url, version_download_file)


## Downloads the godot binary zip file from GitHub.
## [param url] URL of the get request to download the file.
## [param file] Path to the local file where the download will be saved.
func download_zip(url: String, file: String) -> void:
	http_download_request.download_file = file
	var err: Error = http_download_request.request(
		url,
		request_headers,
		HTTPClient.METHOD_GET,
	)
	print("HTTP GET: " + url)
	if err != OK:
		printerr("Error: Failed to fetch release "
				+ version_tag
				+ " binary from Godot GitHub repo.")
		print_debug(err)


func _on_http_download_request_completed(
	result: int,
	response_code: int,
	_headers: PackedStringArray,
	_body: PackedByteArray,
) -> void:
	# Check if request was successful (response 200 OK)
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		printerr("HTTP Request was not successful. Result: "
				+ str(result)
				+ " Response code: "
				+ str(response_code))
		return
	print("Status code: " + str(response_code))
	# EXTRA: Check the checksum
	# Unzip the file
	unzip_file(version_directory_path, version_download_file)
	var binary_path: String = version_download_file.trim_suffix(".zip")
	# Remove the unnecessary zip file
	DirAccess.remove_absolute(version_download_file)
	# Set permissions so the Godot binary is executable
	var permissions: int = (FileAccess.get_unix_permissions(binary_path)
			| FileAccess.UNIX_EXECUTE_OWNER
			| FileAccess.UNIX_EXECUTE_GROUP
			| FileAccess.UNIX_EXECUTE_OTHER)
	FileAccess.set_unix_permissions(binary_path, permissions)
	# Send signal when installation is complete with version tag
	install_completed.emit(version_tag, true)


func unzip_file(directory: String, zip_file_path: String) -> void:
	# Extract all files from a ZIP archive, preserving the directories within.
	# This acts like the "Extract all" functionality from most archive managers.
	var reader: ZIPReader = ZIPReader.new()
	reader.open(zip_file_path)
	var root_dir: DirAccess = DirAccess.open(directory)

	var files: PackedStringArray = reader.get_files()
	for file_path: String in files:
		# If the current entry is a directory.
		if file_path.ends_with("/"):
			root_dir.make_dir_recursive(file_path)
			continue
		# Write file contents, creating folders automatically when needed.
		# Not all ZIP archives are strictly ordered, so we need to do this in case
		# the file entry comes before the folder entry.
		root_dir.make_dir_recursive(root_dir.get_current_dir().path_join(file_path).get_base_dir())
		var file: FileAccess = FileAccess.open(
			root_dir.get_current_dir().path_join(file_path),
			FileAccess.WRITE,
		)
		var buffer: PackedByteArray = reader.read_file(file_path)
		file.store_buffer(buffer)
	print("Unzipped " + zip_file_path)
