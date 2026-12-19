shader_type spatial;
render_mode unshaded;

uniform sampler2D picture : filter_linear;

uniform sampler2D icon_movie : filter_linear, repeat_disable;
uniform vec2 icon_center;
uniform int icon_frame = 0;

vec3 sample_icon(vec2 uv) {
	vec2 tile = vec2(float(icon_frame % 15), float(icon_frame / 15));
	return texture(icon_movie,(tile * 192.0 + clamp(uv,0.0,1.0)*191.0 + 0.5)/2880.0).rgb;
}
uniform bool show_icon = false;

void fragment() {
	vec3 video = texture(picture, UV).rgb;
	vec2 p = (UV - icon_center) * vec2(1280.,720.) / (74.0 * 0.96);
	float r = length(p);
	vec2 dx = dFdx(p)*0.26;
	vec2 dy = dFdy(p)*0.26;
	float aa = max(0.001, 0.58*fwidth(r));
	if (show_icon && max(abs(p.x),abs(p.y)) < 0.5) {
		vec2 q = p+0.5;
		vec3 c = (sample_icon(q+dx+dy) + sample_icon(q-dx+dy)
			+ sample_icon(q+dx-dy) + sample_icon(q-dx-dy))*0.25;
		float rim = 1.0-smoothstep(0.46-aa,0.46+aa,r);
		float outside = smoothstep(0.06,0.14,distance(c,vec3(0.031,0.047,0.118)));
		float fill = 1.0-smoothstep(0.431-aa,0.431+aa,r);
		vec3 disk = mix(vec3(0.063,0.125,0.188), c,fill);
		video = mix(video, mix(disk,c,outside), max(rim,outside));
	}
	float edge = min(min(UV.x, 1.0 - UV.x), min(UV.y, 1.0 - UV.y));
	float perimeter = exp(-edge * 160.0);
	float reflection = exp(-abs(UV.x + UV.y * 0.62 - 0.23) * 34.0);
	float darker = 1.0 - smoothstep(0.12, 0.55, dot(video, vec3(0.2126, 0.7152, 0.0722)));
	ALBEDO = video + darker * (vec3(0.018, 0.046, 0.073) * perimeter + vec3(0.009, 0.017, 0.023) * reflection);
}
