extends RefCounted
## Distance in meadow77.gdshader is measured from MODEL_MATRIX, per root.
## Keeping 22 metre groups near a low camera was sending their collapsed
## blades to all four shadow splits. Split only dense groups, without
## moving, rescaling, resampling or removing a single planted transform.
const SIZES:={"Grass":7.25,"Orchard":7.75,"Millet":6.25,"Releaf":8.64}
const COUNT:={"Grass":62,"Orchard":48,"Millet":31,"Releaf":86}


static func partition(geo)->void:
	if not geo.forest_cells or not geo.sight or DesktopHost.mobile:return
	var before:=0
	var after:=0
	var divided:=0
	var groups:=0
	for key:String in geo.batches.keys():
		var batch:Array=geo.batches[key]
		var kind:String=batch[0]
		if not SIZES.has(kind) or batch[1].size()<COUNT[kind]:continue
		var f:=1./float(SIZES[kind])
		var cells:={}
		for pose:Transform3D in batch[1]:
			var p:=pose.origin
			var cell:=Vector2i(floori(p.x*f),floori(p.z*f))
			if not cells.has(cell):cells[cell]=[]
			cells[cell].append(pose)
		if cells.size()<2:continue
		before+=batch[1].size()
		geo.batches.erase(key)
		divided+=1
		for cell:Vector2i in cells:
			var slot:="%s_tile%d_%d"%[key,cell.x,cell.y]
			assert(not geo.batches.has(slot))
			geo.batches[slot]=[kind,cells[cell]]
			after+=cells[cell].size()
			groups+=1
	assert(before==after)
	geo.set_meta("meadow93",{"originals":before,"stems":after,"groups_in":divided,"groups_out":groups})
