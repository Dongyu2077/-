shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled;

void fragment() {
	vec2 p = UV - 0.5;
	float horizon = -0.10 + 0.041 * sin(p.x * 21.0 + TIME * 0.09);
	float haze = exp(-abs(p.y - horizon) * 13.0);
	float warm = exp(-length((p - vec2(-0.24, -0.08)) * vec2(2.0, 2.8)) * 2.3);
	float cool = exp(-length((p - vec2(0.21, -0.05)) * vec2(2.0, 2.8)) * 2.6);
	float column = pow(max(0.0, sin(p.x * 219.0) * cos(p.x * 75.0)), 13.0);
	float signal = pow(0.5 + 0.5 * sin(p.y * 25.0 - TIME * 1.2 + p.x * 90.0), 5.0);
	ALBEDO = vec3(0.029, 0.025, 0.064);
	ALBEDO += vec3(0.21, 0.055, 0.10) * warm * (0.56 + 0.44 * haze);
	ALBEDO += vec3(0.036, 0.13, 0.23) * cool * (0.63 + 0.37 * haze);
	ALBEDO += vec3(0.06, 0.18, 0.26) * column * signal * (warm + cool) * 0.32;
}
