shader_type canvas_item;
uniform float phase;
uniform float band_speed = 0.22;
uniform float density = 0.14;
uniform vec2 parallax;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = clamp(UV + parallax * vec2(0.0012, 0.0017), vec2(0.0), vec2(1.0));
	vec3 base = texture(TEXTURE, uv).rgb;
	vec2 p = (uv - vec2(0.63, 0.54)) * vec2(1.78, 1.0);
	float r = length(p * vec2(1.0, 1.72));
	float angle = atan(p.y, p.x);
	float arc = exp(-abs(r - .37) * 108.0) * pow(.5 + .5 * sin(angle * 3.0 - phase * band_speed), 6.0);
	arc += exp(-abs(r - .445) * 150.0) * pow(.5 + .5 * cos(angle * 2.0 + phase * band_speed), 7.0) * .43;
	float bars = pow(max(0.0, cos(uv.x * 287.0)), 19.0);
	float glow = exp(-pow((p.x + .10 + sin(phase * .16) * .10) * 3.1, 2.0)) * exp(-abs(p.y) * 4.0);
	float light = arc * .055 + bars * glow * .018 + glow * .018;
	vec2 seed = floor(uv * vec2(77.0, 48.0));
	vec2 point = fract(uv * vec2(77.0, 48.0)) - vec2(.5);
	float fleck = (1.0 - smoothstep(.038, .092, length(point))) * step(1.0 - density * .17, hash(seed));
	fleck *= .33 + .35 * sin(hash(seed + .72) * 22.0 + phase * .61);
	float left_guard = smoothstep(.11, .41, uv.x);
	COLOR = vec4(base + vec3(.12, .54, .68) * (light + fleck * .054) * left_guard, 1.0);
}
