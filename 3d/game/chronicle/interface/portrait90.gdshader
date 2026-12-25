shader_type canvas_item;
render_mode unshaded;

// Portrait brushwork and fine strands need a narrower filter than the
// rest of the command deck. Four taps keep downsized mail and woven
// borders away from the Nyquist edge without filtering the whole HUD.
varying vec4 wash;
void vertex(){
	wash=COLOR;
}

void fragment(){
	vec2 x=dFdx(UV);
	vec2 y=dFdy(UV);
	// Leave untextured health bars and UI lettering on the default path.
	// All samples use the incoming derivatives, including on the branch edge.
	vec2 footprint=max(abs(x),abs(y))/TEXTURE_PIXEL_SIZE;
	if (max(footprint.x,footprint.y)>1.33) {
		vec2 a=.239*x-.096*y;
		vec2 b=.096*x+.239*y;
		vec2 u=x*.5767;
		vec2 v=y*.5767;
		vec4 detail=textureGrad(TEXTURE,UV+a,u,v)+textureGrad(TEXTURE,UV-a,u,v)
				+textureGrad(TEXTURE,UV+b,u,v)+textureGrad(TEXTURE,UV-b,u,v);
		COLOR=wash*detail*.25;
	}
}
