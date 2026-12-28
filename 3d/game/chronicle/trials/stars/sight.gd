extends RefCounted
## 瞄准只能读状态。绝不调用 before、take 或随机数，避免鼠标移动消耗蓄力。
## 为地面指示交出与结算相同的线段、门洞、拐角与首个目标，空数组沿用原招。
const Surface=preload("res://chronicle/defense/aim_surface.gd")

static func band(a:Vector2,z:Vector2,width:float,square:=false)->Dictionary:
	return {"shape":"strip","start":a,"dir":a.direction_to(z),"length":a.distance_to(z),"half":width,"square":square}

static func area(at:Vector2,r:float)->Dictionary:
	return {"shape":"area","at":at,"radius":r}

static func sector(p:Vector2,dir:Vector2,reach:float,half:float)->Dictionary:
	return {"shape":"sector","start":p,"dir":dir,"reach":reach,"half":deg_to_rad(half)}

static func diagram(rule,slot:int,at:Vector2,form:Dictionary,e:Dictionary)->Array:
	var parts=[]
	var p:Vector2=rule.p
	var ray:Vector2=rule.direction(p,at)
	var radius=float(form.get("radius",0.))
	match rule.u.key:
		"yan_qing":
			if slot==0 and (rule.has("孤灯藏客") or rule.has("燕子双巷")):
				var place=rule.smoke(at,radius)
				if rule.has("燕子双巷"):
					parts.append({"shape":"lanes","at":place.at,"dir":rule.direction(p,place.at),"radius":place.r,"ratio":9./maxf(9.,place.r)})
				else:parts.append(area(place.at,place.r))
		"xie_zhen","li_zhong","gu_dasao":
			if form.has("duration") and ((rule.u.key=="xie_zhen" and slot==1 and rule.has("二蛇开门")) or (slot==0 and rule.u.key!="xie_zhen")):
				for leg in rule.segments(at,e):
					var v=leg.dir*leg.half_len
					var panel=band(leg.center-v,leg.center+v,form.half,true)
					panel.arrows=false
					panel.ice=rule.b.ice_cells(leg.center,leg.dir,leg.half_len)
					parts.append(panel)
			elif rule.u.key=="xie_zhen" and slot==0 and form.has("arc") and rule.has("各顾一头"):
				for turn in [-24.5,24.5]:parts.append(sector(p,form.arc.dir.rotated(deg_to_rad(turn)),form.arc.reach,19.5))
		"jin_dajian":
			if slot==1 and rule.has("三管火铳"):
				for pt in rule.muzzles(at):parts.append(area(pt,radius*.66))
		"ma_lin":
			if slot==0 and (rule.has("三孔齐鸣") or rule.has("穿林回音")):
				for leg in rule.pipes(at):parts.append(band(p,leg.to,leg.r))
		"meng_kang":
			if slot==3:
				var close=rule.has("甲板火幕") and p.distance_to(at)<47.
				var wide=radius+(rule.M if close else .0)
				if rule.ready("聚火封港"):
					var off=ray.orthogonal()*wide
					parts.append(band(at-off,at+off,wide*.31))
				elif close:parts.append(area(at,wide))
				if close:parts.append({"shape":"safe","at":at,"radius":41.})
		"yang_chun":
			if slot==3 and rule.has("蛇眼偏照"):parts.append(sector(p,ray,radius*1.29,73.))
		"tao_zongwang":
			if slot==1 and form.has("half"):
				parts.append(band(p,rule.projection(at).pos,form.half,true))
		"tang_long":
			if slot==1:
				var path=rule.landing(at)
				parts.append(band(p,path.middle,form.get("half",18.)))
				if path.middle.distance_to(path.to)>1.:parts.append(band(path.middle,path.to,18.))
				parts.append({"shape":"land","at":path.to})
		"cai_qing":
			if slot==0:
				for leg in rule.arrow_paths(at,e):parts.append(band(leg.from,leg.to,leg.r))
		"zhang_qing_cai":
			if slot==1:
				for leg in rule.paths(at,e):parts.append(band(p,leg.to,leg.half))
		"sun_erniang":
			if slot==3:
				var r=radius*rule.frost_scale(rule.ready("冰芯藏焰"))
				if rule.has("十字冰窗"):
					parts.append({"shape":"cross","at":at,"radius":r,"ratio":rule.CROSS})
				elif rule.ready("冰芯藏焰"):parts.append(area(at,r))
		"shi_qian":
			if slot==0 and (rule.has("双钩探营") or rule.has("钩檐走线")):
				var rows=rule.paths(at,e)
				rule.catches(rows)
				for row in rows:
					parts.append(band(row.a,row.z,row.r))
					if row.has("tip"):parts.append(band(row.z,row.tip,row.r))
	return parts

static func paint(parts:Array,surface,b,hue:int)->void:
	var seen={}
	for part in parts:
		match part.shape:
			"strip":
				if part.has("ice"):
					surface.line(part,hue,.59)
					for cell in part.ice:
						if seen.has(cell):continue
						seen[cell]=true
						var spot=b.map.cell_to_world(cell)
						surface.put(Surface.ICE,spot,spot,GameMap.CELL*.455,Surface.IRIS,.94)
				else:surface.line(part,hue,.88)
			"land":surface.reticle(part.at,13.,hue)
			"cross":surface.put(Surface.FROST_CROSS,part.at,part.at,part.radius,hue,1.,part.ratio)
			"lanes":surface.put(Surface.SMOKE_LANES,part.at,part.at+part.dir,part.radius,hue,1.,part.ratio)
			"area":surface.put(Surface.AREA,part.at,part.at,part.radius,hue,.91)
			"safe":surface.reticle(part.at,part.radius,Surface.IRIS,false)
			"sector":surface.put(Surface.SECTOR,part.start,part.start+part.dir*16.,part.reach,hue,.95,part.half/PI)
