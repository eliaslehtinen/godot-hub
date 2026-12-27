class_name Assets
extends RefCounted

## Regex matching a Godot 4 build zip file for Linux x86 64
static var godot4_linux_x86_64_zip_regex: RegEx = RegEx.create_from_string("^Godot_v.+_linux\\.x86_64\\.zip$")
## Regex matching a Godot 3 or earlier build zip file for Linux x86 64
static var godot3_linux_x86_64_zip_regex: RegEx = RegEx.create_from_string("^Godot_v.+_x11\\.64\\.zip$")
## Regex matching the link to the next page of releases in the GitHub API
static var next_page_url_regex: RegEx = RegEx.create_from_string("<[^<>]+>; rel=\\\"next\\\"")
