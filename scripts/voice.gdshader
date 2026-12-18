shader_type canvas_item;
uniform float vowel;
uniform float tear;
void fragment(){
	vec2 p=UV/TEXTURE_PIXEL_SIZE;
	vec2 q=p-vec2(370.8,143.2);
	float opening=vowel*(1.0-smoothstep(0.,8.5,abs(q.x)))*3.4;
	float inside=1.0-smoothstep(-.4,.2,abs(q.y-.5*opening)-opening*.5);
	vec2 lip=p;
	lip.y-=opening*smoothstep(-.25,opening+.1,q.y)*(1.-smoothstep(4.,13.,abs(q.y)));
	vec4 col=texture(TEXTURE,lip*TEXTURE_PIXEL_SIZE);
	col.rgb=mix(col.rgb,vec3(.26,.055,.10),inside*smoothstep(0.,.7,opening));
	vec2 drop=p-vec2(352.5,118.5+19.*tear);
	float glint=1.-smoothstep(.1,1.3,length(drop*vec2(1.,.63)));
	col.rgb=mix(col.rgb,vec3(.86,.96,1.),glint*sin(tear*3.14159)*.85);
	COLOR=col;
}
