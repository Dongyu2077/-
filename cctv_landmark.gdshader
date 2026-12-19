shader_type spatial;
render_mode unshaded, cull_disabled;

varying vec3 face_normal;

float cell_hash(vec2 cell) {
	return fract(sin(dot(cell, vec2(83.1, 47.7))) * 41231.71);
}

float seam(float coordinate, float width) {
	return 1.0 - smoothstep(width, width + min(fwidth(coordinate), 0.12), abs(fract(coordinate) - 0.5));
}

void vertex() {
	face_normal = NORMAL;
}

void fragment() {
	vec2 grid = UV * vec2(2.9, 2.0);
	vec2 cell = floor(grid);
	vec2 pane = abs(fract(grid) - 0.5);
	float pick = cell_hash(cell);
	float windows = (1.0 - smoothstep(0.23, 0.40, pane.x)) * (1.0 - smoothstep(0.18, 0.36, pane.y));
	float glass = 0.82 + 0.18 * abs(face_normal.z);
	vec3 base = mix(vec3(0.027, 0.055, 0.108), vec3(0.108, 0.201, 0.315), glass * 0.66);
	base *= 0.62 + 0.38 * cell_hash(vec2(cell.x, floor(cell.y * 0.27)));
	float diagonal_a = (UV.x + UV.y * 0.92) * 0.48;
	float diagonal_b = (UV.x - UV.y * 0.92) * 0.48;
	float truss = max(seam(diagonal_a, 0.027), seam(diagonal_b, 0.027));
	float quiet = 0.83 + 0.17 * sin(TIME * 0.60 + pick * 16.0);
	vec3 lamp = mix(vec3(0.27, 0.69, 0.97), vec3(0.97, 0.63, 0.37), step(0.85, pick));
	base += lamp * windows * step(0.72, pick) * quiet * 0.58;
	base = mix(base, vec3(0.014, 0.025, 0.052), truss * 0.76);
	base += vec3(0.18, 0.57, 0.80) * seam(diagonal_a, 0.014) * step(0.76, cell_hash(vec2(floor(diagonal_a), 14.0))) * 0.35;
	ALBEDO = base * 1.16;
}
