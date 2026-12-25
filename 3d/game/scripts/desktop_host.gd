class_name DesktopHost
extends RefCounted
## 读取游戏正在运行的系统。导出机器、CPU 架构、触控板和渲染后端都不决定界面。
enum Platform { OTHER, WINDOWS, MACOS, DESKTOP, MOBILE, WEB }

static func classify(system: String, pc: bool, handheld: bool) -> Platform:
	match system.to_lower():
		"windows": return Platform.WINDOWS
		"macos": return Platform.MACOS
		"android", "ios": return Platform.MOBILE
		"web": return Platform.WEB
	if pc: return Platform.DESKTOP
	if handheld: return Platform.MOBILE
	return Platform.OTHER

static var platform := classify(OS.get_name(), OS.has_feature("pc"), OS.has_feature("mobile"))
static var mac: bool:
	get: return platform == Platform.MACOS
static var windows: bool:
	get: return platform == Platform.WINDOWS
static var supported: bool:
	get: return platform == Platform.WINDOWS or platform == Platform.MACOS or platform == Platform.DESKTOP
static var mobile: bool:
	get: return platform == Platform.MOBILE

static func has_display() -> bool:
	return supported and DisplayServer.get_name() != "headless"

static func supports_frame_pacing() -> bool:
	return windows and DisplayServer.get_name() == "Windows"

static func shortcut(event: InputEventWithModifiers) -> bool:
	return event.ctrl_pressed or (mac and event.meta_pressed)

# 只更改界面上支持 Command 的组合键。Ctrl+Tab 仍用于游戏内切页，Cmd+Tab 留给系统。
static func hint(value: String) -> String:
	if not mac or not value.contains("Ctrl"):return value
	return value.replace("Ctrl+", "Cmd+").replace("Ctrl + ", "Cmd + ") \
		.replace("Cmd+Tab", "Ctrl+Tab").replace("Cmd + Tab", "Ctrl + Tab").replace("Cmd+%s", "Ctrl+%s")

static func magnification(event: InputEventMagnifyGesture) -> float:
	var factor := event.factor
	return clampf(factor, .5, 2.) if is_finite(factor) and factor > 0. else 1.

# Godot 4.6.3 将 macOS 精细滚动按 0.03 缩放并取反。转换为桌面镜头与画布使用的拖动量。
static func pan_delta(event: InputEventPanGesture) -> Vector2:
	return (-event.delta / .03).limit_length(180.) if event.delta.is_finite() else Vector2.ZERO
