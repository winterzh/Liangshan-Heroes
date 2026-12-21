// Fractal variation in the height and silhouette of a low brush fire.
// Age is supplied by the match clock. Pausing and loading freeze the motion.
float coal_cell(vec2 p) {
	vec3 q=fract(p.xyx*vec3(.1127,.1071,.1033));
	q+=dot(q,q.yzx+31.7);
	return fract((q.x+q.y)*q.z);
}
float coal(vec2 p) {
	vec2 cell=floor(p);
	vec2 d=fract(p);
	d=d*d*(3.-2.*d);
	float south=mix(coal_cell(cell),coal_cell(cell+vec2(1.,0.)),d.x);
	float north=mix(coal_cell(cell+vec2(0.,1.)),coal_cell(cell+1.),d.x);
	return mix(south,north,d.y);
}
float sparks(vec2 p) {
	mat2 turn=mat2(vec2(1.73,1.32),vec2(-1.32,1.73));
	return coal(p)*.60+coal(turn*p+.21)*.28+coal(turn*turn*p)*.12;
}
