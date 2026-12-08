shader_type canvas_item;
render_mode unshaded;

void fragment() {
	vec3 rock = COLOR.rgb;
	float luminance = dot(rock, vec3(0.21, 0.72, 0.07));
	float base_ripple = sin(UV.x * 38.0) * 0.012 + sin(UV.x * 89.0) * 0.006;
	float sand = smoothstep(0.82, 0.99, UV.y + base_ripple);
	rock = mix(rock, vec3(luminance) * vec3(1.09, 1.0, 0.88), 0.23 + sand * 0.2);
	float edge = 1.0 - smoothstep(0.91, 0.988, UV.y + base_ripple);
	COLOR = vec4(rock, COLOR.a * edge);
}
