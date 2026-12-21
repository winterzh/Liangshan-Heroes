// Bounded steep parallax occlusion. The prefiltered height is in B, the same
// channel used for cavity and wear. Gradients are from the original projection.
vec2 height_intersection(sampler2D relief_tex, vec2 start, vec2 travel, float facing, vec2 dx, vec2 dy) {
	int steps = int(mix(17., 7., clamp(facing,0.,1.)));
	vec2 stride = travel / float(steps);
	float step_z = 1./float(steps);
	vec2 p = start + .5*travel;
	float layer = 1.;
	float z = layer - textureGrad(relief_tex,p,dx,dy).b;
	float previous = z;
	for(int i=0;i<17;i++) {
		if (z<=0. || i>=steps) {break;}
		previous=z;
		p-=stride;
		layer-=step_z;
		z=layer-textureGrad(relief_tex,p,dx,dy).b;
	}
	return p+stride*clamp(-z/max(.00001,previous-z),0.,1.);
}
