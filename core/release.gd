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
	var variant: Variant
	variant = asset.get("name", null)
	if variant == null or typeof(variant) != TYPE_STRING:
		return null
	var asset_file_name: String = variant
	variant = asset.get("browser_download_url", null)
	if variant == null or typeof(variant) != TYPE_STRING:
		return null
	var asset_download_url: String = variant
	variant = asset.get("size", null)
	# Check if size is numeric
	if variant == null or (typeof(variant) != TYPE_INT and typeof(variant) != TYPE_FLOAT):
		return null
	variant = float(variant)
	# Check that size is positive and a whole number
	if variant < 0.0 or variant != floor(variant):
		return null
	var asset_size: int = int(variant)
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
	var variant: Variant
	variant = dict.get("tag", null)
	if variant == null or typeof(variant) != TYPE_STRING:
		return null
	var d_tag: String = variant
	# Check if tag is valid:
	if ReleaseTag.parse(d_tag) == null:
		return null
	variant = dict.get("asset_name", null)
	if variant == null or typeof(variant) != TYPE_STRING:
		return null
	var d_asset_name: String = variant
	variant = dict.get("download_url", null)
	if variant == null or typeof(variant) != TYPE_STRING:
		return null
	var d_download_url: String = variant
	variant = dict.get("size", null)
	# Check that size is numeric
	if variant == null or (typeof(variant) != TYPE_FLOAT and typeof(variant) != TYPE_INT):
		return null
	var size_float: float = float(variant)
	# Check that size is not negative and is a whole number
	if size_float < 0.0 or size_float != floor(size_float):
		return null
	var d_size: int = int(size_float)
	release.tag = d_tag
	release.asset_name = d_asset_name
	release.download_url = d_download_url
	release.size = d_size
	return release
