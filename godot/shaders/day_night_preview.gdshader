shader_type canvas_item;
render_mode unshaded;

uniform int grade = 0;

void fragment() {
	vec3 color = COLOR.rgb;
	if (grade == 1) {
		color = pow(max(color, vec3(0.0)), vec3(0.58));
		color = color * vec3(1.41, 1.25, 1.04) + vec3(0.045, 0.033, 0.018);
	} else if (grade == 2) {
		float luminance = dot(color, vec3(0.21, 0.72, 0.07));
		color = mix(color, vec3(luminance), 0.56) * vec3(0.32, 0.40, 0.59);
	} else if (grade == 3) {
		vec3 lifted = pow(max(color, vec3(0.0)), vec3(0.62));
		float luminance = dot(lifted, vec3(0.21, 0.72, 0.07));
		color = mix(lifted, vec3(luminance), 0.45) * vec3(1.60, 1.34, 1.06)
			+ vec3(0.052, 0.029, 0.010);
	} else if (grade == 4) {
		float luminance = dot(color, vec3(0.21, 0.72, 0.07));
		color = mix(color, vec3(luminance), 0.34) * vec3(1.00, 0.99, 1.00)
			+ vec3(0.008, 0.008, 0.010);
	} else if (grade == 5) {
		float luminance = dot(color, vec3(0.21, 0.72, 0.07));
		vec3 sand = mix(color, vec3(luminance), 0.34);
		float sky = smoothstep(0.58, 0.94, color.b / max(color.r, 0.01));
		color = sand * vec3(1.02, 1.04, 1.06) + vec3(0.02, 0.026, 0.032)
			+ sky * vec3(-0.012, 0.022, 0.086);
	} else if (grade == 6) {
		color = pow(max(color, vec3(0.0)), vec3(0.79)) * vec3(1.06, 1.05, 1.04);
	}
	COLOR = vec4(color, COLOR.a);
}
