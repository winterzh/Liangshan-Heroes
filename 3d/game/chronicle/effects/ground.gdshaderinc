// Barycentric height on the two visible triangles, shared by ground markings.
uniform sampler2D slopes : filter_nearest,repeat_disable;
float ground(vec2 p){
	ivec2 sz=textureSize(slopes,0);
	vec2 q=clamp(p,vec2(.0),vec2(sz)-1.);
	ivec2 k=min(sz-2,ivec2(floor(q)));
	vec2 a=q-vec2(k);
	float v=texelFetch(slopes,k+ivec2(1,0),0).x;
	float w=texelFetch(slopes,k+ivec2(0,1),0).x;
	if(a.x+a.y<=1.)return texelFetch(slopes,k,0).x*(1.-a.x-a.y)+v*a.x+w*a.y;
	return texelFetch(slopes,k+ivec2(1),0).x*(a.x+a.y-1.)+v*(1.-a.y)+w*(1.-a.x);
}
