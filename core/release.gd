class_name Release
extends RefCounted
## A class representing a Godot release which can be downloaded and installed.


var tag: String ## Godot release tag string (4.8-stable, 4.7.2-dev1 etc.)
var asset_name: String ## Name of the downloadable asset (zip file containing the Godot version)
var download_url: String ## URL where the asset can be downloaded from.
var size: int ## Size of the download in bytes
