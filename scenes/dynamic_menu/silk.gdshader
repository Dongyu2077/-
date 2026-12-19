shader_type canvas_item;

uniform vec2 anchors[16];
uniform vec2 movement[16];
uniform int point_count = 0;
uniform float influence = 130.0;
uniform float phase;
uniform float transmission = .43;
uniform float shine = .28;
uniform bool fabric = true;
varying float flex;

void vertex() {
	vec2 displacement = vec2(0.0);
	float weight_sum = 0.0;
	for (int i = 0; i < 16; i++) {
		if (i < point_count) {
			vec2 delta = VERTEX - anchors[i];
			float weight = exp(-dot(delta, delta) / (influence * influence));
			displacement += movement[i] * weight;
			weight_sum += weight;
		}
	}
	displacement /= max(weight_sum, 0.035);
	float edge = 1.0;
	if (fabric) {
		edge = smoothstep(245.0, 289.0, VERTEX.x) * (1.0 - smoothstep(835.0, 960.0, VERTEX.x));
	}
	VERTEX += displacement * edge;
	flex = length(displacement) * .032 * edge;
}

void fragment() {
	vec4 art = texture(TEXTURE, UV);
	float fold = .52 + .48 * sin(phase * .61 + UV.x * 9.0 + UV.y * 7.0 + flex * 1.8);
	float movement_light = smoothstep(.0, .8, flex);
	float luminance = dot(art.rgb,vec3(.21,.72,.07));
	vec3 light = vec3(.18,.42,.69) * transmission * luminance * fold * (.06 + movement_light*.075);
	light += vec3(.48,.69,1.0) * shine * movement_light*fold*.07;
	COLOR = vec4(art.rgb + light, art.a);
}
