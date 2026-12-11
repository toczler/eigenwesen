shader_type canvas_item;
render_mode unshaded;

uniform sampler2D world_screen : hint_screen_texture, repeat_disable, filter_nearest;
uniform float pixel_size = 2.0;

void fragment() {
	vec2 cell = (floor(FRAGCOORD.xy / pixel_size) + 0.5) * pixel_size;
	COLOR = vec4(textureLod(world_screen, cell * SCREEN_PIXEL_SIZE, 0.0).rgb, 1.0);
}
