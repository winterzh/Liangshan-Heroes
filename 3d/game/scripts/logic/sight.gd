extends RefCounted
## One byte per metre, high = currently visible. The simulation never consults the rendered texture.
const Map=preload("res://maps/liangshan.gd")
const Unit=preload("res://scripts/logic/force.gd")
const S:=Map.SIDE
var data:=PackedByteArray()
var version:=0
var reveal:=false
var stamps:={}

func _init() -> void:
	data.resize(S*S)
	data.fill(32)

func update(units:Array[Unit]) -> void:
	version+=1
	if reveal:
		data.fill(255)
		return
	for i in data.size():
		if data[i]==255:
			data[i]=142
	for u in units:
		if u.side!=0 or not u.active():
			continue
		var a:=u.pos/Map.SCALE
		var x:=int(a.x)
		var z:=int(a.y)
		var r:=ceili(u.vision/Map.SCALE)
		if not stamps.has(r):
			var widths:=PackedInt32Array()
			for d in range(r+1):
				widths.append(floori(sqrt(float(r*r-d*d))))
			stamps[r]=widths
		var spans:PackedInt32Array=stamps[r]
		for j in range(maxi(0,z-r),mini(S,z+r+1)):
			var w:=spans[absi(j-z)]
			var last:=j*S+mini(S,x+w+1)
			for k in range(j*S+maxi(0,x-w),last):
				data[k]=255

func value(pos:Vector2) -> int:
	var p:=pos/Map.SCALE
	return data[clampi(int(p.y),0,S-1)*S+clampi(int(p.x),0,S-1)]

func visible(pos:Vector2) -> bool:
	return reveal or value(pos)>220

func known(pos:Vector2) -> bool:
	return reveal or value(pos)>50
