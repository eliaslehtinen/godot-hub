class_name Release
extends RefCounted
## A class representing a Godot release which can be downloaded and installed.


var tag: String ## Godot release tag string (4.8-stable, 4.7.2-dev1 etc.)
var asset_name: String ## Name of the downloadable asset (zip file containing the Godot version)
var download_url: String ## URL where the asset can be downloaded from.
var size: int ## Size of the download in bytes


## Parses a GitHub release asset dictionary into a Release object.
## [param tag_name] Tag name of the release (for example "4.8-stable")
## [param asset] Asset as it is returned from the GitHub API.
## Returns a Release object or null if parsing fails.
static func parse(tag_name: String, asset: Dictionary) -> Release:
	if tag_name.is_empty():
		return null
	# Check if tag is valid:
	if ReleaseTag.parse(tag_name) == null:
		return null
	if asset.is_empty():
		return null
	# Get asset_name, download_url and size from the asset and check that they exist
	var asset_file_name: String = asset["name"]
	if asset_file_name == null:
		return null
	var asset_download_url: String = asset["browser_download_url"]
	if asset_download_url == null:
		return null
	var asset_size: int = asset["size"]
	if asset_size == null:
		return null
	var release: Release = Release.new()
	release.tag = tag_name
	release.asset_name = asset_file_name
	release.download_url = asset_download_url
	release.size = asset_size
	return release


## Creates and returns a Release object from a Dictionary which contains
## tag, asset_name, download_url and size.
## Returns null if parsing fails.
static func parse_release_dict(dict: Dictionary) -> Release:
	var release: Release = Release.new()
	var d_tag: String = dict["tag"]
	if d_tag == null:
		return null
	# Check if tag is valid:
	if ReleaseTag.parse(d_tag) == null:
		return null
	var d_asset_name: String = dict["asset_name"]
	if d_asset_name == null:
		return null
	var d_download_url: String = dict["download_url"]
	if d_download_url == null:
		return null
	var d_size: int = int(dict["size"])
	if d_size == null:
		return null
	release.tag = d_tag
	release.asset_name = d_asset_name
	release.download_url = d_download_url
	release.size = d_size
	return release
