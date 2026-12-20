shader_type canvas_item;
render_mode unshaded;

// Sample only the inside of each atlas tile. Mirror at the edges to hide joins.
vec2 tile_uv(vec2 local, vec2 cell) {
	vec2 st = abs(fract(local * 0.5) * 2.0 - 1.0);
	return (cell + 0.012 + st * 0.976) * 0.5;
}

void fragment() {
	vec2 p = UV * vec2(6.0,4.0);
	vec2 t = p + 0.033 * sin(9.0 * p.yx) + 0.012 * sin(17.0 * p.xy);
	vec3 ice = texture(TEXTURE, tile_uv(t, vec2(1,0))).rgb * vec3(0.75,0.87,0.98);
	vec3 jungle = texture(TEXTURE, tile_uv(t, vec2(1,1))).rgb * vec3(0.48,0.78,0.72);
	vec3 sand = texture(TEXTURE, tile_uv(t, vec2(0,1))).rgb * vec3(0.84,0.83,0.77);
	vec3 forest = texture(TEXTURE, tile_uv(t, vec2(0,0))).rgb * vec3(0.54,0.66,0.69);
	vec2 edge = p - vec2(3,2) + 0.026 * sin(p.yx*25.0) + 0.009 * sin(p.yx*81.0);
	vec2 f = smoothstep(vec2(-0.09),vec2(0.09),edge);
	COLOR = vec4(mix(mix(ice,jungle,f.x),mix(sand,forest,f.x),f.y),1);
}
