// Lights the models like the room they are in, hides what is behind something real, and cuts what is seen through a hole in the wall.
precision highp float;
varying vec3 v_place;
varying vec3 v_local;
varying vec3 v_look;
varying vec3 v_view;
varying vec3 v_normal;
varying vec4 v_colour;
varying float v_matter;
uniform sampler2D u_depth;  // ar_depth_get_surface, or the drawn room's: millimetres = r * 256 + g (bytes), b = known
uniform vec4 u_proj;        // projection elements 0, 5, 8, 9
uniform vec4 u_hide;        // 1: look at u_depth; tolerance in metres; 1: the sun comes through the drawn room's window, 2: not at all; 1: this is the sky
uniform vec4 u_sun;         // towards it; w: haze per metre
uniform vec4 u_sunc;        // its colour; w: seconds
uniform vec4 u_sky;         // the light from above
uniform vec4 u_low;         // the light from below
uniform vec4 u_hazec;
uniform vec4 u_tint;        // times the colour; w: glow
uniform vec4 u_lamp[4];     // where; how strong
uniform vec4 u_lampc[4];
uniform vec4 u_gate;        // a hole in a wall that looks along +z: its middle and size (0: none)
uniform vec4 u_gatek;       // 1: only what is seen through it, 2: what comes out of it too
float hash(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float noise(vec3 x) {
    vec3 i = floor(x);
    vec3 f = fract(x);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(hash(i), hash(i + vec3(1.0, 0.0, 0.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 0.0)), hash(i + vec3(1.0, 1.0, 0.0)), f.x), f.y),
               mix(mix(hash(i + vec3(0.0, 0.0, 1.0)), hash(i + vec3(1.0, 0.0, 1.0)), f.x), mix(hash(i + vec3(0.0, 1.0, 1.0)), hash(i + vec3(1.0, 1.0, 1.0)), f.x), f.y), f.z);
}
float fbm(vec3 p) { return noise(p) * 0.52 + noise(p * 2.03 + 3.1) * 0.27 + noise(p * 4.1 + 7.7) * 0.14 + noise(p * 8.3 + 1.3) * 0.07; }
bool ar_hidden(vec3 view) {
    vec2 ndc = vec2(view.x * u_proj.x + view.z * u_proj.z, view.y * u_proj.y + view.z * u_proj.w) / -view.z;
    vec4 d = texture2D(u_depth, vec2(ndc.x * 0.5 + 0.5, 0.5 - ndc.y * 0.5));
    float metres = (floor(d.r * 255.0 + 0.5) * 256.0 + floor(d.g * 255.0 + 0.5)) * 0.001;
    return d.b > 0.5 && metres + u_hide.y < -view.z;
}
float hole(vec2 p) { float a = atan(p.y, p.x); return 0.60 * (1.0 + 0.07 * sin(3.0 * a + 1.0) + 0.06 * sin(5.0 * a + 2.0) + 0.04 * sin(8.0 * a)) + 0.015; }
vec3 film(vec3 c) { c *= 1.05; c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14); return pow(clamp(c, 0.0, 1.0), vec3(0.4545)); }
vec3 sky() {        // a valley in the morning: seen through the hole
    vec3 d = normalize(v_look);
    float y = d.y;
    vec3 c = mix(vec3(1.05, 0.92, 0.66), vec3(0.22, 0.52, 0.86), smoothstep(-0.02, 0.42, y));
    float s = max(dot(d, normalize(vec3(-0.45, 0.30, -1.0))), 0.0);
    c += vec3(1.0, 0.72, 0.36) * (0.5 * pow(s, 12.0) + 2.5 * pow(s, 260.0));
    float k = fbm(vec3(d.xy / max(abs(d.z), 0.1) * vec2(2.4, 5.0) + u_sunc.w * 0.01, 1.0));
    c = mix(c, vec3(1.15, 1.02, 0.92), smoothstep(0.50, 0.78, k) * smoothstep(0.02, 0.25, y) * 0.8);
    float x = d.x / max(-d.z, 0.1);
    for (int i = 0; i < 3; i++) {
        float f = float(i);
        float h = 0.20 - 0.055 * f + 0.15 * (fbm(vec3(x * (1.6 + f * 1.3) + f * 7.0, f, 0.5)) - 0.5);
        vec3 m = mix(vec3(0.60, 0.74, 0.76), vec3(0.16, 0.36, 0.20), f * 0.5);
        c = mix(c, mix(m, vec3(0.95, 0.90, 0.70), smoothstep(h, h - 0.20, y) * 0.55), smoothstep(h + 0.003, h - 0.003, y));
    }
    float w = abs(x - 0.235 - 0.006 * sin(y * 40.0));        // a waterfall
    c = mix(c, vec3(1.0, 1.02, 1.02) * (0.85 + 0.3 * noise(vec3(x * 160.0, y * 26.0 + u_sunc.w * 2.6, 0.0))), smoothstep(0.016, 0.010, w) * smoothstep(0.115, 0.10, y) * smoothstep(-0.10, -0.06, y));
    return c;
}
void main() {
    if (u_gate.w > 0.0) {
        vec3 eye = v_place - v_look;
        if (u_gatek.x < 1.5 || v_place.z < u_gate.z) {
            vec2 h = (eye + v_look * ((u_gate.z - eye.z) / v_look.z)).xy - u_gate.xy;
            if (v_place.z > u_gate.z || length(h) > hole(h / u_gate.w) * u_gate.w) discard;
        }
    }
    if (u_hide.x > 0.5 && ar_hidden(v_view)) discard;
    if (u_hide.w > 0.5) { gl_FragColor = vec4(film(sky()), 1.0); return; }
    vec3 n = normalize(v_normal);
    vec3 e = -normalize(v_look);
    vec3 c = v_colour.rgb * u_tint.rgb;
    float shade = v_colour.a;
    float m = v_matter;
    float gloss = 0.05;
    float tight = 18.0;
    float mirror = 0.0;
    float through = 0.0;
    vec3 p = v_local;
    if (m < 0.5) gloss = 0.10;
    else if (m < 1.5) { c *= 0.75 + 0.5 * noise(v_place * 9.0); through = 0.6; }
    else if (m < 2.5) { c *= 0.68 + 0.4 * fbm(p * 18.0) + 0.24 * noise(p * 190.0); n = normalize(n + 0.25 * (vec3(noise(p * 60.0), noise(p * 60.0 + 9.0), noise(p * 60.0 + 21.0)) - 0.5)); }
    else if (m < 3.5) {     // scales
        vec2 u = vec2(atan(p.y, p.x) * 5.0, p.z * 62.0);
        float row = floor(u.y);
        vec2 f = vec2(fract(u.x * 2.0 + 0.5 * mod(row, 2.0)) - 0.5, fract(u.y));
        float s = length(vec2(f.x * 1.1, f.y - 0.1));
        float k = smoothstep(0.10, 0.24, p.z) * smoothstep(4.0, 2.0, length(v_look));     // the head is smooth, and from far away one does not see them
        c *= mix(1.0, 0.80 + 0.45 * smoothstep(0.75, 0.15, s), k);
        gloss = mix(0.14, 0.22 * smoothstep(0.9, 0.2, s), k);
        tight = 26.0;
    }
    else if (m < 4.5) { mirror = 0.6; gloss = 0.9; tight = 50.0; }
    else if (m < 5.5) { gl_FragColor = vec4(film(c * (1.4 + max(u_tint.w, 0.0))), 1.0); return; }
    else if (m < 6.5) { through = 0.9; gloss = 0.15; }
    else { gloss = 0.20; tight = 46.0; mirror = 0.04; }
    vec3 s = u_sun.xyz;
    float face = dot(n, s);
    float lit = 1.0;
    if (u_hide.z > 1.5) lit = 0.12;
    else if (u_hide.z > 0.5) {   // where the drawn room's window lets the sun in
        vec2 b = v_place.xz - s.xz / s.y * (v_place.y - 1.6) - vec2(-0.45, 0.1);
        lit = smoothstep(0.66, 0.52, max(abs(b.x - 0.05) * 0.8, abs(b.y + 0.45) * 0.72)) * 0.9 + 0.1;
    }
    vec3 light = mix(u_low.rgb, u_sky.rgb, 0.5 + 0.5 * n.y) * (0.25 + 0.75 * shade);
    light += u_sunc.rgb * lit * (max(face, 0.0) + through * max(-face, 0.0) * 0.7) * (0.35 + 0.65 * shade);
    vec3 shine = u_sunc.rgb * lit * step(0.0, face) * pow(max(dot(n, normalize(s + e)), 0.0), tight) * gloss * tight * 0.06;
    for (int i = 0; i < 4; i++) {
        vec3 w = u_lamp[i].xyz - v_place;
        float r = length(w);
        w /= max(r, 0.001);
        vec3 k = u_lampc[i].rgb * u_lamp[i].w / (0.08 + r * r);
        light += k * (0.15 + 0.85 * max(dot(n, w), 0.0) + through * max(-dot(n, w), 0.0)) * (0.3 + 0.7 * shade);
        shine += k * pow(max(dot(n, normalize(w + e)), 0.0), tight) * gloss * 1.2;
    }
    float rim = pow(1.0 - max(dot(n, e), 0.0), 3.5);
    vec3 r = reflect(-e, n);
    vec3 back = mix(u_low.rgb, u_sky.rgb * 1.5, smoothstep(-0.3, 0.5, r.y)) + u_sunc.rgb * 0.35 * pow(max(dot(r, s), 0.0), 6.0);
    vec3 o = c * light * (1.0 - mirror) + (mirror > 0.5 ? c * 1.5 : vec3(1.0)) * back * mirror * (0.4 + 0.6 * shade) + back * rim * (0.20 + gloss * 0.5) * shade + shine * (mirror > 0.5 ? c * 1.5 : vec3(1.0)) + c * max(u_tint.w, 0.0);
    o = mix(o, u_hazec.rgb, 1.0 - exp(-max(length(v_look) - 2.0, 0.0) * u_sun.w));
    gl_FragColor = vec4(film(o), 1.0);
}
