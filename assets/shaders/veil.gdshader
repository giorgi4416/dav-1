shader_type canvas_item;
// Memory veil: hanging curtains of pale mist with half-formed faces drifting through them.
uniform vec2 size_px = vec2(16.0, 48.0);
uniform float strength = 1.0;

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), u.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), u.x), u.y);
}

void fragment() {
	vec2 px = floor(UV * size_px);          // stay on the pixel grid
	float t = TIME;
	// vertical folds that sway
	float fold = 0.5 + 0.5 * sin(px.x * 0.55 + sin(px.y * 0.06 + t * 0.7) * 2.2 + t * 0.9);
	float mist = noise(vec2(px.x * 0.18, px.y * 0.07 - t * 0.6)) * 0.6 + noise(vec2(px.x * 0.4 + t * 0.3, px.y * 0.15)) * 0.4;
	float a = (0.18 + 0.42 * fold * mist);
	// edges fade so the veil reads as a curtain, not a block
	float ex = min(px.x, size_px.x - 1.0 - px.x);
	a *= smoothstep(0.0, 3.0, ex + 0.5);
	float top = px.y;
	a *= smoothstep(0.0, 8.0, top);
	// faces: pale ovals with two dark eyes rising slowly through the cloth
	float cell = floor((px.y + t * 6.0) / 22.0);
	float fy = mod(px.y + t * 6.0, 22.0);
	float fx = size_px.x * (0.3 + 0.4 * hash(vec2(cell, 3.0)));
	vec2 d = vec2((px.x - fx) / 4.0, (fy - 11.0) / 5.5);
	float face = (1.0 - smoothstep(0.7, 1.0, length(d))) * (0.5 + 0.5 * sin(t * 0.8 + cell * 2.0));
	float eyes = step(length(vec2(abs(px.x - fx) - 1.5, fy - 10.0)), 0.8);
	vec3 col = mix(vec3(0.62, 0.66, 0.92), vec3(0.92, 0.94, 1.0), fold * mist);
	col = mix(col, vec3(0.95, 0.95, 1.0), face * 0.6);
	col = mix(col, vec3(0.2, 0.18, 0.35), eyes * face);
	a = max(a, face * 0.55);
	// ordered dither so it stays pixel-art
	float bayer = hash(px) ;
	a = step(bayer, a * 1.25) * clamp(a + 0.25, 0.0, 0.9);
	COLOR = vec4(col, a * strength);
}
