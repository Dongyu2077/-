shader_type canvas_item;

float narrow_line(float value, float width) {
	return 1.0 - smoothstep(width, width + 0.003, abs(value));
}

void fragment() {
	vec2 p = (UV - vec2(0.748, 0.50)) * vec2(1.77778, 1.0);
	float r = length(p);
	float direction = atan(p.y, p.x);
	float energy = exp(-r * 5.2);
	vec3 ice = vec3(0.19, 0.76, 0.87);
	vec3 copper = vec3(1.0, 0.47, 0.24);
	vec3 field = vec3(0.019, 0.026, 0.056);
	field += ice * energy * 0.12 + copper * exp(-r * 8.0) * 0.21;
	float points = step(0.90, fract(UV.x * 89.0)) * step(0.85, fract(UV.y * 50.0));
	field += ice * points * (0.05 + 0.06 * exp(-r * 2.0));
	float ring = narrow_line(r - 0.312, 0.001) * step(0.13, fract((direction + TIME * 0.11) * 0.95));
	ring += narrow_line(r - 0.262, 0.002) * step(0.66, fract((direction - TIME * 0.17) * 1.65));
	float ticks = step(0.87, fract(direction * 13.369)) * step(0.335, r) * step(r, 0.365);
	float pulse = exp(-abs(r - 0.18) * 95.0) * (0.50 + 0.45 * sin(direction * 6.0 + TIME * 1.55));
	float core = exp(-r * 33.0);
	field += ice * (ring * 0.51 + ticks * 0.21) + copper * (pulse * 0.67 + core * 0.72);
	vec2 interior = abs(UV - 0.5);
	float y_mark = narrow_line(interior.y - 0.413, 0.001) * step(0.38, interior.x) * step(interior.x, 0.448);
	float x_mark = narrow_line(interior.x - 0.446, 0.001) * step(0.34, interior.y) * step(interior.y, 0.415);
	field += ice * (x_mark + y_mark) * 0.31;
	float scan = exp(-abs(UV.y - fract(TIME * 0.084)) * 68.0);
	field += ice * scan * 0.087 * smoothstep(0.44, 0.65, UV.x);
	COLOR = vec4(field, 1.0);
}
