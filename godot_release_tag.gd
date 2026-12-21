extends Node


func insertion_sort(release_tags: PackedStringArray, descending: bool) -> void:
	var n: int = release_tags.size()
	var i: int = 1
	var j: int
	var key: String
	while i < n:
		key = release_tags[i]
		j = i - 1
		i += 1
		while j >= 0 and a_is_less_than_b(key, release_tags[j]):
			release_tags[j + 1] = release_tags[j]
			j -= 1

		release_tags[j + 1] = key
	if descending:
		release_tags.reverse()


## Returns true if a < b. Returns false if a >= b.
func a_is_less_than_b(a: String, b: String) -> int:
	var a_dict: Dictionary = tag_string_to_dict(a)
	var b_dict: Dictionary = tag_string_to_dict(b)
	if a_dict.get("major", 0) != b_dict.get("major", 0):
		return a_dict.get("major", 0) < b_dict.get("major", 0)
	if a_dict.get("minor", 0) != b_dict.get("minor", 0):
		return a_dict.get("minor", 0) < b_dict.get("minor", 0)
	if a_dict.get("patch", 0) != b_dict.get("patch", 0):
		return a_dict.get("patch", 0) < b_dict.get("patch", 0)
	if a_dict.get("subpatch", 0) != b_dict.get("subpatch", 0):
		return a_dict.get("subpatch", 0) < b_dict.get("subpatch", 0)
	if a_dict.get("type", 0) != b_dict.get("type", 0):
		return a_dict.get("type", 0) < b_dict.get("type", 0)
	return a_dict.get("number", 0) < b_dict.get("number", 0)


func tag_string_to_dict(tag: String) -> Dictionary:
	var tag_dict: Dictionary = {}
	var minus_position: int = tag.find("-")
	if minus_position == -1:
		printerr("Could not compare version " + tag + " because it has no release type.")
		return tag_dict
	var tag_type: String = tag.substr(minus_position + 1)
	var tag_version: PackedStringArray = tag.substr(0, minus_position).split(".")
	if tag_type.contains("stable"):
		tag_dict["type"] = 4
	elif tag_type.contains("rc"):
		tag_dict["type"] = 3
	elif tag_type.contains("beta"):
		tag_dict["type"] = 2
	elif tag_type.contains("dev"):
		tag_dict["type"] = 1

	tag_dict["number"] = tag_type.to_int()

	if tag_version.size() > 0:
		tag_dict["major"] = tag_version[0].to_int()
	if tag_version.size() > 1:
		tag_dict["minor"] = tag_version[1].to_int()
	if tag_version.size() > 2:
		tag_dict["patch"] = tag_version[2].to_int()
	if tag_version.size() > 3:
		tag_dict["subpatch"] = tag_version[3].to_int()
	return tag_dict
