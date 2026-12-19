shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.4, 0.7, 1.0, 1.0);
uniform bool rain = false;

float random(float v) {
	return fract(sin(v * 95.314) * 17451.74);
}

void fragment() {
	vec2 p = UV - 0.5;
	float light;
	if (rain) {
		float col = floor((UV.x + UV.y * 0.038) * 168.0);
		float x = fract((UV.x + UV.y * 0.038) * 168.0);
		float fall = fract(UV.y * 3.6 - TIME * (0.68 + random(col + 2.0) * 1.33) + random(col));
		float streak = (1.0 - smoothstep(0.015, 0.17, abs(x - 0.5))) * smoothstep(0.85, 0.96, fall) * (1.0 - smoothstep(0.97, 1.0, fall));
		float mist = exp(-pow(abs(p.y + 0.18 + sin(p.x * 16.0 + TIME * 0.15) * 0.03) * 6.4, 2.0));
		light = streak * 0.33 * random(col + 8.0) + mist * (0.055 + 0.079 * abs(p.x * 2.0));
		light *= smoothstep(0.0, 0.09, UV.x) * smoothstep(0.0, 0.09, 1.0 - UV.x);
	} else {
		light = 0.39 * exp(-18.0 * dot(p, p)) * (1.0 - smoothstep(0.24, 0.5, length(p)));
	}
	ALBEDO = tint.rgb;
	ALPHA = light * tint.a;
}
