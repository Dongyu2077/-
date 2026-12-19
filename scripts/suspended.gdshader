shader_type canvas_item;
render_mode unshaded;
uniform sampler2D following : filter_linear, repeat_disable;
uniform sampler2D velocity : filter_linear, repeat_disable;
uniform float phase;
uniform float strength;
uniform vec2 center;
uniform float release_wave;
void fragment() {
	vec2 uv=UV;
	vec2 ray=uv-center;
	float edge=smoothstep(.22,.68,length(ray*vec2(1.,.79)));
	vec2 flow=(texture(velocity,uv).rg*255.-128.)/vec2(2400.,1350.);
	vec2 a=uv-phase*flow;
	vec2 b=uv+(1.-phase)*flow;
	vec3 rgb=mix(texture(TEXTURE,a).rgb,texture(following,b).rgb,phase);
	vec3 streak=vec3(0.);
	for(int n=1;n<=7;n++){
		vec2 drift=ray*(float(n)*.0075*strength*edge);
		streak+=mix(texture(TEXTURE,a-drift).rgb,texture(following,b-drift).rgb,phase);
	}
	rgb=mix(rgb,streak/7.,edge*strength*.68);
	float luma=dot(rgb,vec3(.2126,.7152,.0722));
	vec3 blue=mix(rgb,vec3(luma)*vec3(.69,.95,1.24),.68+.25*edge);
	blue*=1.-.48*edge;
	blue+=vec3(.016,.032,.049)+vec3(.07,.12,.16)*smoothstep(.55,.9,luma);
	rgb=mix(rgb,blue,strength);
	rgb+=vec3(.19,.105,.038)*release_wave*(1.-edge*.66);
	COLOR=vec4(rgb,1.);
}
