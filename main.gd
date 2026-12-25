extends Node


# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	# Create cli
	var cli: Cli = Cli.new(Hub.version_store, Hub.launcher, Hub.catalog)
	# If there are user arguments
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if not args.is_empty():
		# Use CLI
		var exit_code: int = await cli.run(args)
		get_tree().quit(exit_code)
		return
	# Or if the display server is in headless mode
	if DisplayServer.get_name() == "headless":
		# Use CLI
		var exit_code: int = await cli.run(args)
		get_tree().quit(exit_code)
		return

	# Otherwise use GUI
	# TODO: Implement
