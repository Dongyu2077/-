shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;

uniform vec4 base_tint : source_color = vec4(0.33, 0.38, 0.46, 1.0);
uniform float metalness = 0.60;
uniform float weave = 0.0;
uniform float finish_roughness = 0.34;
varying vec3 surface_position;
varying vec3 surface_normal;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(27.619, 71.317))) * 43758.5453);
}

void vertex() {
	surface_position = VERTEX;
	surface_normal = NORMAL;
}

void fragment() {
	vec3 axis = abs(surface_normal);
	vec2 p = axis.y > 0.55 ? surface_position.xz : surface_position.xy;
	if (axis.x > 0.70) {
		p.x = surface_position.z;
	}
	vec2 cell = floor(p * 31.0);
	vec2 thread = fract(p * 31.0);
	float alternate = mod(cell.x + cell.y, 2.0);
	float bundle = sin(mix(thread.x, thread.y, alternate) * 3.14159);
	float fabric = (0.72 + 0.27 * bundle) * (0.80 + 0.20 * alternate);
	float brushing = hash(vec2(floor(p.x * 5.0), floor(p.y * 130.0)));
	float scratches = step(0.96, hash(vec2(floor(p.x * 11.0), floor(p.y * 178.0))));
	float variation = mix(0.82 + 0.22 * brushing + 0.10 * scratches, fabric, weave);
	ALBEDO = base_tint.rgb * variation;
	METALLIC = metalness;
	ROUGHNESS = clamp(finish_roughness + (0.50 - variation) * 0.14, 0.17, 0.88);
	SPECULAR = mix(0.55, 0.39, weave);
}
