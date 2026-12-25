extends RefCounted
## Physical client area only. Never change the monitor mode, render profile,
## saved scene-height limit, or an arbitrary window size on a migrated save.
const SIZES:=[
	Vector2i(3840,2160),Vector2i(3200,1800),Vector2i(2880,1800),
	Vector2i(2560,1600),Vector2i(2560,1440),Vector2i(2160,1440),
	Vector2i(1920,1200),Vector2i(1920,1080),Vector2i(1600,900),
	Vector2i(1440,810),Vector2i(1280,720),Vector2i(1152,648),Vector2i(960,540)
]

static func clean(value:Variant)->Vector2i:
	if value is Vector2i and value in SIZES:return value
	return Vector2i.ZERO

static func fits(client:Vector2i,area:Rect2i,frame:Vector2i)->bool:
	if clean(client)==Vector2i.ZERO:return false
	var extent:=client+frame.max(Vector2i.ZERO)
	return extent.x<=area.size.x and extent.y<=area.size.y

static func border(win:Window)->Vector2i:
	if win.mode==Window.MODE_WINDOWED:
		return (DisplayServer.window_get_size_with_decorations(win.get_window_id())-win.size).max(Vector2i.ZERO)
	# Fullscreen has no caption. Reserve room for a normal, resizable frame.
	var dpi:=clampf(DisplayServer.screen_get_dpi(win.current_screen)/96.,1.,4.)
	return Vector2i(ceilf(18.*dpi),ceilf(48.*dpi))

static func options(area:Rect2i,frame:Vector2i)->Array[Vector2i]:
	var result:Array[Vector2i]=[]
	for size:Vector2i in SIZES:
		if fits(size,area,frame):
			result.append(size)
			if size.y<=720:break
	return result

# Retina 窗口按物理像素计。首次打开时保留菜单栏和 Dock，不预设全屏或画质。
static func first_mac_size(area:Rect2i,frame:Vector2i,scale:float,initial:Vector2i)->Vector2i:
	if scale<=1. or not area.has_area():return initial
	var limit:=Vector2i((Vector2(area.size)*.9).min(Vector2(initial)*scale))
	for size:Vector2i in SIZES:
		if size.x<=initial.x:break
		if size.x<=limit.x and size.y<=limit.y and fits(size,area,frame):return size
	return initial

static func centered(area:Rect2i,client:Vector2i,frame:Vector2i,offset:Vector2i)->Vector2i:
	return area.position+(area.size-client-frame)/2+offset

static func apply(win:Window,client:Vector2i)->bool:
	var screen:=win.current_screen
	var area:=DisplayServer.screen_get_usable_rect(screen)
	if not fits(client,area,border(win)):return false
	var previous:=win.mode
	var old_size:=win.size
	var old_pos:=win.position
	if previous!=Window.MODE_WINDOWED:win.mode=Window.MODE_WINDOWED
	# Unmaximizing can restore the previous monitor. Put the decorated
	# rectangle on the screen where the player opened the menu.
	if win.current_screen!=screen:win.current_screen=screen
	var frame:=border(win)
	if win.mode!=Window.MODE_WINDOWED or not fits(client,area,frame):
		win.mode=previous
		return false
	if win.size!=client:win.size=client
	var offset:=win.position-DisplayServer.window_get_position_with_decorations(win.get_window_id())
	if win.size!=client:
		if previous==Window.MODE_WINDOWED:
			win.size=old_size
			win.position=old_pos
		else:win.mode=previous
		return false
	win.position=centered(area,win.size,border(win),offset)
	return true
