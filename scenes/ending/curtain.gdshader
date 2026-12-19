shader_type canvas_item;
render_mode unshaded;
uniform float opening = 0.0;

void fragment() {
	float x = abs(UV.x - 0.5);
	float hem = opening * (0.505 + (1.0 - opening) * sin(2.8 * UV.y) * 0.18);
	float distance_to_edge = x - hem;
	float pleat = 144.0 * distance_to_edge + sin(22.0 * x + 3.0 * UV.y);
	float folds = pow(0.5 + 0.5 * cos(pleat), 1.6);
	vec3 velvet = mix(vec3(.055, .018, .062), vec3(.44, .055, .14), folds);
	float trim = 1.0 - smoothstep(.001, .002, abs(distance_to_edge - .008));
	vec3 fabric = mix(velvet, vec3(.91, .65, .35), trim * .85);
	float light = smoothstep(0.0, .16, opening) * (1.0 - .54 * UV.y);
	COLOR = vec4(mix(vec3(.031, .024, .043), fabric, light), smoothstep(-.002, 0.0, distance_to_edge));
}
