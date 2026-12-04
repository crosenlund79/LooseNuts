// Shared procedural helpers (value noise, AA masks).
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1, 0)), u.x), mix(hash21(i + vec2(0, 1)), hash21(i + vec2(1, 1)), u.x), u.y);
}
float fbm(vec2 p) {
	float a = 0.5, s = 0.0;
	for (int i = 0; i < 4; i++) { s += a * vnoise(p); p *= 2.03; a *= 0.5; }
	return s;
}
// 1 inside an axis-aligned rectangle outline of half-size h (centre c), line width w
float rect_line(vec2 p, vec2 c, vec2 h, float w) {
	vec2 d = abs(p - c) - h;
	float sd = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	float aa = fwidth(sd) * 1.2;
	return 1.0 - smoothstep(w * 0.5 - aa, w * 0.5 + aa, abs(sd));
}
float rect_fill(vec2 p, vec2 c, vec2 h) {
	vec2 d = abs(p - c) - h;
	float sd = length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
	float aa = fwidth(sd) * 1.2;
	return 1.0 - smoothstep(-aa, aa, sd);
}
float stripes(float t, float period) {
	float s = sin(t * 6.2831853 / period);
	float aa = fwidth(s) * 1.2;
	return smoothstep(-aa, aa, s);
}
