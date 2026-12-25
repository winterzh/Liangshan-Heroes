// Metres and the common simulation clock. The plane, its shading normals
// and the floating culms stay in phase in gusts, slow motion and pause.
const vec3 BASIN_KX=vec3(.743,.318,1.039);
const vec3 BASIN_KZ=vec3(.213,-.819,.589);
vec3 basin_phase90(vec2 p,float clock90) {
	return p.x*BASIN_KX+p.y*BASIN_KZ-clock90*vec3(1.169,1.386,1.782);
}
vec3 basin_amplitude90(float breeze,float wet) {
	return vec3(.506,.302,.192)*(.021+.116*breeze+.03*wet);
}
