shader_type canvas_item;
render_mode unshaded;
uniform sampler2D following : filter_linear, repeat_disable;
uniform sampler2D velocity : filter_linear, repeat_disable;
uniform float phase;
uniform float strength;
uniform float release_wave;
uniform vec2 center;
void fragment(){
	vec2 uv=UV;
	vec2 ray=uv-center;
	vec2 flow=(texture(velocity,uv).rg*255.-128.)/vec2(1792.,1008.);
	vec3 a=texture(TEXTURE,uv-flow*phase).rgb;
	vec3 b=texture(following,uv+flow*(1.-phase)).rgb;
	float k=mix(phase,smoothstep(.15,.85,phase),smoothstep(.15,.6,length(a-b)));
	vec3 rgb=mix(a,b,k);
	float edge=smoothstep(.16,.7,length(ray*vec2(1.,.8)));
	float luma=dot(rgb,vec3(.2126,.7152,.0722));
	vec3 blue=mix(rgb,vec3(luma)*vec3(.69,.95,1.24),.68+.25*edge);
	blue*=1.-.48*edge;
	rgb=mix(rgb,blue+vec3(.016,.032,.049),strength);
	rgb+=vec3(.19,.105,.038)*release_wave*(1.-edge*.66);
	COLOR=vec4(rgb,1.);
}
