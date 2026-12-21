extends RefCounted
## Turns screen gestures into simulation commands. Only the camera projects onto terrain.
const Unit=preload("res://scripts/logic/force.gd")
const State=preload("res://scripts/logic/battle_state.gd")
const Cam=preload("res://scripts/command_camera.gd")
const Proxy=preload("res://scripts/field_unit.gd")
const Mission=preload("res://scripts/logic/mission.gd")
const Formation=preload("res://scripts/logic/formation.gd")
var host:Node3D
var camera:Cam
var b:State
var cursor:=Vector2(-300.,-300.)
var origin:=Vector2.ZERO
const ALT_DRAG:=-2
var pressing:=0
var shift_click:=false
var double_click:=false
var drag_pan:=false
var hover:=0
var targeting:=""
var skill_id:=0
var caster_id:=0
var last_group:=0
var last_group_at:=-999
var drag_on_map:=false
var held_button:=""

func setup(parent:Node3D,sim:State,view:Cam) -> void:
	host=parent
	camera=view
	b=sim

func cancel() -> void:
	targeting=""
	pressing=0
	drag_on_map=false
	held_button=""

func lead() -> Unit:
	var first:Unit
	for id in b.selected_ids:
		var u:=b.get_unit(id)
		if u and u.active():
			if u.hero:
				return u
			if not first:
				first=u
	return first

func hero(index:int) -> void:
	if b.benchmark:
		return
	var u:=b.get_kind(Unit.HEROES[index])
	if u.embarked:
		u=b.get_kind("fireboat" if b.mission.stage==Mission.Stage.APPROACH else "escort2")
	if u.active():
		cancel()
		b.select([u.uid])
		focus(true)

func focus(follow:=false) -> void:
	var u:=lead()
	if not u:
		return
	host.release_shot()
	camera.frame_at(u.pos)
	camera.following=u.uid if follow else 0
	if camera.desired<10.:
		camera.desired=21.
		camera.tilt=maxf(.6,camera.tilt)

func ability(which:int) -> void:
	var u:=lead()
	if not u or not u.hero or which>=Unit.SKILLS[u.kind].size():
		b.note("请先点选拥有此招式的主将。",2.)
		return
	cancel()
	if u.kind=="gongsun" and b.tick>=u.cds[which] and u.channel_end<=b.tick and u.stun_until<=b.tick and u.skill_until<=b.tick:
		skill_id=which
		caster_id=u.uid
		targeting="skill"
	else:
		b.skill(u,which)

func target(p:Vector2,queue:bool,uid:=0,angle:=Vector2.ZERO) -> void:
	if p==Cam.INVALID:
		b.note("请在战场内选择落点。",1.8)
		return
	if targeting=="skill":
		if b.skill(b.get_unit(caster_id),skill_id,p):
			cancel()
		return
	var foe:=b.get_unit(uid)
	if foe and foe.side==1:
		b.command(b.selected_ids,"attack",foe.pos,uid,queue)
	else:
		b.command(b.selected_ids,"engage" if targeting=="engage" else "move",p,0,queue,angle)
	cancel()

func action(key:String) -> void:
	if key=="":
		return
	if key.begins_with("hero"):
		hero(int(key.right(1)))
		return
	if key.begins_with("cancel"):
		b.refund(int(key.right(1)))
		return
	match key:
		"primary":
			cancel()
			host.primary()
		"home":
			cancel()
			host.release_shot()
			camera.following=0
			camera.frame_at(b.mission.spot(b),clampf(camera.desired,22.,52.))
		"q": ability(0)
		"f": ability(1)
		"engage":
			cancel()
			targeting="engage"
		"hold","watch":
			cancel()
			var u:=lead()
			if u:
				b.command(b.selected_ids,key,u.pos)
		"focus": focus(true)
		"form":
			b.formation=(b.formation+1)%Formation.NAMES.size()
			b.note("队形改为%s，下次行军生效。"%Formation.NAMES[b.formation],2.3)
		"guard","warship": b.train(key)
		_: host.action(key)

func _keys(e:InputEventKey) -> void:
	var key:=e.keycode
	if key==KEY_ESCAPE:
		if targeting!="" or pressing:
			cancel()
		elif not host.hud.visible:
			host.hud.show()
		else:
			action("menu")
		return
	if key==KEY_F9:
		action("load")
		return
	if host.menu:
		if key==KEY_ENTER and b.mission.ended():
			action("restart")
		elif key==KEY_SPACE and not b.mission.ended():
			action("menu")
		return
	match key:
		KEY_H: host.hud.visible=not host.hud.visible
		KEY_SPACE: action("pause")
		KEY_F1: action("menu")
		KEY_F5: action("save")
		KEY_M: action("mute")
		KEY_L: action("cinema")
		KEY_P: action("fly")
		KEY_C: focus(true)
		KEY_HOME: action("reset_view")
		KEY_E: action("primary")
		KEY_Q: ability(0)
		KEY_F: ability(1)
		KEY_X: action("hold")
		KEY_R: action("watch")
		KEY_G: action("engage")
		KEY_T: action("form")
		KEY_B: action("guard")
		KEY_N: action("warship")
		KEY_TAB: action("home")
		KEY_0,KEY_1,KEY_2,KEY_3,KEY_4,KEY_5,KEY_6,KEY_7,KEY_8,KEY_9:
			cancel()
			var group:=key-KEY_0
			b.group(group,e.ctrl_pressed)
			var ms:=Time.get_ticks_msec()
			if not e.ctrl_pressed and last_group==group and ms-last_group_at<470:
				focus(true)
			last_group=group
			last_group_at=ms

func pick_unit(p:Vector2,enemy_only:=false) -> int:
	var best:=INF
	var uid:=0
	var pane:Vector2=host.get_viewport().get_visible_rect().size
	var scale_at_1m:=pane.y*.5/tan(deg_to_rad(camera.fov*.5))
	for proxy:Proxy in host.proxies:
		var u:=proxy.unit
		if not proxy.visible or not u.active() or (enemy_only and not u.side):
			continue
		var point:=proxy.position
		if camera.is_position_behind(point):
			continue
		var base:=camera.unproject_position(point)
		var top:=camera.unproject_position(proxy.marker_pos)
		var depth:float=(camera.position-point).dot(camera.global_basis.z)
		var r:=clampf(.56*proxy.base_size*scale_at_1m/maxf(.01,depth),13.,300.)
		var foot:=Geometry2D.get_closest_point_to_segment(p,base,top)
		var diff:=p.distance_to(foot)/r
		if diff>1.:
			continue
		var score:=diff+depth*.003+.173*float(u.building)
		if score<best:
			uid=u.uid
			best=score
	return uid

func rect_select(box:Rect2) -> Array[int]:
	var result:Array[int]=[]
	for proxy:Proxy in host.proxies:
		var u:=proxy.unit
		if not proxy.visible or not b.available(u) or u.building or camera.is_position_behind(proxy.position):
			continue
		if box.has_point(camera.unproject_position(proxy.position.lerp(proxy.marker_pos,.32))):
			result.append(u.uid)
	return result

func _click(p:Vector2) -> void:
	if origin.distance_to(p)>7.:
		b.select(rect_select(Rect2(origin,p-origin).abs()),shift_click)
		return
	var uid:=pick_unit(p)
	var choice:=[uid]
	if uid and double_click:
		var u:=b.get_unit(uid)
		if not u.side:
			choice.clear()
			for id in rect_select(host.get_viewport().get_visible_rect()):
				if b.get_unit(id).kind==u.kind:
					choice.append(id)
	b.select(choice,shift_click)

func map_at(p:Vector2) -> void:
	host.release_shot()
	camera.following=0
	camera.frame_at(host.hud.mini.point_at(p))

func handle(e:InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo:
		_keys(e)
		return
	if not e is InputEventMouse:
		return
	cursor=e.position
	var key:String=host.hud.hit(cursor) if host.hud.visible else ""
	if e is InputEventMouseMotion:
		if pressing==ALT_DRAG and drag_pan:
			host.release_shot()
			camera.pan_drag(e.relative)
		elif drag_on_map:
			map_at(cursor)
		hover=pick_unit(cursor) if key=="" and not host.menu and not pressing else 0
		return
	if not e is InputEventMouseButton:
		return
	var button:int=e.button_index
	if not e.pressed:
		if button==MOUSE_BUTTON_LEFT:
			if drag_on_map:
				drag_on_map=false
			elif held_button!="":
				var saved:=held_button
				held_button=""
				if saved==key:
					action(key)
			elif pressing==button and not host.menu:
				_click(cursor)
		elif button==MOUSE_BUTTON_RIGHT and button==pressing and not host.menu:
			var angle:=Vector2.ZERO
			if origin.distance_to(cursor)>12.:
				var finish:=camera.pick(cursor)
				if finish!=Cam.INVALID:
					angle=finish-camera.pick(origin)
			target(camera.pick(origin),shift_click,pick_unit(origin,true),angle)
		if pressing==button or (button==MOUSE_BUTTON_LEFT and pressing==ALT_DRAG and drag_pan):
			pressing=0
		return
	if button==MOUSE_BUTTON_RIGHT and (targeting!="" or pressing):
		cancel()
		return
	if key!="":
		if key=="map":
			if button==MOUSE_BUTTON_LEFT and targeting=="":
				drag_on_map=true
				map_at(cursor)
			elif button==MOUSE_BUTTON_RIGHT or (button==MOUSE_BUTTON_LEFT and targeting!=""):
				target(host.hud.mini.point_at(cursor),e.shift_pressed)
		elif button==MOUSE_BUTTON_LEFT:
			held_button=key
		return
	if host.menu:
		return
	match button:
		MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN:
			host.release_shot()
			camera.zoom((1. if button==MOUSE_BUTTON_WHEEL_UP else -1.)*maxf(e.factor,.25),cursor)
		MOUSE_BUTTON_LEFT,MOUSE_BUTTON_RIGHT:
			if button==MOUSE_BUTTON_LEFT and targeting!="":
				target(camera.pick(cursor),e.shift_pressed,pick_unit(cursor,true))
				return
			pressing=button
			if button==MOUSE_BUTTON_LEFT and e.alt_pressed:
				pressing=ALT_DRAG
			drag_pan=e.shift_pressed or e.alt_pressed
			double_click=e.double_click
			shift_click=e.shift_pressed
			origin=cursor
