extends Node
## Installer downloads and unzips the Godot binary and makes it executable.
## If multiple versions are queued to be installed, they are installed one gy one

var download_progress: float = 0.0 ## The percentage of an ongoing download
var install_queue: PackedStringArray ## A list of versions to be installed


## Downloads and unzips the specified godot version into it's own directory.
## If a download is already ongoing, add the version to the install queue.
## If there are versions in the queue when install is complete,
## take the next version from the queue and install it.
## [param version_tag] Version to be installed. For example: "4.8-stable", "4.7.2-stable"
## Returns true if install was successful and false if there was an error
## or the version could not be found.
func install_version(version_tag: String) -> bool:
	return false
	# Create folder for this version
	# Download the version from GitHub
	# EXTRA: Check the checksum
	# Unzip the file (and remove the unnecessary zip file)
	# Set permissions so the Godot binary is executable


## Downloads the version from Godot's GitHub over HTTP.
## The file is downloaded into a directory user://versions/<version-tag>
## [param version_tag] Version to be downloaded. For example: "4.8-stable", "4.7.2-stable"
func download_version(version_tag: String) -> bool:
	return false
