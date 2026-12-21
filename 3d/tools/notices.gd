extends SceneTree

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() != 1:
		quit(2)
		return
	var file := FileAccess.open(args[0],FileAccess.WRITE)
	if not file:
		quit(1)
		return
	file.store_line("Liangshan Heroes 3D · Local prototype")
	file.store_line("Built with Godot " + Engine.get_version_info().string)
	file.store_line(Engine.get_license_text())
	file.store_line("\nGodot components and third-party copyright holders\n")
	for group in Engine.get_copyright_info():
		file.store_line(group.name)
		for part in group.parts:
			file.store_line("  "+", ".join(part.files))
			file.store_line("  "+"\n  ".join(part.copyright))
			file.store_line("  "+part.license)
	var notes := Engine.get_license_info()
	for name in notes:
		file.store_line("\n"+name+"\n")
		file.store_line(notes[name])
	file.close()
	quit(0)
