extends RefCounted
## 一招两种走向共用原招图，在扣印里分辨具体机制。选卡、查阅、常驻符印用同一图形。
const WEB:=1
const BURST:=2
const VOLLEY:=3
const REWIND:=4
const LOTUS:=5
const LINK:=6
const BELL:=7
const THUNDER:=8
const SHIELD:=9
const CROSS:=10
const FIELD:=11
const WINDS:=12
const MARKS:={
	"天罗地网":WEB,"红绫断魂":BURST,"凌空连珠":VOLLEY,"惊弦":REWIND,
	"雪下伏枪":FIELD,"拨箭还弓":SHIELD,"声东击西":CROSS,"回营护阵":REWIND,
	"回身伏雨":FIELD,"封弓钉足":CROSS,"断弦续雁":LINK,"一线穿云":VOLLEY,
	"空谷三响":BELL,"声振两山":BELL,"步步生莲":LOTUS,"猛虎回头":REWIND,
	"翻云覆雨":WINDS,"冰雷合璧":THUNDER,"万兽回山":REWIND,"游龙吐焰":BURST,
	"群虎围猎":WEB,"醉步穿林":WINDS,"回身双刀":REWIND,"借力还刀":SHIELD,
	"弃斧封路":FIELD,"开山回斧":REWIND,"双鬼拍门":LINK,"血债血偿":CROSS,
	"收网擒兵":WEB,"绊马红绫":LINK,"双刀掠阵":LOTUS,"连环换将":REWIND,
	"踏雷归阵":THUNDER,"引雷成堑":FIELD,"两极相引":LINK,"霹雳披挂":SHIELD,
	"烽火连营":FIELD,"移营换寨":WINDS,"军前赐酒":LOTUS,"令旗齐射":VOLLEY,
	"隔岸迷津":LINK,"空城诱敌":FIELD,"草船借箭":SHIELD,"请君入瓮":WEB,
	"牵丝飞刃":LINK,"伏雷听令":THUNDER,"藏锋待发":BURST,"踏浪斩":WINDS,
	"碧玉生涡":LOTUS,"破围酒":SHIELD
}
const DYES:=[Color.BLACK,Color("145d54"),Color("ae331c"),Color("1f504c"),Color("883f1a"),
	Color("217058"),Color("963238"),Color("a94c1e"),Color("375490"),Color("305769"),
	Color("913e23"),Color("514878"),Color("226470")]

static func style(title:String)->int:
	return MARKS.get(title.get_slice("·",1).strip_edges() if title.contains("·") else title,0)

static func draw(c:Control,id:int,p:Vector2,r:float)->void:
	if id==0:return
	var edge:=Color("efc783")
	var ivory:=Color("fff1c5")
	var w:=maxf(1.32,r*.137)
	c.draw_circle(p,r+maxf(1.,r*.12),Color("281b16c9"),true,-1.,true)
	c.draw_circle(p,r,DYES[id],true,-1.,true)
	c.draw_arc(p,r,.0,TAU,36,edge,w*.77,true)
	match id:
		WEB:
			var root:=p+Vector2.DOWN*(r*.46)
			for i in [-1,0,1]:
				var to:=p+Vector2(i*.52,-.507+abs(i)*.318)*r
				c.draw_line(root,to,ivory,w,true)
				c.draw_circle(to,r*.151,ivory,true,-1.,true)
			c.draw_circle(root,r*.158,edge,true,-1.,true)
		BURST:
			var star:=PackedVector2Array()
			for i in 16:
				var span:=.763 if i%4==0 else (.503 if i%2==0 else .195)
				star.append(p+Vector2.from_angle(i*PI/8.+.142)*span*r)
			c.draw_colored_polygon(star,ivory)
		VOLLEY:
			var steps:=1 if r<10. else 2
			for i in steps:
				var q:=p+Vector2(.09+i*.37,-.493+i*.37)*r
				var stem:=q+Vector2.LEFT*r*.445
				var end:=q+Vector2.DOWN*r*.445
				c.draw_polyline(PackedVector2Array([stem,q,end]),ivory,w,true)
				c.draw_line(q,q+Vector2(-.67,.67)*r,ivory,w,true)
		REWIND:
			c.draw_arc(p,r*.484,-2.8,2.29,24,ivory,w,true)
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(-.544,.161)*r,p+Vector2(-.752,-.451)*r,p+Vector2(-.157,-.261)*r]),ivory)
		LOTUS:
			# 三片花瓣，缩至状态栏仍能辨认。
			for rad:float in [-.93,.0,.93]:
				var center:=p+Vector2.DOWN*r*.43
				var ray:=Vector2.UP.rotated(rad)*r
				var width:=ray.orthogonal()*.164
				c.draw_colored_polygon(PackedVector2Array([center,center+ray*.52+width,center+ray*(.98 if rad==.0 else .81),center+ray*.52-width]),ivory)
		LINK:
			var shift:=Vector2(.32,-.21)*r
			for d:int in [-1,1]:
				c.draw_arc(p+d*shift,r*.25,.0,TAU,16,ivory,w,true)
			c.draw_line(p-shift,p+shift,ivory,w,true)
		BELL:
			var base:=p+Vector2.DOWN*r*.26
			c.draw_arc(p-Vector2.DOWN*r*.07,r*.357,PI,TAU,16,ivory,w,true)
			for d:int in [-1,1]:
				c.draw_line(p+Vector2(.35*d,-.1)*r,base+Vector2.RIGHT*r*.43*d,ivory,w,true)
			c.draw_line(base-Vector2.RIGHT*r*.58,base+Vector2.RIGHT*r*.58,ivory,w,true)
			c.draw_circle(p+Vector2.DOWN*r*.51,r*.138,ivory,true,-1.,true)
			c.draw_circle(p-Vector2.DOWN*r*.57,r*.119,ivory,true,-1.,true)
		THUNDER:
			c.draw_colored_polygon(PackedVector2Array([p+Vector2(.08,-.65)*r,p+Vector2(.4,-.65)*r,
				p+Vector2(-.03,-.13)*r,p+Vector2(.49,-.13)*r,p+Vector2(-.3,.74)*r,
				p+Vector2(-.04,.1)*r,p+Vector2(-.44,.1)*r]),ivory)
		SHIELD:
			c.draw_polyline(PackedVector2Array([p+Vector2(0,-.56)*r,p+Vector2(.48,-.34)*r,p+Vector2(.36,.27)*r,
				p+Vector2(0,.59)*r,p+Vector2(-.36,.27)*r,p+Vector2(-.48,-.34)*r,p+Vector2(0,-.56)*r]),ivory,w,true)
		CROSS:
			for d:int in [-1,1]:
				var axis:=Vector2(.46*d,-.46)*r
				c.draw_line(p-axis,p+axis,ivory,w*1.34,true)
				c.draw_line(p-Vector2(.12*d,-.48)*r,p-Vector2(.48*d,-.12)*r,edge,w*.8,true)
		FIELD:
			var ring:=PackedVector2Array()
			for i in 5:ring.append(p+Vector2.from_angle(PI*.5*i)*r*.606)
			c.draw_polyline(ring,ivory,w,true)
			c.draw_circle(p,r*.146,ivory,true,-1.,true)
		WINDS:
			for d:int in [-1,1]:
				var q:=p+Vector2(-.045*d,.23*d)*r
				var e:=Vector2.RIGHT*.53*r
				c.draw_polyline(PackedVector2Array([q-e,q+Vector2(-.2,-.117)*r,q+Vector2(.2,.117)*r,q+e]),ivory,w,true)
