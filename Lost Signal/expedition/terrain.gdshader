shader_type canvas_item;
render_mode unshaded;

uniform vec2 terrain_cell = vec2(0.0);
uniform vec3 terrain_tint = vec3(0.54, 0.66, 0.69);

// Sample only the inside of each atlas tile. Mirror at the edges to hide joins.
vec2 tile_uv(vec2 local, vec2 cell) {
	vec2 st = abs(fract(local * 0.5) * 2.0 - 1.0);
	return (cell + 0.012 + st * 0.976) * 0.5;
}

void fragment() {
	vec2 p = UV * vec2(2.4,1.6);
	vec2 t = p + 0.033 * sin(9.0 * p.yx) + 0.012 * sin(17.0 * p.xy);
	COLOR = vec4(texture(TEXTURE, tile_uv(t, terrain_cell)).rgb * terrain_tint, 1.0);
}
