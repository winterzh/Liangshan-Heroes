extends "res://chronicle/terrain/atelier.gd"
## 与 Works.temple 的三阶石台、八边攒尖屋顶使用相同的柱位与举折。
## 只在出现第一座五雷坛时建一次，所有分件合并到一个材质面。
const STONE_GREY := Color("948b78")
const SLATE := Color("536864")
const DEEP := Color("394d49")
const BRONZE := Color("977142")

func _course(left:Vector3,right:Vector3) -> void:
	var tangent := (right-left).normalized()
	var normal := (left+right).normalized()
	var slope := (Vector3.UP+normal*.65).normalized()
	# 筒瓦随坡度收分，底边埋入瓦面，末端接在尖顶原有八条角脊下。
	for i in range(1,7):
		var ray := left.lerp(right, float(i)/7.)
		var rows := []
		for section:Array in [[1.571,2.355,.046],[1.522,2.462,.047],[.937,2.734,.033],[.224,3.305,.012]]:
			var origin := ray*float(section[0])+Vector3.UP*float(section[1])
			var row := PackedVector3Array()
			for j in 6:
				var angle := PI*j/5.
				row.append(origin+float(section[2])*(slope*sin(angle)-tangent*cos(angle)))
			rows.append(row)
		grid(rows,SLATE*(.98+.042*cos(i*2.39)),TILE)
		var tip := ray*1.553
		turn(tip,[[2.282,.011],[2.331,.049],[2.356,.039],[2.373,.012]],DEEP,TILE,6)
	# 沿八角形分片铺设瓦缝，不以圆锥体穿过斜屋面。
	for ring:Array in [[1.335,2.549],[1.135,2.642],[.851,2.804],[.612,2.994],[.373,3.182]]:
		var radius:float = ring[0]
		var up := Vector3.UP*float(ring[1])
		beam(left*radius+up,right*radius+up,.021,.031,DEEP,TILE)


func make() -> ArrayMesh:
	for step in 3:
		var r := 1.431-.138*step
		turn(Vector3.UP*(.138*step),[[.068,r-.011],[.093,r+.024],[.119,r+.024],[.138,r-.004]],STONE_GREY,STONE,8)
	for i in 8:
		var angle := TAU*i/8.
		var p := Vector3(sin(angle),0,cos(angle))
		var q := Vector3(sin(angle+PI*.25),0,cos(angle+PI*.25))
		_course(p,q)
		turn(p,[[.628,.073],[.646,.089],[.694,.089],[.704,.074]],BRONZE,METAL,8)
		turn(p,[[1.917,.076],[1.934,.092],[1.965,.092],[1.977,.076]],BRONZE,METAL,8)
		beam(p+Vector3.UP*2.268,q+Vector3.UP*2.268,.111,.12,INDIGO)
		beam(p+Vector3.UP*2.205,q+Vector3.UP*2.205,.116,.019,BRONZE,METAL)
		# 正面留出匾额，另外七根柱子以斜撑接住檐口。
		if i != 0:
			beam(p+Vector3.UP*1.984,p*1.31+Vector3.UP*2.345,.102,.112,ELM)
			beam(p*.914+Vector3.UP*2.294,p*1.408+Vector3.UP*2.294,.126,.086,RED)
	turn(Vector3.ZERO,[[3.377,.107],[3.406,.144],[3.444,.141],[3.457,.111]],BRONZE,METAL,8)
	return finish()
