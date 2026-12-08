shader_type canvas_item;

uniform float source_lintel : hint_range(0.01, 0.99) = 0.30;
uniform float display_lintel : hint_range(0.01, 0.99) = 0.13;
varying vec4 sprite_color;

void vertex() {
	sprite_color = COLOR;
}

void fragment() {
	float y = UV.y < display_lintel
		? UV.y * source_lintel / display_lintel
		: mix(source_lintel, 1.0, (UV.y - display_lintel) / (1.0 - display_lintel));
	COLOR = texture(TEXTURE, vec2(UV.x, y)) * sprite_color;
}
