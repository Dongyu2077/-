shader_type canvas_item;

uniform sampler2D surface_mask : filter_linear;
uniform sampler2D portrait_source : filter_linear;
uniform sampler2D eye_apertures : filter_linear;
uniform sampler2D iris_left : filter_linear;
uniform sampler2D iris_right : filter_linear;
uniform vec2 artwork_size = vec2(1672.0, 941.0);
uniform vec2 gaze;
uniform float blink;
uniform float phase;
uniform vec4 key_tint : source_color = vec4(.84, .95, 1.0, 1.0);
uniform float key_power = .30;
uniform float rim_power = .28;
uniform float metallic = .47;
uniform float silk_transmission = .49;
uniform bool is_silk = false;
uniform float breath;
uniform float lower_sleeve_strength;
uniform float lower_sleeve_speed;

vec2 lower_sleeve_displacement(vec2 at) {
	// The white silk is registered across both portrait textures.
	// Use one deformation on both so the fold stays joined above the robe.
	float along = clamp((1432.0 - at.x) / 960.0, 0.0, 1.0);
	float fold_y = mix(432.0, 956.0, pow(along, 0.62));
	float offset = at.y - fold_y;
	float band = 1.0 - smoothstep(43.0, 166.0, abs(offset));
	float wrist = smoothstep(0.09, 0.64, along);
	float hem = 1.0 - smoothstep(878.0, 938.0, at.y);
	float time = phase * lower_sleeve_speed - along * 2.21 - 0.78;
	float gust = sin(time * 0.67 + 0.83);
	float front = time * 2.09 + gust * 0.46 + offset * 0.010;
	float rise = sin(front + 0.25 * cos(front));
	float ripple = sin(front * 1.58 - 0.61) * smoothstep(0.37, 0.91, along);
	float lift = 0.15 + rise * (0.53 + gust * 0.09) + ripple * 0.12;
	float drift = sin(front - 1.06) * 0.22 + ripple * 0.08;
	return vec2(drift, -lift) * (band * wrist * hem * lower_sleeve_strength);
}

void vertex() {
	vec2 shoulder_at = (UV - vec2(.635, .72)) * vec2(5.8, 7.2);
	vec2 head_at = (UV - vec2(.731, .273)) * vec2(9.0, 7.5);
	float shoulder = exp(-dot(shoulder_at, shoulder_at) * 2.3);
	float head = exp(-dot(head_at, head_at) * 2.0);
	VERTEX += lower_sleeve_displacement(UV * artwork_size);
	VERTEX += vec2(head * breath * .37, -shoulder * breath * .96 + head * breath * .29);
}

vec3 eye(sampler2D iris_texture, vec3 sclera, vec2 pixel, vec2 center, float radius, float aperture, float slope) {
	vec2 offset = pixel - center;
	vec2 shift = gaze * vec2(1.0, 0.91);
	vec2 iris_uv = (offset - shift) / (2.0 * radius) + vec2(0.5);
	vec4 iris = texture(iris_texture, clamp(iris_uv, vec2(0.0), vec2(1.0)));
	float inside = step(0.0, min(iris_uv.x, iris_uv.y)) * step(max(iris_uv.x, iris_uv.y), 1.0);
	vec2 reflected = offset - shift * vec2(.46, .38) - vec2(-2.6, -3.8);
	float glint = exp(-dot(reflected, reflected) * .82);
	vec3 composite = mix(sclera, iris.rgb + vec3(.40, .48, .51) * glint, iris.a * inside * aperture);
	if (blink > .01) {
		float lid_height = offset.y - offset.x * slope;
		float lid_edge = mix(-13.0, 18.0, blink);
		float lid_mask = 1.0 - smoothstep(lid_edge - .58, lid_edge + .58, lid_height);
		vec3 skin = texture(portrait_source, (pixel - vec2(0.0, 12.0 + blink * 4.0)) / artwork_size).rgb * .89;
		float lash = exp(-abs(lid_height - lid_edge) * 1.15);
		composite = mix(composite, mix(skin, vec3(.12, .075, .092), lash * .66), lid_mask * aperture);
	}
	return composite;
}

void fragment() {
	vec4 image = texture(TEXTURE, UV);
	if (image.a < 0.004) {
		discard;
	}
	vec3 rgb = image.rgb;
	vec3 kind = texture(surface_mask, UV).rgb;
	vec2 pixel = UV * artwork_size;
	if (!is_silk && pixel.y > 328.0 && pixel.y < 372.0 && pixel.x > 1095.0 && pixel.x < 1264.0) {
		vec2 apertures = texture(eye_apertures, UV).rg;
		if (apertures.r > 0.0) {
			rgb = eye(iris_left, rgb, pixel, vec2(1123.8, 352.8), 12.6, apertures.r, .12);
		}
		if (apertures.g > 0.0) {
			rgb = eye(iris_right, rgb, pixel, vec2(1236.5, 338.5), 13.1, apertures.g, -.15);
		}
	}
	float source_luma = dot(image.rgb, vec3(.21,.72,.07));
	vec2 texel = 1.0 / artwork_size;
	float dx = dot(texture(TEXTURE, UV + vec2(texel.x,0.0)).rgb - image.rgb, vec3(.21,.72,.07));
	float dy = dot(texture(TEXTURE, UV + vec2(0.0,texel.y)).rgb - image.rgb, vec3(.21,.72,.07));
	vec3 normal = normalize(vec3(-dx*2.6, -dy*2.6, 1.0));
	vec3 light = normalize(vec3(-.37+sin(phase*.31)*.16,-.31,.9));
	float sheen = pow(max(0.0,dot(normal, light)), 12.0);
	float studio = .56 + .44 * sin(phase * .37 + UV.x * 1.9);
	float edge = smoothstep(.59,.96,UV.x) * smoothstep(.06,.79,source_luma);
	float gloss = kind.g * .28 + kind.b * .17;
	float gold = kind.r * .10;
	rgb *= vec3(1.0) + (key_tint.rgb - vec3(.73)) * key_power * .24;
	rgb += key_tint.rgb * studio * key_power * .031 * source_luma;
	rgb += vec3(.25,.72,1.0) * edge * rim_power * (.029 + studio*.041);
	rgb += vec3(.29,.61,.85) * sheen * gloss * metallic * studio;
	rgb += vec3(.70,.38,.14) * sheen * gold * metallic * studio;
	if (is_silk) {
		rgb += vec3(.36,.64,1.0) * silk_transmission * studio * .065 * sheen;
	}
	COLOR = vec4(rgb, image.a);
}
