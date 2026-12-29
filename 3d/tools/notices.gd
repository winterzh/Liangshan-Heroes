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
	file.store_line("\nCharacter and horse motion sources · CC0 1.0 Universal")
	file.store_line("Universal Animation Library 1 & 2, Standard, by Quaternius")
	file.store_line("https://quaternius.com/packs/universalanimationlibrary.html")
	file.store_line("https://quaternius.com/packs/universalanimationlibrary2.html")
	file.store_line("Horse from Ultimate Animated Animal Pack by Quaternius")
	file.store_line("https://quaternius.com/packs/ultimateanimatedanimals.html")
	file.store_line("https://creativecommons.org/publicdomain/zero/1.0/")
	file.store_line("Motion data adapted to the Liangshan Heroes rigs. The CC0 notice covers the source motion packs only.\n")
	file.store_line("Archery · CMU Motion Capture Database (79_86), retargeted from BVH")
	file.store_line("The data used in this project was obtained from mocap.cs.cmu.edu. The database was created with funding from NSF EIA-0196217.")
	file.store_line("BVH conversion by Bruce Hahne, https://github.com/una-dinosauria/cmu-mocap\n")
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
