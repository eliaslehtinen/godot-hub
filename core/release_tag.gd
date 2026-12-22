class_name ReleaseTag
extends RefCounted
## Class which represents a godot release tag (For example: 4.8-stable).

enum Status {
	UNKNOWN, # 0
	DEV,     # 1
	ALPHA,   # 2
	BETA,    # 3
	RC,      # 4
	STABLE,   # 5
}

static var release_tag_regex: RegEx = RegEx.create_from_string(
		"\\A(?<major>[0-9]+)\\.(?<minor>[0-9]+)(?:\\.(?<patch>[0-9]+)(?:\\.(?<subpatch>[0-9]+))?)?-(?<status>dev|alpha|beta|rc|stable)(?<status_number>[0-9]*)\\z")

var whole_tag: String = "" ## The whole release tag string (For example: "4.8-stable")
var major: int = 0 ## Major version number ("4" in 4.7.2-dev1)
var minor: int = 0 ## Minor version number ("7" in 4.7.2-dev1)
var patch: int = 0 ## Patch number ("2" in 4.7.2-dev1)
var subpatch: int = 0 ## Subpatch number ("3" in 4.7.2.3-dev1)
var status: Status = Status.UNKNOWN ## Release status ("dev" in in 4.7.2-dev1)
var status_number: int = 0 ## Number of release of this status ("1" in 4.7.2-dev1)


## Returns a ReleaseTag object created from the given string.
## Returns null if the parsing fails.
## [param text] String to parse into a ReleaseTag
static func parse(text: String) -> ReleaseTag:
	var tag: ReleaseTag = ReleaseTag.new()
	var result: RegExMatch = release_tag_regex.search(text)
	if result == null:
		# A ReleaseTag couldn't be parsed because text didn't match the regex.
		return null
	# Components: [<text>, <major>, <minor>, <patch>, <subpatch>, <status>, <status_number>]
	var components: PackedStringArray = result.strings
	tag.whole_tag = components[0]
	tag.major = components[1].to_int() if not components[1].is_empty() else 0
	tag.minor = components[2].to_int() if not components[2].is_empty() else 0
	tag.patch = components[3].to_int() if not components[3].is_empty() else 0
	tag.subpatch = components[4].to_int() if not components[4].is_empty() else 0
	match components[5]:
		"stable":
			tag.status = Status.STABLE
		"rc":
			tag.status = Status.RC
		"beta":
			tag.status = Status.BETA
		"alpha":
			tag.status = Status.ALPHA
		"dev":
			tag.status = Status.DEV
		_:
			tag.status = Status.UNKNOWN
	tag.status_number = components[6].to_int() if not components[6].is_empty() else 0
	return tag


## Compares this ReleaseTag object to another ReleaseTag object
## [param other] The other tag to compare this tag to.
## Returns true if this ReleaseTag < other, otherwise false
func is_less_than(other: ReleaseTag) -> bool:
	# Compare major version
	if self.major != other.major:
		return self.major < other.major
	# Compare minor version
	if self.minor != other.minor:
		return self.minor < other.minor
	# Compare patch version
	if self.patch != other.patch:
		return self.patch < other.patch
	# Compare subpatch version
	if self.subpatch != other.subpatch:
		return self.subpatch < other.subpatch
	# Compare status
	if self.status != other.status:
		return self.status < other.status
	# Compare status number
	if self.status_number != other.status_number:
		return self.status_number < other.status_number
	# self == other
	return false


func _to_string() -> String:
	return self.whole_tag
