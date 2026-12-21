extends Node


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Read command line arguments given in initial command
	var args: PackedStringArray = OS.get_cmdline_user_args()

	if args.size() == 0:
		print("Usage: TODO: print help text here")
		return

	if args.size() > 1 and args[0] == "run":
		# Arguments which the user has given for the Godot editor to be launced
		var editor_args: PackedStringArray = PackedStringArray()
		if args.size() > 2:
			editor_args = args.slice(2)
		var pid: int = Launcher.launch_godot_binary(args[1], editor_args)
		if pid == -1:
			print_debug("Godot engine version [" + args[1] + "] failed to start")
		# TODO: Make an option for automatically closing the hub on Godot version start

	if args.size() > 0 and args[0] == "list":
		var local_versions: PackedStringArray = LocalVersions.installed_versions
		print("\n".join(local_versions))

	if args.size() > 0 and args[0] == "list-remote":
		var include_rc: bool = false
		var include_beta: bool = false
		var include_dev: bool = false
		var include_stable: bool = true
		var i: int = 1
		while i < args.size():
			match args[i]:
				"--rc":
					print("Include RC")
					include_rc = true
				"--beta":
					print("Include Beta")
					include_beta = true
				"--dev":
					print("Include dev")
					include_dev = true
				"--no-stable":
					print("Exclude stable")
					include_stable = false
			i += 1
		print("Available versions: ")
		print("\n".join(Catalog.list_remote_versions(
			include_rc,
			include_beta,
			include_dev,
			include_stable
		)))

	if args.size() > 0 and args[0] == "refresh-remote-list":
		Catalog.get_versions()

	if args.size() > 1 and args[0] == "install":
		var i: int = 1
		while i < args.size():
			var version_to_install: String = args[i]
			Installer.queue_next_install(version_to_install)
			i += 1
	if args.size() > 1 and args[0] == "remove":
		var i: int = 1
		while i < args.size():
			var version_to_remove: String = args[i]
			LocalVersions.remove_local_version(version_to_remove)
			i += 1


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
