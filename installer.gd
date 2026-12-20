extends Node
## Installer downloads and unzips the Godot binary and makes it executable.
## If multiple versions are queued to be installed, they are installed one gy one

signal install_completed(version_tag: String, successful: bool)

const VERSIONS_DIRECTORY: String = LocalVersions.VERSIONS_DIRECTORY

var download_progress: float = 0.0 ## The percentage of an ongoing download
var currently_installing: bool = false
var install_queue: PackedStringArray ## A list of versions to be installed


func _ready() -> void:
	install_completed.connect(_on_install_completed)


## If there are no other versions in the install queue, start installing this version.
## If currently installing another version, add version to install queue.
func queue_next_install(version_tag: String) -> void:
	# If currently installing, add the version to the queue and stop.
	# Queue will be emptied (installed) one at a time.
	if currently_installing:
		install_queue.append(version_tag)
		return
	# If currently not installing, start installing this version
	install_version(version_tag)


func _on_install_completed(_version_tag: String, _successful: bool) -> void:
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
## [param version_tag] Version to be installed. For example: "4.8-stable", "4.7.2-stable"
## Returns true if install was successful and false if there was an error
## or the version could not be found.
func install_version(version_tag: String) -> void:
	currently_installing = true
	# Create folder for this version
	var version_directory_path: String = VERSIONS_DIRECTORY + "/" + "version_tag"
	var err: Error = DirAccess.make_dir_absolute(version_directory_path)
	if err != OK:
		printerr("Error: Could not create new directory [" + version_directory_path + "].")
		print_debug(err)
		currently_installing = false
		install_completed.emit(version_tag, false)
		return
	# If no error when creating directory for version, continue forward

	# Download the version from GitHub
	# EXTRA: Check the checksum
	# Unzip the file (and remove the unnecessary zip file)
	# Set permissions so the Godot binary is executable
	# Send signal when installation is complete with version tag
	install_completed.emit(version_tag, true)
	return


## Downloads the version from Godot's GitHub over HTTP.
## The file is downloaded into a directory user://versions/<version-tag>
## [param version_tag] Version to be downloaded. For example: "4.8-stable", "4.7.2-stable"
func download_version(version_tag: String) -> bool:
	return false
