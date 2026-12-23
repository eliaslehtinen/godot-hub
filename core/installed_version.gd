class_name InstalledVersion
extends RefCounted

var tag: String = "" ## Version tag string (For example: "4.8-stable")
var binary: String = "" ## Absolute path to the Godot binary
var installed_at: float = 0.0 ## Unix timestamp of when this version was installed


## Creates a new InstalledVersion object.
## [param version_tag] Release tag string of the Godot version (Example: "4.7.2-stable").
## [param binary_path] Absolute path to the Godot binary.
## [param unixtime_installed_at] Unix timestamp of when this version was installed.
func _init(version_tag: String, binary_path: String, unixtime_installed_at: float) -> void:
	self.tag = version_tag
	self.binary = binary_path
	self.installed_at = unixtime_installed_at
