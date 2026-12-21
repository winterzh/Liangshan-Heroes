extends "res://chronicle/front/touch_dialog.gd"
## A local number pad keeps the focused field visible in landscape. The live
## Range still owns precision, limits and all defense configuration callbacks.
var target: SpinBox
var entry := ""
var initial := true
var display: Label
var result: Label
var precision := 0

func build() -> void:
	precision = clampi(step_decimals(target.step),0,6)
	entry = _format(target.value)
	heading = words("调整数值")
	subheading = str(target.get_meta("touch_title",""))
	button("Back","取消",Rect2(1338,56,172,67),_close)
	display = label("",Rect2(111,212,588,117),59,GOLD,0,HORIZONTAL_ALIGNMENT_CENTER)
	label(_format(target.min_value)+"   —   "+_format(target.max_value),Rect2(111,340,588,54),25,QUIET,2,HORIZONTAL_ALIGNMENT_CENTER)
	button("Minus","− "+_format(target.step),Rect2(123,431,271,94),_step_value.bind(-1),"flat",false,"",null,31)
	button("Plus","+ "+_format(target.step),Rect2(411,431,271,94),_step_value.bind(1),"flat",false,"",null,31)
	result = label("",Rect2(111,565,588,64),26,JADE,2,HORIZONTAL_ALIGNMENT_CENTER)
	for i in 12:
		var key := str(i+1) if i<9 else ("." if i==9 else "0" if i==10 else "退格")
		var area := Rect2(782.+(i%3)*244.,167.+floorf(i/3.)*139.,229.,124.)
		var num := button("Pad"+str(i),key,area,_append.bind(key),"flat",false,"",null,32)
		num.disabled = key=="." and precision==0
	button("Reset","还原",Rect2(105,753,278,77),_reset_entry)
	if target.has_meta("touch_base"):
		button("Baseline","默认",Rect2(404,753,278,77),_baseline)
	button("Apply","确定",Rect2(1125,753,373,77),_accept,"red")
	_update_entry()

func paint() -> void:
	footer_line()
	body.draw_line(Vector2(735,174),Vector2(735,690),Color("b5cebf40"),1.,true)

func _format(value: float) -> String:
	return String.num(value,precision)

func _number() -> float:
	return clampf(snappedf(entry.to_float(),target.step),target.min_value,target.max_value)

func _reset_entry() -> void:
	initial = true
	entry = _format(target.value)
	_update_entry()

func _baseline() -> void:
	initial = true
	entry = _format(float(target.get_meta("touch_base")))
	_update_entry()

func _append(key: String) -> void:
	if key=="退格":
		entry = entry.left(-1) if entry.length()>0 else ""
	elif key==".":
		if initial or entry=="":entry = "0"
		if not entry.contains(".") and precision>0:entry += "."
	else:
		if initial or entry=="0":entry = ""
		if entry.length()<13 and (not entry.contains(".") or entry.get_slice(".",1).length()<precision):
			entry += key
	initial = false
	_update_entry()

func _step_value(direction: int) -> void:
	var value := _number()+direction*target.step
	entry = _format(clampf(value,target.min_value,target.max_value))
	initial = true
	_update_entry()

func _update_entry() -> void:
	display.text = entry if entry!="" else "—"
	var normalized := _number()
	result.text = ("→   "+_format(normalized)) if entry!="" and not is_equal_approx(normalized,entry.to_float()) else ""
	at("Apply").disabled = entry==""
	at("Minus").disabled = normalized<=target.min_value
	at("Plus").disabled = normalized>=target.max_value

func _accept() -> void:
	if not is_instance_valid(target) or not target.editable or entry=="":return
	var value := _number()
	_close()
	target.value = value
