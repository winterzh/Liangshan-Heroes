extends RefCounted
## 只启动本目录原样附带的 2026-12-16 Windows 离线成品。
## 不给二维版传存档、命令行参数或任何游戏逻辑。
const FILES:={
	"LiangshanHeroes.exe":104886784,
	"LiangshanHeroes.pck":1500089844,
	"libgodotsteam.windows.template_release.x86_64.dll":3961344,
	"steam_api64.dll":319128,
	"steam_stats_reader.dll":393728
}

static func start()->bool:
	if not OS.has_feature("windows") or preload("res://scripts/touch_shell.gd").enabled():return false
	var folder:=OS.get_executable_path().get_base_dir().path_join("Windows")
	if OS.has_feature("editor"):
		folder=ProjectSettings.globalize_path("res://../builds/LiangshanHeroes3D/Windows").simplify_path()
	for name in FILES:
		var f:=FileAccess.open(folder.path_join(name),FileAccess.READ)
		if not f or f.get_length()!=FILES[name]:return false
		f.close()
	return OS.create_process(folder.path_join("LiangshanHeroes.exe"),PackedStringArray())>0
