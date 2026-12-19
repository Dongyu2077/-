shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, filter_linear, repeat_disable;
uniform float mono = 0.0;
uniform float dark = 0.0;
void fragment() {
	vec3 color = texture(frame, SCREEN_UV).rgb;
	float luminance = dot(color, vec3(0.299, 0.587, 0.114));
	COLOR = vec4(mix(color, vec3(luminance), mono) * (1.0 - dark), 1.0);
}
