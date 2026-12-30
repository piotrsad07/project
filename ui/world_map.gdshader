shader_type canvas_item;
// The paper and ink of the world map: parchment with stains and torn edges, and on it the land
// drawn from `land` (red = water or ford, green = trees, blue = rock, alpha = ford).

uniform sampler2D land : filter_linear;
uniform vec2 first_tile; // the world tile at the land picture's top left corner
uniform vec2 land_tiles;
uniform vec2 rect_size;
uniform vec2 pan;
uniform float zoom = 4.0;

const vec3 PAPER = vec3(0.91, 0.82, 0.62);
const vec3 STAIN = vec3(0.68, 0.49, 0.27);
const vec3 BURNT = vec3(0.34, 0.20, 0.09);
const vec3 INK = vec3(0.34, 0.22, 0.12);

// Whole numbers only: a sine hash leaves faint squares on some graphics cards.
float hash(vec2 p) {
	uvec2 q = uvec2(ivec2(p)) * uvec2(1597334673u, 3812015801u);
	return float((q.x ^ q.y) * 1597334673u) / 4294967295.0;
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
			mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

vec4 sample_land(vec2 tile) {
	vec2 uv = (tile - first_tile) / land_tiles;
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) {
		return vec4(0.0);
	}
	return texture(land, uv);
}

float segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

void fragment() {
	vec2 at = UV * rect_size;
	vec2 tile = (at - pan) / zoom;
	// Speckles and stains move with the map.
	vec3 color = PAPER;
	color = mix(color, STAIN, smoothstep(0.45, 0.85, noise(tile / 55.0) * 0.65 + noise(tile / 17.0) * 0.35) * 0.55);
	color *= 0.93 + 0.09 * noise(tile / 2.5) + 0.05 * noise(at / 2.0);

	// Coasts and banks wander a little, so tiles don't show as squares.
	vec2 wander = vec2(noise(tile / 4.0), noise(tile / 4.0 + 19.0)) - 0.5;
	vec2 spot = tile + wander * 2.4 + (vec2(noise(tile), noise(tile + 7.0)) - 0.5) * 0.7;
	vec4 here = sample_land(spot);
	float water = here.r;
	float wet = step(0.5, water);
	color = mix(color, color * vec3(0.84, 0.82, 0.76), wet * (1.0 - here.a * 0.6));
	// Short level strokes along the shore.
	float shore = 1.0 - min(min(sample_land(spot + vec2(2.5, 0.0)).r, sample_land(spot - vec2(2.5, 0.0)).r),
			min(sample_land(spot + vec2(0.0, 2.5)).r, sample_land(spot - vec2(0.0, 2.5)).r));
	float stroke = step(abs(fract(at.y / 5.0) - 0.5), 0.13) * step(0.35, noise(tile / 1.5));
	color = mix(color, INK, wet * smoothstep(0.1, 0.8, shore) * stroke * 0.55);
	float edge = abs(water - 0.5) / max(fwidth(water), 0.0001);
	color = mix(color, INK, (1.0 - smoothstep(0.8, 1.8, edge)) * 0.9);

	// Trees and peaks: one small drawing in each square that is mostly that ground.
	vec2 tree_square = floor(tile / 3.0);
	vec2 tree_at = (tree_square + 0.5 + (vec2(hash(tree_square), hash(tree_square + 3.0)) - 0.5) * 0.5) * 3.0;
	vec4 under_tree = sample_land(tree_at);
	float line = 0.7 / zoom; // half a pen line, in tiles
	if (under_tree.g > 0.5 && under_tree.r < 0.3 && zoom > 2.0) {
		vec2 p = tile - tree_at;
		float d = min(abs(length(p + vec2(0.0, 0.25)) - 0.75), segment(p, vec2(0.0, 0.5), vec2(0.0, 1.2)));
		color = mix(color, color * 0.86, step(length(p + vec2(0.0, 0.25)), 0.75));
		color = mix(color, INK, (1.0 - smoothstep(line, line * 2.0, d)) * 0.7);
	}
	vec2 rock_square = floor(tile / 6.0);
	vec2 rock_at = (rock_square + 0.5 + (vec2(hash(rock_square + 5.0), hash(rock_square + 9.0)) - 0.5) * 0.4) * 6.0;
	float rock = sample_land(rock_at).b;
	if (rock > 0.3 && zoom > 1.5) {
		vec2 p = (tile - rock_at) / (rock > 0.75 ? 1.0 : 0.55);
		float d = min(segment(p, vec2(-2.6, 1.6), vec2(0.0, -2.2)), segment(p, vec2(0.0, -2.2), vec2(2.6, 1.6)));
		d = min(d, segment(p, vec2(0.0, -2.2), vec2(0.6, 0.6)));
		float shade = step(0.0, p.x) * step(p.y, 1.6) * step(abs(p.x), (p.y + 2.2) * 0.68);
		color = mix(color, color * 0.8, shade);
		color = mix(color, INK, (1.0 - smoothstep(line * 1.2, line * 2.4, d)) * 0.85);
	}

	// The sheet itself: browned towards its edges, torn along the top and bottom.
	float rough = noise(vec2(at.x / 26.0, step(rect_size.y * 0.5, at.y) * 40.0)) * 9.0 + noise(at / 6.0) * 4.0;
	float inside = min(at.y, rect_size.y - at.y) - rough;
	float side = min(at.x, rect_size.x - at.x);
	float near = min(inside + (noise(at / 30.0) - 0.5) * 26.0, side + 10.0);
	color = mix(color, STAIN, (1.0 - smoothstep(0.0, 90.0, near)) * 0.75);
	color = mix(color, BURNT, (1.0 - smoothstep(0.0, 16.0, near)) * 0.9);
	COLOR = vec4(color, smoothstep(0.0, 1.5, inside));
}
