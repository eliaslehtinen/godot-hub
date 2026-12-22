extends Node

const HELP_TEXT: String = (
		"GodotHub - A Godot (4) version and project manager\n"
		+ "Commands:\n"
		+ "--help, -h                           Print this text.\n"
		+ "run <version> <editor args>          Starts the specified (already installed) Godot version.\n"
		+ "list                                 Lists local installed Godot versions.\n"
		+ "list-remote                          Lists (stable) Godot releases from GitHub.\n"
		+ "list-remote [--rc | --dev | --beta]  Lists releases including rc | dev | beta versions.\n"
		+ "refresh-remote-list                  Re-fetches all Godot releases from GitHub.\n"
		+ "install <version> <version2> ...     Installs the specified Godot version(s).\n"
		+ "remove <version> <version2> ...      Removes the specified local Godot versions.")


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Read command line arguments given in initial command
	var args: PackedStringArray = OS.get_cmdline_user_args()

	if args.size() == 0:
		print(HELP_TEXT)
		get_tree().quit()

	if args.size() > 0 and (args[0] == "--help" or args[0] == "-h"):
		print(HELP_TEXT)
		get_tree().quit()

	if args.size() > 1 and args[0] == "run":
		# Arguments which the user has given for the Godot editor to be launced
		var editor_args: PackedStringArray = PackedStringArray()
		if args.size() > 2:
			editor_args = args.slice(2)
		var pid: int = Launcher.launch_godot_binary(args[1], editor_args)
		if pid == -1:
			print_debug("Godot engine version [" + args[1] + "] failed to start")
		get_tree().quit()

	if args.size() > 0 and args[0] == "list":
		var local_versions: PackedStringArray = LocalVersions.installed_versions
		print("\n".join(local_versions))
		get_tree().quit()

	if args.size() > 0 and args[0] == "list-remote":
		var include_rc: bool = false
		var include_beta: bool = false
		var include_dev: bool = false
		var include_stable: bool = true
		var i: int = 1
		while i < args.size():
			match args[i]:
				"--rc":
					include_rc = true
				"--beta":
					include_beta = true
				"--dev":
					include_dev = true
				"--no-stable":
					include_stable = false
			i += 1
		print("Available versions: ")
		print("\n".join(Catalog.list_remote_versions(
			include_rc,
			include_beta,
			include_dev,
			include_stable
		)))
		get_tree().quit()

	if args.size() > 0 and args[0] == "refresh-remote-list":
		Catalog.get_versions()
		get_tree().quit()

	if args.size() > 1 and args[0] == "install":
		var i: int = 1
		while i < args.size():
			var version_to_install: String = args[i]
			Installer.install_version(version_to_install)
			await Installer.install_completed
			i += 1
		get_tree().quit()

	if args.size() > 1 and args[0] == "remove":
		var i: int = 1
		while i < args.size():
			var version_to_remove: String = args[i]
			LocalVersions.remove_local_version(version_to_remove)
			i += 1
		get_tree().quit()
