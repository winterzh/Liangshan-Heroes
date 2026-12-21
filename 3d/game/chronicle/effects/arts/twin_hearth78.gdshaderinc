// 沿解珍的火线使用同一个世界坐标。火舌锚点和两道焦痕共用曲线，交叉间隔不等。
vec2 snake_tracks(float along){
	float turn=1.08*along+.61*sin(.50*along)+.22*cos(1.74*along);
	float wave=.26*sin(turn)*(.86+.18*sin(.677*along));
	float shift=.087*sin(.712*along+.54)+.035*cos(1.18*along);
	return vec2(shift+wave,shift-wave+.046*sin(.89*along+2.));
}
