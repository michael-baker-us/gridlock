extends SceneTree
## Read through the mounted export, independently of the source tree.
func _initialize() -> void:
	var entries := OS.get_cmdline_user_args()
	for entry in entries:
		var fields := entry.split("=", true, 1)
		if fields.size() != 2 or FileAccess.get_sha256("res://" + fields[0]) != fields[1]:
			push_error("Missing or altered notice in export: " + fields[0])
			quit(1)
			return
	print("Verified %d notices inside the exported pack" % entries.size())
	quit(int(entries.is_empty()))
