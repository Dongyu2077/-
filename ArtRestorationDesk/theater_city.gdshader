shader_type spatial;
render_mode unshaded;

uniform vec4 accent : source_color = vec4(0.23, 0.84, 1.0, 1.0);
uniform float tower_seed = 1.0;
uniform float intensity = 0.75;
uniform vec3 model_scale = vec3(1.0);
varying vec3 local_position;
varying vec3 local_normal;

void vertex() {
	local_position = VERTEX * model_scale;
	local_normal = NORMAL;
}

void fragment() {
	vec2 coordinates = vec2(mix(local_position.x, local_position.z, step(0.5, abs(local_normal.x))), local_position.y);
	vec2 grid = coordinates * vec2(3.2, 2.6);
	vec2 cell = floor(grid);
	vec2 inset = abs(fract(grid) - 0.5);
	float hash = fract(sin(dot(cell + tower_seed, vec2(36.23, 91.89))) * 14751.87);
	vec2 softness = clamp(fwidth(grid), vec2(0.035), vec2(0.32));
	float windows = (1.0 - smoothstep(0.20 - softness.x * 0.35, 0.27 + softness.x, inset.x))
		* (1.0 - smoothstep(0.16 - softness.y * 0.29, 0.28 + softness.y, inset.y));
	float row_light = 0.74 + 0.26 * sin(TIME * (0.5 + hash * 1.8) + hash * 31.0 + tower_seed);
	float edge = step(0.47, fract(grid.y)) * step(fract(grid.y), 0.51);
	float facade = 1.0 - abs(local_normal.y);
	vec3 structure = mix(vec3(0.045, 0.056, 0.099), vec3(0.025, 0.033, 0.065), abs(local_normal.x));
	structure += accent.rgb * (0.024 + edge * 0.043) * facade;
	ALBEDO = structure + accent.rgb * intensity * windows * step(0.52, hash) * row_light * facade;
}
