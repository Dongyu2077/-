shader_type spatial;
render_mode unshaded, skip_vertex_transform, cull_disabled, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;

uniform float clock_time = 0.0;
uniform float point_size : hint_range(0.005, 0.09) = 0.041;
uniform float brightness : hint_range(0.5, 3.0) = 1.3;
uniform float opacity : hint_range(0.15, 1.0) = 0.94;
uniform float glow : hint_range(0.0, 1.2) = 0.24;
uniform float depth_scale : hint_range(0.0, 4.0) = 1.22;
uniform float radius : hint_range(0.25, 3.5) = 1.43;
uniform float repulsion : hint_range(0.0, 2.0) = 0.66;
uniform float swirl : hint_range(0.0, 1.0) = 0.20;
uniform float idle_amplitude = 0.021;
uniform float sleeve_amplitude = 0.055;
uniform float edge_amplitude = 0.20;
uniform vec2 portrait_origin = vec2(4.34, -0.02);
uniform float portrait_scale = 1.0;
uniform vec2 tilt = vec2(0.0);
uniform vec4 pointer = vec4(100.0, 100.0, 0.0, 0.0);
uniform vec4 wakes[6];
uniform vec4 ripples[3];
uniform float gather = 1.0;
uniform float dissolve = 0.0;
uniform bool atmosphere = false;

varying vec3 sample_color;
varying float particle_alpha;
varying float particle_depth;

float hash(float value) {
	return fract(sin(value * 87.193 + 0.37) * 14361.737);
}

vec3 turn(vec3 p) {
	float yaw = tilt.x;
	float pitch = tilt.y;
	vec3 q = vec3(cos(yaw) * p.x + sin(yaw) * p.z, p.y, -sin(yaw) * p.x + cos(yaw) * p.z);
	return vec3(q.x, q.y * cos(pitch) - q.z * sin(pitch), q.y * sin(pitch) + q.z * cos(pitch));
}

vec2 deflect(vec2 at, vec2 origin, float reach) {
	vec2 delta = at - origin;
	float distance = length(delta);
	float t = clamp(distance / reach, 0.0, 1.0);
	float falloff = (1.0 - smoothstep(0.18, 1.0, t)) * smoothstep(0.0, 0.22, t);
	vec2 direction = delta / max(distance, 0.001);
	return falloff * (direction * repulsion + vec2(-direction.y, direction.x) * swirl);
}

void vertex() {
	vec3 home = MODEL_MATRIX[3].xyz;
	float seed = INSTANCE_CUSTOM.w + float(INSTANCE_ID) * 0.0057;
	float rv = hash(seed);
	vec3 point = home;
	float size_factor = 0.84 + 0.39 * rv;
	particle_alpha = opacity;
	particle_depth = home.z;
	sample_color = COLOR.rgb;

	if (atmosphere) {
		point.x += 0.18 * sin(clock_time * 0.31 + seed * 4.0);
		point.y += 0.14 * cos(clock_time * 0.22 + seed * 2.0);
		point.x += tilt.x * home.z * 0.48;
		particle_alpha *= 0.16 + 0.30 * rv;
		size_factor *= 0.54 + 0.40 * rv;
	} else {
		float sleeve = INSTANCE_CUSTOM.x;
		float edge = INSTANCE_CUSTOM.y;
		float face = INSTANCE_CUSTOM.z;
		size_factor *= 1.0 - face * 0.21;
		point.z *= depth_scale;
		point.y += sin(clock_time * 0.85) * idle_amplitude;
		float cloth = sin(home.x * 1.63 + home.y * 0.82 - clock_time * 1.17);
		point.xy += vec2(-1.0, 0.31) * cloth * sleeve * sleeve_amplitude * (1.0 - face);
		point.z += sleeve * sleeve_amplitude * cos(home.y * 1.85 - clock_time * 0.82);
		float detachment = pow(max(0.0, sin(clock_time * 0.72 + rv * 6.283)), 10.0);
		float phase = rv * 6.283 + clock_time * 0.27;
		point.xy += vec2(cos(phase), sin(phase)) * detachment * edge * edge_amplitude
			* step(0.87, rv) * (1.0 - face);
		point = turn(point * portrait_scale);
		point.xy += portrait_origin;
		vec2 base = point.xy;
		vec2 shift = deflect(base, pointer.xy, radius) * pointer.z;
		for (int index = 0; index < 6; index++) {
			vec4 wake = wakes[index];
			vec2 drift = vec2(cos(wake.w), sin(wake.w));
			shift += deflect(base, wake.xy - drift * 0.22, radius * 0.91) * wake.z * 0.19;
		}
		for (int index = 0; index < 3; index++) {
			vec4 ripple = ripples[index];
			vec2 delta = base - ripple.xy;
			float distance = length(delta);
			float age = max(0.0, clock_time - ripple.z);
			float ring = distance - age * 5.9;
			float envelope = exp(-ring * ring * 4.3 - age * 2.7) * smoothstep(0.0, 0.10, age);
			shift += delta / max(distance, 0.14) * envelope * ripple.w * 0.55;
		}
		point.xy += shift * (1.0 - face * 0.22);
		point.z += length(shift) * 0.62;
		float arrival = smoothstep(0.0, 0.69, gather - rv * 0.29);
		vec3 scatter = vec3((hash(seed + 1.4) - 0.5) * 12.3, (hash(seed + 2.8) - 0.5) * 9.9, (hash(seed + 3.2) - 0.5) * 5.4);
		scatter.xy += portrait_origin * 0.73;
		scatter.y += (1.0 - arrival) * sin(clock_time * 0.74 + phase) * 0.28;
		point = mix(scatter, point, arrival);
		float release = smoothstep(0.06, 0.87, dissolve - rv * 0.12);
		point.xy += vec2(7.3 + 8.1 * rv, (hash(seed + 6.8) - 0.43) * 6.3) * release * release;
		point.y += sin(home.x * 1.13 + release * 6.1) * release * 0.48;
		point.z += release * 3.1 * (rv - 0.29);
		particle_alpha *= mix(0.19, 1.0, arrival) * (1.0 - smoothstep(0.43, 1.0, dissolve + rv * 0.14));
		size_factor *= mix(0.65, 1.0, arrival);
		sample_color = mix(sample_color, vec3(0.63, 0.86, 0.98), release * 0.48);
	}
	vec4 eye = VIEW_MATRIX * vec4(point, 1.0);
	VERTEX = eye.xyz + vec3(VERTEX.xy * point_size * size_factor, 0.0);
}

void fragment() {
	float r = length(UV - vec2(0.5));
	float core = 1.0 - smoothstep(0.24, 0.405, r);
	float halo = (1.0 - smoothstep(0.17, 0.50, r)) * glow;
	float release_glow = smoothstep(0.0, 0.09, dissolve) * (1.0 - smoothstep(0.12, 0.33, dissolve));
	float depth_tone = mix(0.90, 1.075, clamp(particle_depth * 0.5 + 0.5, 0.0, 1.0));
	vec3 color = pow(max(sample_color, vec3(0.0)), vec3(0.78));
	color = max(color, vec3(0.043, 0.054, 0.086));
	ALBEDO = color * brightness * depth_tone + color * (halo + release_glow * 0.31);
	ALPHA = particle_alpha * min(1.0, core + halo * 0.34);
	if (ALPHA < 0.009) {
		discard;
	}
}
