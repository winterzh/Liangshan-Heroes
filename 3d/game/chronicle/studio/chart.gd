extends Control
## The editable chart and overview share one image. One pixel per logic cell,
## no interpolation. Only the overlay responds to cursor changes.
const Atlas=preload("res://chronicle/studio/atlas.gd")
const Ink=preload("res://ui/ink.gd")
const Disk=preload("res://chronicle/core/ui_theme.gd")
const Canvas=preload("res://chronicle/studio/vellum.gdshader")
const Touch=preload("res://scripts/touch_shell.gd")
const Gestures=preload("res://chronicle/studio/touch_canvas.gd")
const SWATCH:=[
	Color("356879"),Color("8bada3"),Color("638c7a"),Color("8b9c60"),Color("adb876"),
	Color("d5b17a"),Color("517451"),Color("8b6045"),Color("b69457"),Color("785f54"),
	Color("938372"),Color("c2b8a3"),Color("a8a04b"),Color("c6c98c"),Color("a47249")]
const FRIEND:=Color("62ebc4")
const ENEMY:=Color("ff795c")
const BONE:=Color("ffefc2")
const DARK:=Color("102324")
const JASPER:=Color("eec073")
const OUTSIDE:=Vector2i(-999,-999)
signal modified()
signal examined(m:Dictionary)
signal pointed(p:Vector2i)
signal inspect_unit(key:String)
signal sampled(tile:int)
signal viewport_changed()
signal failed(text:String)
var atlas:Atlas
var selected:={}
var hover:=OUTSIDE
var rows:Array
var tool:="select"
var brush:="pen"
var tile:=GameMap.T.GRASS
var radius:=0
var unit_key:="liang_dao"
var camp:="LIANG"
var wave:=0
var prop:="tower"
var scale_px:=64.
var angle:=-1.
var prop_caption:=""
var prop_group:=""
var prop_query:=""
var prop_page:=0
var tr_auto:="自动"
var _decor_ink:=preload("res://chronicle/studio/decor_ink80.gd").new()
var _decor_preview:Dictionary={}
var gate:="E"
var pixels:=14.
var center:=Vector2.ZERO
var lines:=true
var show_names:=true
var barriers:=false
var plane:TextureRect
var plate:ImageTexture
var overlay:Control
var mini:Control
var _mat:ShaderMaterial
var _drag:=""
var _start:=OUTSIDE
var _clicked:={}
var _last:=Vector2.ZERO
var _index:={}
var _stacks:={}
var _ma:=Rect2()
var _first:=true
var touch_pan:=false
var _gesture:Gestures

func _ready()->void:
	if Touch.enabled():_gesture=Gestures.new()
	clip_contents=true
	mouse_filter=Control.MOUSE_FILTER_STOP
	mouse_force_pass_scroll_events=false
	focus_mode=Control.FOCUS_CLICK
	_mat=ShaderMaterial.new()
	_mat.shader=Canvas
	plane=TextureRect.new()
	plane.mouse_filter=Control.MOUSE_FILTER_IGNORE
	plane.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	plane.texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	plane.texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED
	plane.material=_mat
	add_child(plane)
	overlay=Control.new()
	overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(overlay)
	overlay.draw.connect(_over)
	resized.connect(_resize)
	mouse_exited.connect(_leave)
	focus_exited.connect(_input_lost)

func link(map:Control)->void:
	mini=map
	mini.draw.connect(_small)
	mini.gui_input.connect(_mini_click)
	mini.mouse_filter=Control.MOUSE_FILTER_STOP
	mini.mouse_default_cursor_shape=Control.CURSOR_CROSS
	mini.mouse_force_pass_scroll_events=false

func load_map(model:Atlas,view:Dictionary={})->void:
	atlas=model
	rows=[]
	selected=view.get("selected",{})
	hover=OUTSIDE
	_first=view.is_empty()
	if _first:
		fit()
	else:
		lines=view.get("lines",true)
		pixels=view.get("pixels",14.)
		center=view.get("center",Vector2(atlas.shape)*.5)
		show_names=view.get("names",true)
		barriers=view.get("barriers",false)
	refresh()

func export_view()->Dictionary:
	return {"pixels":pixels,"center":center,"selected":selected,"lines":lines,"names":show_names,"barriers":barriers}

func refresh()->void:
	_decor_preview.clear()
	_index.clear()
	_stacks.clear()
	rows=atlas.markers()
	for m in rows:
		var p:Vector2i=m.cell
		if not _stacks.has(p):_stacks[p]=[]
		_stacks[p].append(m)
		if m.kind in ["deploy","reinforce"] and not _index.has(m.key):
			var spec:Dictionary=Defs.UNITS.get(m.key,{}).merged(atlas.cfg.get("units",{}).get(m.key,{}),true)
			var key:String=atlas.cfg.get("sprite_alias",{}).get(m.key,m.key)
			_index[m.key]={"spec":spec,"name":spec.get("name",m.key),"icon":Art.building_texture(key) if spec.get("building",false) else Art.lookup("portraits",key)}
	if not rows.has(selected):selected={}
	_texture()
	update_view()

func _texture()->void:
	var buffer:=PackedByteArray()
	buffer.resize(atlas.grid.size()*4)
	var palette:=PackedInt32Array()
	for i in SWATCH.size():
		var ink:Color=SWATCH[i]
		if barriers and GameMap.INFO[i].solid:ink=ink.lerp(Color("bd4c43"),.72)
		ink.a=float(i+1)/255.
		palette.append(ink.to_abgr32())
	for i in atlas.grid.size():
		buffer.encode_s32(i*4,palette[atlas.grid[i]])
	var pixels_map:=Image.create_from_data(atlas.shape.x,atlas.shape.y,false,Image.FORMAT_RGBA8,buffer)
	if not plate or Vector2i(plate.get_size())!=atlas.shape:
		plate=ImageTexture.create_from_image(pixels_map)
		plane.texture=plate
	else:plate.update(pixels_map)
	# A plain opaque duplicate for the navigation map. Do not show tile codes as alpha.
	if mini:
		pixels_map.convert(Image.FORMAT_RGB8)
		if not mini.has_meta("plate") or Vector2i(mini.get_meta("plate").get_size())!=atlas.shape:
			mini.set_meta("plate",ImageTexture.create_from_image(pixels_map))
		else:mini.get_meta("plate").update(pixels_map)
		mini.queue_redraw()

func _min_px()->float:
	return maxf(2.,minf((size.x-56.)/atlas.shape.x,(size.y-52.)/atlas.shape.y))

func _resize()->void:
	if _gesture and _gesture.active():cancel()
	if atlas:
		if _first:fit()
		else:update_view()

func fit_pixels()->float:
	return minf(72.,floorf(_min_px()*2.)*.5)

func fit()->void:
	center=Vector2(atlas.shape)*.5
	pixels=fit_pixels()
	_first=true
	update_view()

func clamped_pixels(value:float)->float:
	return clampf(value,minf(72.,_min_px()*.82),maxf(_min_px(),82.))

func zoom(factor:float,anchor:Vector2)->void:
	var before:=(anchor-size*.5)/pixels
	pixels=clamped_pixels(pixels*factor)
	center+=before-(anchor-size*.5)/pixels
	_first=false
	update_view()
	_point(anchor)

func update_view()->void:
	if not atlas:return
	var extent:=Vector2(atlas.shape)
	center=center.clamp(Vector2.ZERO,extent)
	for j in 2:
		if _first and extent[j]*pixels<size[j]-12.:center[j]=extent[j]*.5
	plane.position=(size*.5-center*pixels).round()
	plane.size=extent*pixels
	_mat.set_shader_parameter("pixels",pixels)
	_mat.set_shader_parameter("grid_enabled",lines)
	queue_redraw()
	overlay.queue_redraw()
	if mini:mini.queue_redraw()
	viewport_changed.emit()

func _small()->void:
	if not atlas or not mini or not mini.has_meta("plate"):return
	var dim:=Vector2(atlas.shape)
	var k:=minf((mini.size.x-10.)/dim.x,(mini.size.y-10.)/dim.y)
	_ma=Rect2(((mini.size-dim*k)*.5).round(),dim*k)
	mini.draw_rect(Rect2(Vector2.ZERO,mini.size),Color("081d21"))
	mini.draw_texture_rect(mini.get_meta("plate"),_ma,false)
	mini.draw_rect(_ma.grow(.5),Color("6b8579"),false,1.)
	for row in rows:
		if row.kind in ["deploy","reinforce","gate"]:
			var pos:=_ma.position+(Vector2(row.cell)+Vector2(.5,.5))*k
			var tint:Color=JASPER if row.kind=="gate" else (ENEMY if row.faction=="GUAN" else FRIEND)
			mini.draw_circle(pos,2.4,DARK)
			mini.draw_circle(pos,1.55,tint)
	var page:=Rect2(-plane.position/pixels,size/pixels)
	var sight:=Rect2(_ma.position+page.position*k,page.size*k).intersection(_ma)
	mini.draw_rect(sight,Color("fff8d716"))
	mini.draw_rect(sight.grow(1.),Color("071f22ae"),false,2.)
	mini.draw_rect(sight,BONE,false,1.25)

func _mini_click(e:InputEvent)->void:
	if not atlas or not _ma.has_area():return
	if _gesture:
		if e is InputEventMouse and e.device==InputEvent.DEVICE_ID_EMULATION:return
		if e is InputEventScreenTouch or e is InputEventScreenDrag:
			if e is InputEventScreenDrag or (e.pressed and not e.canceled):
				center=(e.position-_ma.position)/_ma.size*Vector2(atlas.shape)
				_first=false
				update_view()
			mini.accept_event()
			return
	if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		zoom(1.17 if e.button_index==MOUSE_BUTTON_WHEEL_UP else 1./1.17,size*.5)
	elif (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT and e.pressed) or (e is InputEventMouseMotion and e.button_mask&MOUSE_BUTTON_MASK_LEFT):
		center=(e.position-_ma.position)/_ma.size*Vector2(atlas.shape)
		_first=false
		update_view()

func world(p:Vector2i)->Vector2:
	return plane.position+Vector2(p)*pixels

func cell(pos:Vector2)->Vector2i:
	return Vector2i(((pos-plane.position)/pixels).floor())

func surface(p:Vector2i)->Dictionary:
	var stack:Array=_stacks.get(p,[])
	if stack.is_empty():return {}
	if tool=="reinforce":
		for marker in stack:
			if marker.kind=="reinforce" and marker.wave==wave:return marker
	return stack.back()

func choose(p:Vector2i,cycle:=false)->void:
	_decor_preview.clear()
	var marker:=surface(p)
	if not marker.is_empty() and cycle and selected.get("cell")==p:
		var pile:Array=_stacks[p]
		var i:=pile.find(selected)
		if i>=0:marker=pile[posmod(i-1,pile.size())]
	selected=marker
	overlay.queue_redraw()
	examined.emit(selected)

func preview_decor(raw:float,yaw:float,caption:="")->bool:
	# 预览仅改变显示，不进入关卡、历史记录或试玩书签。
	if selected.get("kind")!="decor":return false
	if selected.scale==raw and selected.get("angle",-1.)==yaw and selected.get("caption","")==caption:
		if _decor_preview.is_empty():return false
		_decor_preview.clear()
	else:
		_decor_preview={"scale":raw,"angle":yaw,"caption":caption}
	overlay.queue_redraw()
	return not _decor_preview.is_empty()

func _leave()->void:
	if _gesture and _gesture.active():return
	hover=OUTSIDE
	if _drag=="paint":atlas.stroke(OUTSIDE)
	if overlay:overlay.queue_redraw()
	pointed.emit(OUTSIDE)

func _point(pos:Vector2)->void:
	var p:=cell(pos)
	if not atlas.contains(p) or not Rect2(Vector2.ZERO,size).has_point(pos):p=OUTSIDE
	if p==hover:return
	hover=p
	pointed.emit(p)
	overlay.queue_redraw()

func cancel()->bool:
	var was_touch:=_gesture!=null and _gesture.reset()
	return _cancel_drag() or was_touch

func _cancel_drag()->bool:
	if _drag=="":return false
	if _drag=="paint":
		atlas.end_stroke(true)
		_texture()
	_drag=""
	_clicked={}
	overlay.queue_redraw()
	return true

func finish()->void:
	if _gesture:_gesture.reset()
	if _drag=="":return
	if _drag=="paint":
		atlas.end_stroke()
		modified.emit()
	_drag=""
	_clicked={}
	overlay.queue_redraw()

func _input_lost()->void:
	if _gesture and _gesture.active():cancel()
	else:finish()

func _notification(what:int)->void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT:_input_lost()

func _mutation(ok:bool,at:Vector2i=OUTSIDE)->void:
	if not ok:
		failed.emit(atlas.issue)
		return
	refresh()
	if atlas.contains(at):
		selected=surface(at)
		# 部队标记在最上层。仍然要让新放入同格的景物可以马上调整。
		if tool=="decor":
			for item:Dictionary in _stacks.get(at,[]):
				if item.kind=="decor":selected=item
		examined.emit(selected)
	modified.emit()

func _down(sample_tile:bool,inspect:bool)->void:
	var p:=hover
	if p==OUTSIDE:return
	_start=p
	if sample_tile:
		sampled.emit(atlas.terrain(p))
		return
	if tool=="select":
		if inspect and surface(p).get("kind") in ["deploy","reinforce"]:
			inspect_unit.emit(surface(p).key)
			return
		_clicked=selected if selected.get("cell")==p else surface(p)
		_drag="move"
		overlay.queue_redraw()
	elif tool=="terrain":
		match brush:
			"fill":
				atlas.fill(p,tile)
				_mutation(true)
			"rect":_drag="rect"
			_:
				_drag="paint"
				atlas.begin_stroke(tile,radius)
				atlas.stroke(p)
				_texture()
	elif tool=="erase":
		var obj:=surface(p)
		if obj:_mutation(atlas.remove(obj))
		else:
			atlas.rectangle(p,p,atlas.base)
			_mutation(true)
	else:
		var key:=prop if tool=="decor" else (gate if tool=="gate" else unit_key)
		if tool=="decor":_mutation(atlas.place(tool,key,p,camp,wave,scale_px,angle,prop_caption),p)
		else:_mutation(atlas.place(tool,key,p,camp,wave,scale_px),p)

func _up()->void:
	var p:=hover
	var drag:=_drag
	var item:=_clicked
	finish()
	if p==OUTSIDE:return
	if drag=="rect":
		atlas.rectangle(_start,p,tile)
		_mutation(true)
	if drag=="move":
		if p==_start or item.is_empty():
			choose(p,true)
		else:
			var ok:=atlas.move(item,p)
			if ok:
				for marker in atlas.markers():
					if marker.cell==p and marker.kind==item.kind and marker.get("index")==item.get("index") and marker.get("wave")==item.get("wave") and marker.key==item.key:
						selected=marker
						break
			_mutation(ok)

func _gui_input(e:InputEvent)->void:
	if not atlas:return
	if DesktopHost.mac and (e is InputEventMagnifyGesture or e is InputEventPanGesture):
		if _drag=="":
			if e is InputEventMagnifyGesture:zoom(DesktopHost.magnification(e),e.position)
			else:
				center-=DesktopHost.pan_delta(e)/pixels
				update_view()
		accept_event()
		return
	if _gesture and _gesture.route(self,e):
		accept_event()
		return
	if e is InputEventMouseButton:
		_point(e.position)
		accept_event()
		if e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
			if _drag=="":zoom(pow(1.17,maxf(.2,e.factor)*(1. if e.button_index==MOUSE_BUTTON_WHEEL_UP else -1.)),e.position)
		elif e.button_index==MOUSE_BUTTON_RIGHT:
			if e.pressed:
				finish()
				_drag="pan"
				_last=e.position
				mouse_default_cursor_shape=Control.CURSOR_DRAG
			elif _drag=="pan":
				finish()
				mouse_default_cursor_shape=Control.CURSOR_ARROW
		elif e.button_index==MOUSE_BUTTON_LEFT:
			if _drag=="pan":return
			if e.pressed:
				grab_focus()
				_down(e.alt_pressed or (tool=="terrain" and brush=="sample"),e.double_click)
			else:_up()
	elif e is InputEventMouseMotion:
		if _drag=="pan":
			center-=Vector2(e.position-_last)/pixels
			_last=e.position
			_first=false
			update_view()
		_trace(e.position)

func _trace(at:Vector2)->void:
	var old:=hover
	_point(at)
	if _drag=="paint" and old!=hover:
		atlas.stroke(hover)
		_texture()

func _draw()->void:
	var r:=Rect2(Vector2.ZERO,size)
	draw_rect(r,Color("0d2327"))
	for side in [0,1]:
		var extent:=maxf(52.,(size.x-plane.size.x)*.5+56.) if plane else 96.
		Ink.hills(self,Rect2(0. if side==0 else size.x-extent,size.y-extent*1.05,extent,extent),Color("60948423"),Color.TRANSPARENT)
	if not atlas:return
	var page:=Rect2(plane.position,plane.size)
	draw_rect(page.grow(4.),Color("050e12"))
	draw_rect(page.grow(3.),Color("967d54"),false,1.)
	draw_rect(page.grow(1.),Color("dec995"),false,1.)
	for p in [page.position,page.end,Vector2(page.position.x,page.end.y),Vector2(page.end.x,page.position.y)]:
		Ink.diamond(self,p,4.,JASPER)
		Ink.diamond(self,p,2.,DARK)
	var every:=5 if pixels>=9. else 10
	for x in range(0,atlas.shape.x,every):
		var pos:=world(Vector2i(x,0))
		Ink.type_in(self,str(x),Rect2(pos.x+pixels*.5-19.,pos.y-26.,38.,20.),13,Color("a9baab"))
	for y in range(0,atlas.shape.y,every):
		var pos:=world(Vector2i(0,y))
		Ink.type_in(self,str(y),Rect2(pos.x-42.,pos.y+pixels*.5-10.,34.,20.),13,Color("a9baab"))

func _tag(value:String,pos:Vector2,ink:Color,bg:Color=DARK,font_size:=13,cap:=136.)->void:
	var w:=minf(cap,Ink.face(2).get_string_size(value,HORIZONTAL_ALIGNMENT_CENTER,-1,font_size).x+10.)
	var left:=clampf(pos.x-w*.5,1.,size.x-w-2.)
	var box:=Rect2(Vector2(left,pos.y).round(),Vector2(w,font_size+6.))
	overlay.draw_rect(box,bg)
	Ink.type_in(overlay,value,box,font_size,ink)

func _entry(m:Dictionary)->void:
	var p:=world(m.cell)+Vector2.ONE*.5*pixels
	if not Rect2(Vector2.ZERO,size).grow(pixels*3.+45.).has_point(p):return
	var r:=clampf(pixels*.452,3.,24.)
	var focused:bool=m==selected
	var scale_body:=clampf(pixels/15.,.66,1.5)
	match m.kind:
		"deploy","reinforce":
			var detail:Dictionary=_index[m.key]
			var building:bool=detail.spec.get("building",false)
			var hero:bool=detail.spec.get("hero",false)
			var c:Color=FRIEND if m.faction=="LIANG" else ENEMY
			var label:bool=show_names and (hero or building) and pixels>=24.
			if building:
				var half:=GameMap.footprint_half_for(float(detail.spec.get("radius",20.)))
				var box:=Rect2(p-Vector2.ONE*(half+.5)*pixels,Vector2.ONE*(half*2+1)*pixels)
				overlay.draw_rect(box,Color(c,.21))
				overlay.draw_rect(box,Color(DARK,.7),false,2.)
				overlay.draw_rect(box,Color(c,.93),false,1.)
				r*=1.46
			if hero:r*=1.32
			overlay.draw_circle(p+Vector2(1,2),r+1.,Color("0b1926aa"),true,-1,true)
			overlay.draw_circle(p,r+1.,DARK,true,-1,true)
			if (hero or building or pixels>=20.) and detail.icon and r>6.:
				Disk.disk(overlay,detail.icon,Rect2(p-Vector2.ONE*(r-1.),Vector2.ONE*2.*(r-1.)))
			elif building:
				overlay.draw_rect(Rect2(p-Vector2.ONE*r*.65,Vector2.ONE*r*1.3),c)
				overlay.draw_line(p+Vector2(-.68,-.09)*r,p+Vector2(.68,-.09)*r,DARK,1.8)
			else:
				overlay.draw_circle(p,r*.56,c,true,-1,true)
			overlay.draw_arc(p,r,0.,TAU,32,c,1.5*scale_body,true)
			if m.kind=="reinforce":
				overlay.draw_arc(p,r+2.,0.,TAU,32,JASPER,1.2,true)
				if pixels>16.:_tag(str(m.wave+1),p+Vector2(r*.8,-r-9.),DARK,JASPER,12)
			elif hero:
				Ink.diamond(overlay,p+Vector2(0,-r),3.3*scale_body,JASPER)
			if label:_tag(detail.name,p+Vector2(0,r+2.),BONE,Color("0c2224e6"))
		"decor":
			var inspect:bool=focused or (hover==m.cell and tool=="select" and selected.get("cell")!=hover and surface(hover)==m)
			if focused and not _decor_preview.is_empty() and _drag!="move":
				_decor_ink.mark(self,p,m.key,_decor_preview.scale,_decor_preview.angle,true,true,_decor_preview.caption)
			else:
				_decor_ink.mark(self,p,m.key,m.scale,float(m.get("angle",-1.)),inspect,false,m.get("caption",""))
		"gate":
			var top:=p-Vector2(0,18)*scale_body
			overlay.draw_line(p+Vector2(0,3),top,DARK,3.,true)
			overlay.draw_line(p+Vector2(0,3),top,JASPER,1.3,true)
			overlay.draw_colored_polygon(PackedVector2Array([top,top+Vector2(14,4)*scale_body,top+Vector2(0,10)*scale_body]),Color("af392c"))
			if show_names:_tag(m.key,p+Vector2(0,5.),JASPER)
		"camera_start":
			var rect:=Rect2(p-Vector2(r*1.42,r),Vector2(2.84,2.)*r)
			overlay.draw_rect(rect,Color("0f2425ad"))
			overlay.draw_rect(rect,BONE,false,1.6)
			overlay.draw_arc(p,r*.57,0.,TAU,16,BONE,1.5,true)
		"target":
			overlay.draw_arc(p,r,0.,TAU,24,DARK,3.4,true)
			overlay.draw_arc(p,r,0.,TAU,24,ENEMY,1.65,true)
			for v in [Vector2.UP,Vector2.DOWN,Vector2.LEFT,Vector2.RIGHT]:
				overlay.draw_line(p+v*r*.36,p+v*r*1.35,BONE,2.,true)
	if focused:
		var o:=maxf(r+4.,pixels*.54)
		overlay.draw_rect(Rect2(p-Vector2.ONE*o,Vector2.ONE*o*2.),DARK,false,3.)
		overlay.draw_rect(Rect2(p-Vector2.ONE*o,Vector2.ONE*o*2.),BONE,false,1.65)

func _over()->void:
	if not atlas:return
	_decor_ink.begin()
	var focus_decor:bool=selected.get("kind")=="decor"
	for entry in rows:
		if not focus_decor or entry!=selected:_entry(entry)
	# 即使同格还放有单位，刚选中的景物仍显示在最上面。
	if focus_decor:_entry(selected)
	for p in _stacks:
		var stack:Array=_stacks[p]
		if stack.size()<2:continue
		var point:=world(p)+Vector2(pixels*.9,pixels*.15)
		if not Rect2(Vector2.ZERO,size).grow(14.).has_point(point):continue
		Ink.diamond(overlay,point,4.8,DARK)
		Ink.diamond(overlay,point,3.4,JASPER)
	if hover==OUTSIDE or _drag=="pan" or touch_pan or (_gesture and _gesture.navigating()):return
	var a:=hover
	var b:=hover
	var tint:=BONE
	if tool=="terrain":
		if _drag=="rect":
			a=hover.min(_start)
			b=hover.max(_start)
		if brush=="pen":
			a=(a-Vector2i.ONE*radius).max(Vector2i.ZERO)
			b=(b+Vector2i.ONE*radius).min(atlas.shape-Vector2i.ONE)
		tint=SWATCH[tile].lightened(.38)
	elif tool=="erase":tint=ENEMY
	elif tool in ["deploy","reinforce"]:
		var spec:Dictionary=Defs.UNITS.get(unit_key,{}).merged(atlas.cfg.get("units",{}).get(unit_key,{}),true)
		tint=FRIEND if camp=="LIANG" else ENEMY
		if spec.get("building",false):
			var half:=GameMap.footprint_half_for(float(spec.get("radius",20.)))
			a-=Vector2i.ONE*half
			b+=Vector2i.ONE*half
	var area:=Rect2(world(a),Vector2(b-a+Vector2i.ONE)*pixels)
	overlay.draw_rect(area,Color(tint,.26))
	overlay.draw_rect(area,DARK,false,3.)
	overlay.draw_rect(area,tint,false,1.6)
	if tool=="decor" and (not _gesture or _gesture.active()):
		var same:bool=selected.get("kind")=="decor" and selected.get("cell")==hover and selected.get("key")==prop \
			and selected.get("scale")==scale_px and selected.get("angle",-1.)==angle and selected.get("caption","")==prop_caption
		if not same:_decor_ink.mark(self,area.get_center(),prop,scale_px,angle,false,true,prop_caption)
	if _drag=="move" and not _clicked.is_empty() and hover!=_start:
		overlay.draw_dashed_line(world(_start)+Vector2.ONE*pixels*.5,area.get_center(),DARK,3.,5.)
		overlay.draw_dashed_line(world(_start)+Vector2.ONE*pixels*.5,area.get_center(),BONE,1.6,5.)
		if _clicked.kind=="decor":
			_decor_ink.mark(self,area.get_center(),_clicked.key,_clicked.scale,float(_clicked.get("angle",-1.)),false,true,_clicked.get("caption",""))
	if _drag=="rect":
		_tag("%d × %d"%[b.x-a.x+1,b.y-a.y+1],area.get_center()-Vector2(0,10),BONE)
