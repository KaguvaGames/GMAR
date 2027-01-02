// The page "A world on your table", worked out for every point of the picture: no models, no pictures.
// u_mode.x = 0: the pretend room of the desktop, with its table where GMAR's simulated table is. 1: the island,
// with alpha, over that room; 2: over a real camera (it brings its own shadow).
precision highp float;
varying vec2 v_uv;
uniform vec4 u_mode;    // which picture, seconds, width / height of the picture, night (0..1)
uniform vec4 u_pos;     // the camera in the world, metres
uniform vec4 u_right;   // its axes; w: elements 0 and 5 of the projection, 8 and 9 in u_grow
uniform vec4 u_up;
uniform vec4 u_back;
uniform vec4 u_place;   // where the island stands, metres; w: metres of its radius
uniform vec4 u_spin;    // cosine and sine of its turn; the ring that looks for a place (0..1); the light of the real room
uniform vec4 u_grow;    // the sea, the land, the houses and trees (0..1); the projection's element 9
uniform vec4 u_phone;   // the phone's screen in the picture: middle and half size (0..1); outside it only the room exists

float hash(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float noise(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}
mat2 turn(float a) { float c = cos(a); float s = sin(a); return mat2(c, -s, s, c); }
float box(vec3 p, vec3 b, float r) { vec3 q = abs(p) - b + r; return length(max(q, 0.0)) + min(max(q.x, max(q.y, q.z)), 0.0) - r; }
float ball(vec3 p, vec3 r) { float k = length(p / r); return k * (k - 1.0) / max(length(p / (r * r)), 0.0001); }
float rod(vec3 p, vec3 a, vec3 b, float r) { vec3 q = p - a; vec3 d = b - a; return length(q - d * clamp(dot(q, d) / dot(d, d), 0.0, 1.0)) - r; }
float horn(vec3 p, vec3 a, vec3 b, float r1, float r2) { vec3 q = p - a; vec3 d = b - a; float h = clamp(dot(q, d) / dot(d, d), 0.0, 1.0); return (length(q - d * h) - mix(r1, r2, h)) * 0.9; }
float can(vec3 p, float r, float h) { vec2 d = vec2(length(p.xz) - r, abs(p.y) - h); return min(max(d.x, d.y), 0.0) + length(max(d, 0.0)); }
float ring(vec3 p, float r, float w) { return length(vec2(length(p.xy) - r, p.z)) - w; }
float soft(float a, float b, float k) { float h = max(k - abs(a - b), 0.0) / k; return min(a, b) - h * h * k * 0.25; }

vec2 best;
void add(float d, float m) { if (d < best.x) best = vec2(d, m); }

// ---------------------------------------------------------------- the room, metres
// 1 table, 2 mug, 3 coffee, 4 books, 5 books' paper, 6 chair, 7 cushion, 8 pot, 9 leaves, 10 lamp foot, 11 lamp shade, 12 shelf, 13 frame, 14 pencil
vec2 room_map(vec3 p) {
    best = vec2(9.0, 0.0);
    vec3 q = p - vec3(0.6, 0.0, -1.0);
    add(box(q - vec3(0.0, 0.675, 0.0), vec3(0.40, 0.025, 0.25), 0.008), 1.0);
    add(box(q - vec3(0.0, 0.615, 0.0), vec3(0.36, 0.035, 0.21), 0.004), 1.0);
    add(horn(vec3(abs(q.x), q.y, abs(q.z)), vec3(0.34, 0.60, 0.19), vec3(0.37, 0.0, 0.22), 0.024, 0.014), 1.0);
    vec3 m = p - vec3(0.925, 0.748, -0.83);
    if (length(m) < 0.16) {
        float d = max(can(m, 0.040, 0.046) - 0.002, -can(m - vec3(0.0, 0.012, 0.0), 0.034, 0.046));
        d = min(d, ring(m - vec3(0.040, 0.0, 0.0), 0.024, 0.006));
        add(d, 2.0);
        add(can(m + vec3(0.0, 0.010, 0.0), 0.035, 0.036), 3.0);
    }
    vec3 b = p - vec3(0.285, 0.70, -1.16);
    b.xz = turn(0.25) * b.xz;
    add(box(b - vec3(0.0, 0.016, 0.0), vec3(0.070, 0.015, 0.050), 0.003), 4.0);
    add(box(b - vec3(0.004, 0.016, 0.003), vec3(0.069, 0.011, 0.049), 0.001), 5.0);
    b.xz = turn(-0.5) * b.xz;
    add(box(b - vec3(0.0, 0.044, 0.0), vec3(0.060, 0.012, 0.044), 0.003), 4.5);
    add(box(b - vec3(0.004, 0.044, 0.003), vec3(0.059, 0.009, 0.043), 0.001), 5.0);
    // an armchair, a plant and a lamp behind the table
    vec3 c = p - vec3(-0.62, 0.0, -1.45);
    c.xz = turn(-0.6) * c.xz;
    add(box(c - vec3(0.0, 0.26, 0.0), vec3(0.40, 0.16, 0.36), 0.07), 6.0);
    add(box(c - vec3(0.0, 0.58, -0.30), vec3(0.40, 0.34, 0.11), 0.10), 6.0);
    add(box(vec3(abs(c.x), c.yz) - vec3(0.40, 0.42, 0.02), vec3(0.09, 0.19, 0.36), 0.08), 6.0);
    add(box(c - vec3(0.0, 0.45, 0.05), vec3(0.30, 0.07, 0.31), 0.06), 7.0);
    vec3 g = p - vec3(1.45, 0.0, -1.62);
    add(horn(g, vec3(0.0, 0.03, 0.0), vec3(0.0, 0.26, 0.0), 0.12, 0.17), 8.0);
    float a = atan(g.z, g.x);
    float k = floor(a / 0.8976 + 0.5) * 0.8976;
    vec3 l = g - vec3(0.0, 0.35, 0.0);
    l.xz = turn(k) * l.xz;
    float up = 0.45 + 0.35 * hash(vec2(k, 1.0));
    float along = clamp(l.x / 0.42, 0.0, 1.0);
    add((length(vec3(l.x - clamp(l.x, 0.0, 0.42), l.y - up * 1.9 * along * (1.0 - 0.45 * along), l.z * 0.8)) - 0.07 * sin(3.1416 * min(along * 0.92 + 0.08, 1.0))) * 0.5, 9.0);
    vec3 t = p - vec3(0.12, 0.0, -1.72);
    add(can(t - vec3(0.0, 0.015, 0.0), 0.14, 0.012), 10.0);
    add(can(t - vec3(0.0, 0.70, 0.0), 0.010, 0.70), 10.0);
    add(max(abs(length(t.xz) - mix(0.19, 0.12, (t.y - 1.30) / 0.24)) - 0.004, abs(t.y - 1.42) - 0.12) * 0.8, 11.0);
    // a shelf with books, and two pictures
    vec3 s = p - vec3(0.95, 1.36, -1.90);
    add(box(s, vec3(0.42, 0.014, 0.10), 0.003), 12.0);
    float n = clamp(floor(s.x / 0.045), -7.0, 2.0);
    float tall = 0.09 + 0.035 * hash(vec2(n, 3.0));
    add(box(s - vec3(n * 0.045 + 0.0225, 0.016 + tall, 0.0), vec3(0.020, tall, 0.075), 0.003), 4.0 + 0.9 * hash(vec2(n, 8.0)));
    add(ball(s - vec3(0.27, 0.075, 0.0), vec3(0.062, 0.062, 0.062)), 2.0);
    add(box(p - vec3(1.52, 1.62, -1.985), vec3(0.17, 0.23, 0.012), 0.003), 13.0);
    return best;
}
vec3 room_colour(vec3 p, float id, vec3 n) {
    if (id < 1.5) { float g = noise(vec2(p.x * 5.0 + 2.0 * noise(p.xz * 7.0), p.z * 60.0)); return mix(vec3(0.30, 0.13, 0.050), vec3(0.43, 0.21, 0.085), g); }
    if (id < 2.5) return p.y < 0.735 ? vec3(0.75, 0.72, 0.66) : vec3(0.10, 0.34, 0.42);
    if (id < 3.5) return vec3(0.09, 0.035, 0.015);
    if (id < 4.95) { float k = fract(id) * 5.0; return k < 1.0 ? vec3(0.55, 0.10, 0.08) : (k < 2.0 ? vec3(0.10, 0.25, 0.38) : (k < 3.0 ? vec3(0.70, 0.45, 0.10) : (k < 4.0 ? vec3(0.12, 0.32, 0.20) : vec3(0.60, 0.55, 0.45)))); }
    if (id < 5.5) return vec3(0.75, 0.70, 0.58);
    if (id < 6.5) return vec3(0.07, 0.22, 0.24) * (0.8 + 0.4 * noise(p.xy * 160.0));
    if (id < 7.5) return vec3(0.09, 0.28, 0.30) * (0.8 + 0.4 * noise(p.xz * 160.0));
    if (id < 8.5) return vec3(0.62, 0.30, 0.18);
    if (id < 9.5) return mix(vec3(0.05, 0.20, 0.05), vec3(0.16, 0.42, 0.10), clamp(p.y - 0.3, 0.0, 1.0));
    if (id < 10.5) return vec3(0.35, 0.25, 0.10);
    if (id < 11.5) return vec3(0.85, 0.72, 0.50);
    if (id < 12.5) return vec3(0.34, 0.17, 0.07);
    vec2 u = (p.xy - vec2(1.52, 1.62)) / vec2(0.17, 0.23);
    if (max(abs(u.x), abs(u.y)) > 0.9) return vec3(0.12, 0.07, 0.04);
    if (max(abs(u.x), abs(u.y)) > 0.68) return vec3(0.75, 0.72, 0.66);
    return u.y < 0.25 * sin(u.x * 4.0) - 0.15 ? vec3(0.10, 0.30, 0.32) : (length(u - vec2(0.2, 0.28)) < 0.2 ? vec3(0.9, 0.45, 0.12) : vec3(0.80, 0.62, 0.42));
}
// the four corners that a surface's direction is measured from
vec3 corner(float k) { return k < 0.5 ? vec3(1.0, -1.0, -1.0) : (k < 1.5 ? vec3(-1.0, -1.0, 1.0) : (k < 2.5 ? vec3(-1.0, 1.0, -1.0) : vec3(1.0, 1.0, 1.0))); }

// One loop for everything that asks room_map: the way to the surface, its direction, how open it is, and its shadow. With a loop for each, Windows
// browsers need minutes to translate this shader.
vec3 room(vec3 ro, vec3 rd, float inside) {
    float t = 0.05;
    float id = 0.0;
    float job = 0.0;        // 0 on the way, 1 direction, 2 openness, 3 shadow
    float k = 0.0;
    float f = rd.y < 0.0 ? -ro.y / rd.y : 99.0;
    float w = rd.z < 0.0 ? (-2.0 - ro.z) / rd.z : 99.0;
    float rx = abs(rd.x) < 0.0001 ? 0.0001 : rd.x;
    float s = (sign(rx) * 2.0 - ro.x) / rx;
    vec3 sun = normalize(vec3(-0.62, 0.70, 0.45));
    vec3 p = ro + rd * t;
    vec3 n = vec3(0.0);
    float ao = 1.0;
    float sh = 1.0;
    float st = 0.02;
    vec3 q = p;
    for (int i = 0; i < 106; i++) {
        vec2 h = room_map(q);
        if (job < 0.5) {
            if (h.x < 0.0008 * t) { id = h.y; job = 1.0; p = q; q = p + corner(0.0) * 0.0012; }
            else {
                t += h.x * 0.9;
                if (t > 5.0 || i > 79) {        // nothing in the way: the floor, the back wall and the walls at the sides
                    t = min(f, min(w, s));
                    p = ro + rd * t;
                    n = f < w && f < s ? vec3(0.0, 1.0, 0.0) : (w < s ? vec3(0.0, 0.0, 1.0) : vec3(-sign(rd.x), 0.0, 0.0));
                    job = 2.0;
                    k = 1.0;
                    q = p + n * 0.035;
                } else q = ro + rd * t;
            }
        } else if (job < 1.5) {
            n += corner(k) * h.x;
            k += 1.0;
            q = p + corner(k) * 0.0012;
            if (k > 3.5) { n = normalize(n); job = 2.0; k = 1.0; q = p + n * 0.035; }
        } else if (job < 2.5) {
            ao -= (0.035 * k - min(h.x, 0.035 * k)) * 3.2 / k;
            k += 1.0;
            q = p + n * 0.035 * k;
            if (k > 4.5) { job = 3.0; q = p + n * 0.004 + sun * st; }
        } else {
            sh = min(sh, 9.0 * h.x / st);
            st += clamp(h.x, 0.02, 0.12);
            q = p + n * 0.004 + sun * st;
            if (sh < 0.02) break;
        }
    }
    vec3 c;
    float gloss = 0.0;
    if (id > 0.5) {
        c = room_colour(p, id, n);
        gloss = id < 3.5 ? 0.35 : 0.05;
    } else {
        if (f < w && f < s) {
            float plank = floor(p.z / 0.12);
            vec2 g = vec2(p.x + 0.7 * hash(vec2(plank, 2.0)), p.z);
            c = mix(vec3(0.34, 0.19, 0.095), vec3(0.50, 0.30, 0.16), noise(vec2(g.x * 3.0, g.y * 70.0)) * 0.6 + 0.4 * hash(vec2(plank, floor(g.x / 0.9))));
            c *= 0.65 + 0.35 * smoothstep(0.0, 0.004, min(abs(fract(p.z / 0.12) - 0.5) * -0.12 + 0.06, abs(fract(g.x / 0.9) - 0.5) * -0.9 + 0.45));
            float r = length((p.xz - vec2(0.45, -0.75)) / vec2(1.05, 0.75));
            if (r < 1.0) c = mix(vec3(0.60, 0.50, 0.38), r > 0.9 || (r > 0.68 && r < 0.74) ? vec3(0.50, 0.13, 0.08) : vec3(0.62, 0.52, 0.40), 0.9) * (0.75 + 0.4 * noise(p.xz * 230.0));
        } else {
            float x = w < s ? p.x : p.z;
            vec2 k = vec2(fract(x * 5.0) - 0.5, fract(p.y * 5.0 + 0.5 * floor(x * 5.0)) - 0.5);
            c = vec3(0.50, 0.40, 0.27) * (0.92 + 0.16 * smoothstep(0.02, 0.0, abs(abs(k.x) + abs(k.y) - 0.18) - 0.012));
            if (p.y < 0.80) { c = vec3(0.36, 0.34, 0.27) * (0.72 + 0.28 * smoothstep(0.0, 0.006, abs(fract(x / 0.16) - 0.5) * -0.16 + 0.08)); }
            if (abs(p.y - 0.81) < 0.022 || p.y < 0.10) c = vec3(0.62, 0.58, 0.48);
        }
    }
    float day = 1.0 - u_mode.w;
    ao = clamp(ao, 0.15, 1.0);
    sh = clamp(sh, 0.0, 1.0);
    vec2 beam = p.xz - sun.xz / sun.y * (p.y - 1.6) - vec2(-0.45, 0.1);     // the sun comes through a window
    float pane = smoothstep(0.62, 0.55, max(abs(beam.x - 0.05) * 0.8, abs(beam.y + 0.45) * 0.72)) * smoothstep(0.016, 0.03, min(abs(beam.x - 0.05), abs(beam.y + 0.45)));
    vec3 light = vec3(0.50, 0.55, 0.62) * (0.55 + 0.45 * n.y) * mix(0.035, 0.80, day) + vec3(0.36, 0.30, 0.22) * day;
    light += vec3(3.1, 2.4, 1.6) * max(dot(n, sun), 0.0) * sh * pane * day;
    vec3 v = vec3(0.12, 1.40, -1.72) - p;
    float reach = dot(v, v);
    light += vec3(1.0, 0.60, 0.26) * mix(0.10, 0.36, u_mode.w) * (max(dot(n, normalize(v)), 0.0) * 0.7 + 0.3) / (0.25 + reach);
    if (id > 10.6 && id < 11.6) light += vec3(2.0, 1.4, 0.8) * mix(0.25, 1.6, u_mode.w);
    // what the island does to the table: a shadow under it, and its lights at night
    vec3 g = p - u_place.xyz;
    float r = length(g) / u_place.w;
    float is = u_grow.x * inside;
    light *= 1.0 - is * 0.62 * smoothstep(1.22, 0.92, length(g.xz + vec2(-0.02, 0.012)) / u_place.w) * step(abs(g.y), 0.02);
    light += (vec3(0.10, 0.42, 0.55) + vec3(0.8, 0.45, 0.15) * u_grow.z) * is * u_mode.w * 0.85 / (0.35 + r * r);
    vec3 col = c * light * ao;
    col += gloss * pow(max(dot(reflect(rd, n), sun), 0.0), 40.0) * sh * pane * day * vec3(1.0, 0.8, 0.6) + gloss * 0.12 * pow(1.0 + dot(rd, n), 4.0) * light;
    return col;
}

// ---------------------------------------------------------------- the island; its radius is 1, the table is y = 0
float land(vec2 p) {
    float r = length(p * vec2(1.0, 1.08));
    float h = 0.30 * smoothstep(0.86, 0.10, r + 0.26 * (noise(p * 3.6 + 4.0) - 0.5));
    vec2 m = p - vec2(-0.20, -0.26);
    float k = max(1.0 - length(m) / 0.50, 0.0);
    h += 0.60 * k * k * (3.0 - 2.0 * k) * 0.88 - 0.42 * k * k * (1.0 - k) * abs(sin(atan(m.y, m.x) * 3.0 + 2.2 * noise(p * 8.0))) + 0.05 * k * noise(p * 15.0);
    float v = smoothstep(0.34, 0.16, length(p - vec2(0.30, 0.25)));         // the village stands on level ground
    h = mix(h, 0.165, v);
    return h - 0.02;
}
const float SEA = 0.085;
float lift(float g) { return g < 0.001 ? 0.0 : 1.0 + 0.9 * exp(-5.0 * g) * sin(9.0 * g - 1.5708); }     // grows a little too reach, and comes back

// 1 sea, 2 land, 3 leaves, 4 walls, 5 roofs, 6 lighthouse, 7 lamp, 8 wood, 9 sails, 10 boat, 11 balloon, 12 basket, 13 cloud, 14 whale, 15 windmill
void house(vec3 p, vec2 at, float turned, vec3 s, float up) {
    vec3 q = p - vec3(at.x, 0.145, at.y);
    if (dot(q, q) > 0.06) return;
    q.xz = turn(turned) * q.xz;
    q /= up;
    add((box(q - vec3(0.0, s.y, 0.0), s, 0.002)) * up, 4.0);
    vec2 r = vec2(abs(q.x), q.y - s.y * 2.0);
    add(max(max(dot(r, vec2(0.68, 0.733)) - 0.030 - (s.x - 0.034) * 0.68, -r.y), abs(q.z) - s.z - 0.006) * up, 5.0);
    add(box(q - vec3(s.x * 0.5, s.y * 2.0 + 0.030, s.z * 0.4), vec3(0.006, 0.022, 0.006), 0.001) * up, 6.2);
}
vec2 isle(vec3 p) {
    best = vec2(9.0, 0.0);
    float T = u_mode.y;
    float g = lift(u_grow.y);
    float sea = min(u_grow.x, 1.0);
    float wave = 0.004 * sin(p.x * 23.0 + T * 2.0) * sin(p.z * 19.0 - T * 1.7);
    add(can(p - vec3(0.0, SEA * 0.5, 0.0), sea * 0.98, (SEA * 0.5 + wave) * step(0.01, sea)) - 0.012, 1.0);
    float r = length(p.xz);
    if (g > 0.01 && r < 1.0) {
        float h = land(p.xz) * g;
        add((p.y - h) * 0.50, 2.0);
        // trees: one in each cell of a grid
        vec2 id = floor(p.xz / 0.095);
        vec2 at = (id + 0.5 + 0.42 * (vec2(hash(id), hash(id + 7.7)) - 0.5)) * 0.095;
        float ground = land(at);
        float grown = clamp(u_grow.z * 2.0 - hash(id + 3.1), 0.0, 1.0);
        if (grown > 0.01 && ground > 0.115 && ground < 0.36 && hash(id + 1.9) > 0.28 && length(at - vec2(0.30, 0.25)) > 0.21 && length(at - vec2(-0.22, 0.42)) > 0.09) {
            float s = lift(grown) * (0.75 + 0.5 * hash(id + 5.5));
            vec3 q = (p - vec3(at.x, ground * g, at.y)) / max(s, 0.05);
            q.x += 0.05 * q.y * sin(T * 1.7 + at.x * 9.0);
            float d = min(horn(q, vec3(0.0, 0.030, 0.0), vec3(0.0, 0.085, 0.0), 0.030, 0.003), horn(q, vec3(0.0, 0.065, 0.0), vec3(0.0, 0.118, 0.0), 0.023, 0.001));
            add(min(d, rod(q, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.03, 0.0), 0.007)) * s * 0.8, 3.0 + 0.8 * hash(id));
        }
    }
    float up = lift(clamp(u_grow.z * 1.4 - 0.2, 0.0, 1.0));
    if (up > 0.02) {
        house(p, vec2(0.24, 0.16), 0.3, vec3(0.034, 0.028, 0.045), up);
        house(p, vec2(0.38, 0.19), -0.7, vec3(0.034, 0.024, 0.040), up);
        house(p, vec2(0.21, 0.31), 1.2, vec3(0.032, 0.025, 0.042), up);
        house(p, vec2(0.36, 0.34), 0.1, vec3(0.036, 0.034, 0.038), up);
        house(p, vec2(0.45, 0.28), 0.9, vec3(0.028, 0.022, 0.034), up);
        // the lighthouse on its rock
        vec3 q = p - vec3(0.72, 0.06, -0.30);
        if (length(q.xz) < 0.25) {
            add(ball(q, vec3(0.11, 0.075, 0.10)), 2.5);
            add(horn(q, vec3(0.0, 0.04, 0.0), vec3(0.0, 0.04 + 0.27 * up, 0.0), 0.040, 0.024), 6.0);
            add(can(q - vec3(0.0, 0.05 + 0.27 * up, 0.0), 0.036, 0.004), 5.5);
            add(can(q - vec3(0.0, 0.075 + 0.27 * up, 0.0), 0.017, 0.022), 7.0);
            add(horn(q, vec3(0.0, 0.10 + 0.27 * up, 0.0), vec3(0.0, 0.135 + 0.27 * up, 0.0), 0.027, 0.002), 5.0);
        }
        // the windmill
        q = p - vec3(-0.22, 0.17, 0.42);
        if (length(q) < 0.35) {
            q /= up;
            add(horn(q, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.15, 0.0), 0.045, 0.030) * up, 15.0);
            add(horn(q, vec3(0.0, 0.16, 0.0), vec3(0.0, 0.20, 0.0), 0.035, 0.003) * up, 5.0);
            vec3 w = q - vec3(0.0, 0.155, 0.048);
            w.xy = turn(T * 1.1) * w.xy;
            w.xy = abs(w.x) > abs(w.y) ? w.xy * sign(w.x) : vec2(w.y, -w.x) * sign(w.y);
            add(rod(w, vec3(0.0, 0.0, 0.0), vec3(0.135, 0.0, 0.0), 0.004) * up, 8.0);
            add(box(w - vec3(0.085, 0.016, 0.0), vec3(0.048, 0.015, 0.002), 0.001) * up, 9.0);
        }
        // a boat sails round
        float a = T * 0.24 + 1.2;
        q = p - vec3(cos(a) * 0.80, SEA + 0.012 + 0.004 * sin(T * 2.3), sin(a) * 0.80);
        if (length(q) < 0.25) {
            q.xz = turn(a + 1.5708) * q.xz;
            q.xy = turn(0.07 * sin(T * 1.9)) * q.xy;
            q /= up;
            add(max(ball(q - vec3(0.0, 0.014, 0.0), vec3(0.075, 0.030, 0.028)), q.y - 0.016) * up, 10.0);
            add(rod(q, vec3(0.0, 0.0, 0.0), vec3(0.0, 0.135, 0.0), 0.003) * up, 8.0);
            vec3 s = q - vec3(0.004, 0.075, 0.018 * (1.0 - pow(abs(q.x * 14.0), 2.0)) * 0.6);
            add(max(max(abs(s.z) - 0.002, dot(s.xy, vec2(0.80, 0.60)) - 0.034), max(-s.x, -s.y - 0.048)) * 0.8 * up, 9.0);
            add(max(max(abs(s.z) - 0.002, dot(vec2(-s.x, s.y), vec2(0.86, 0.51)) - 0.026), max(s.x + 0.008, -s.y - 0.044)) * 0.8 * up, 9.0);
        }
        // a balloon
        a = -T * 0.17 + 0.4;
        q = p - vec3(cos(a) * 0.62, 0.74 + 0.03 * sin(T * 0.8), sin(a) * 0.62);
        if (length(q) < 0.4) {
            q /= up;
            add(soft(ball(q, vec3(0.105, 0.110, 0.105)), horn(q, vec3(0.0, -0.05, 0.0), vec3(0.0, -0.125, 0.0), 0.065, 0.026), 0.04) * up, 11.0);
            add(box(q + vec3(0.0, 0.185, 0.0), vec3(0.020, 0.016, 0.020), 0.004) * up, 12.0);
            add(rod(vec3(abs(q.x), q.y, abs(q.z)), vec3(0.018, -0.17, 0.018), vec3(0.018, -0.12, 0.018), 0.0015) * up, 8.0);
        }
        // clouds round the mountain
        for (int i = 0; i < 3; i++) {
            float k = float(i);
            a = T * 0.10 + k * 2.2;
            q = p - vec3(-0.20 + cos(a) * 0.42, 0.62 + 0.09 * sin(k * 2.0), -0.26 + sin(a) * 0.36);
            if (length(q) < 0.3) {
                float d = ball(q, vec3(0.105, 0.036, 0.055));
                d = soft(d, ball(q - vec3(0.035, 0.030, 0.0), vec3(0.055, 0.045, 0.045)), 0.03);
                d = soft(d, ball(q - vec3(-0.040, 0.020, 0.012), vec3(0.045, 0.036, 0.040)), 0.03);
                add(d * up + (1.0 - min(up, 1.0)) * 0.1, 13.0);
            }
        }
        // now and then a whale jumps
        float j = fract(T / 6.5) * 6.5;
        if (j < 1.7) {
            float x = j / 1.7;
            q = p - vec3(-0.12 + 0.34 * x, SEA - 0.13 + 0.92 * x * (1.0 - x), 0.80 - 0.06 * x);
            if (length(q) < 0.35) {
                q.xy = turn(1.15 - 2.3 * x) * q.xy;
                float d = ball(q, vec3(0.115, 0.050, 0.046));
                d = soft(d, horn(q, vec3(-0.06, 0.0, 0.0), vec3(-0.150, 0.020, 0.0), 0.030, 0.010), 0.04);
                d = soft(d, ball(vec3(q.x + 0.168, q.y - 0.024, abs(q.z) - 0.030), vec3(0.020, 0.006, 0.036)), 0.02);
                d = soft(d, ball(vec3(q.x - 0.02, q.y + 0.034, abs(q.z) - 0.050), vec3(0.030, 0.007, 0.026)), 0.012);
                add(d * 0.9, 14.0);
            }
        }
    }
    return best;
}
vec3 isle_colour(vec3 p, float id, vec3 n, inout vec3 glow) {
    float T = u_mode.y;
    float night = u_mode.w;
    if (id < 1.5) {
        float h = SEA - land(p.xz) * lift(u_grow.y);
        float foam = smoothstep(0.62, 0.85, 0.62 * noise(p.xz * vec2(24.0, 38.0) + vec2(T * 0.5, -T * 0.3)) + 0.75 * smoothstep(0.022, 0.0, h) + 0.22 * sin(h * 190.0 - T * 2.2) * smoothstep(0.075, 0.01, h));
        vec3 c = mix(vec3(0.03, 0.44, 0.44), vec3(0.008, 0.11, 0.30), smoothstep(0.0, 0.11, h));
        if (n.y < 0.5) c = mix(vec3(0.01, 0.20, 0.42), vec3(0.04, 0.50, 0.60), p.y / SEA);
        glow += c * night * 0.45;
        return mix(c, vec3(0.92), foam * 0.85 * step(0.5, n.y));
    }
    if (id < 2.9) {
        if (id > 2.4) return vec3(0.22, 0.20, 0.19) * (0.7 + 0.6 * noise(p.xz * 40.0 + p.y * 30.0));
        float h = p.y / max(lift(u_grow.y), 0.1);
        vec3 c = mix(vec3(0.68, 0.50, 0.26), vec3(0.090, 0.270, 0.045), smoothstep(0.108, 0.130, h + 0.012 * noise(p.xz * 30.0)));
        c = mix(c, vec3(0.20, 0.36, 0.06), 0.6 * noise(p.xz * 11.0) * smoothstep(0.12, 0.14, h));
        c = mix(c, vec3(0.21, 0.17, 0.15), smoothstep(0.74, 0.58, n.y) * smoothstep(0.12, 0.2, h));
        c = mix(c, vec3(0.93, 0.95, 1.0), smoothstep(0.42, 0.47, h + 0.06 * noise(p.xz * 22.0)) * smoothstep(0.22, 0.40, n.y));
        float path = abs(p.z - 0.25 - 0.05 * sin(p.x * 14.0));
        if (length(p.xz - vec2(0.36, 0.25)) < 0.24) c = mix(c, vec3(0.62, 0.46, 0.27), smoothstep(0.020, 0.012, path));
        return c * (0.88 + 0.2 * noise(p.xz * 90.0));
    }
    if (id < 3.9) return mix(vec3(0.03, 0.22, 0.09), vec3(0.16, 0.42, 0.10), (id - 3.0) * 1.2) * (0.75 + 0.5 * noise(p.xy * 150.0 + p.z * 90.0));
    if (id < 4.5) {
        vec2 w = abs(fract(vec2((p.x + p.z) * 22.0, (p.y - 0.150) * 21.0)) - 0.5);
        float lit = step(max(w.x, w.y), 0.22) * step(n.y, 0.5);
        glow += vec3(3.2, 1.7, 0.45) * lit * night;
        return mix(vec3(0.82, 0.74, 0.60), vec3(0.12, 0.18, 0.24), lit);
    }
    if (id < 5.4) return vec3(0.70, 0.16, 0.07) * (0.8 + 0.3 * step(0.5, fract(p.y * 110.0)));
    if (id < 5.9) return vec3(0.12, 0.13, 0.16);
    if (id < 6.9) return id > 6.1 ? vec3(0.45, 0.22, 0.16) : (fract((p.y - 0.10) * 9.5) < 0.5 ? vec3(0.78, 0.10, 0.07) : vec3(0.88, 0.86, 0.80));
    if (id < 7.5) { glow += vec3(3.0, 2.3, 1.1) * (0.35 + 1.6 * night); return vec3(1.0, 0.9, 0.6); }
    if (id < 8.5) return vec3(0.30, 0.16, 0.07);
    if (id < 9.5) return vec3(0.92, 0.87, 0.74);
    if (id < 10.5) return p.y > SEA + 0.018 ? vec3(0.85, 0.80, 0.68) : vec3(0.10, 0.30, 0.55);
    if (id < 11.5) {
        float a = -T * 0.17 + 0.4;
        float k = atan(p.z - sin(a) * 0.62, p.x - cos(a) * 0.62);
        glow += vec3(0.9, 0.30, 0.08) * night * (0.5 + 0.3 * sin(T * 7.0));
        k = floor(fract(k / 6.2832) * 12.0);
        return mod(k, 3.0) < 0.5 ? vec3(0.95, 0.62, 0.08) : (mod(k, 3.0) < 1.5 ? vec3(0.88, 0.20, 0.10) : vec3(0.93, 0.88, 0.76));
    }
    if (id < 12.5) return vec3(0.42, 0.24, 0.10);
    if (id < 13.5) return vec3(0.95, 0.96, 1.0);
    if (id < 14.5) return n.y < -0.25 ? vec3(0.75, 0.80, 0.84) : vec3(0.06, 0.16, 0.30);
    return vec3(0.86, 0.80, 0.70);
}

void main()
{
    vec2 ndc = vec2(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y * 2.0);
    vec3 v = vec3((ndc.x + u_mode.z) / u_right.w, (ndc.y + u_grow.w) / u_up.w, -1.0);
    vec3 rd = normalize(u_right.xyz * v.x + u_up.xyz * v.y + u_back.xyz * v.z);
    vec2 ph = abs(v_uv - u_phone.xy) - u_phone.zw;
    float inside = step(max(ph.x, ph.y), 0.0);
    vec4 result = vec4(0.0);
    if (u_mode.x < 0.5) {
        result = vec4(room(u_pos.xyz, rd, inside), 1.0);
        if (u_phone.z < 0.9) {       // the phone
            vec2 k = vec2(u_up.w / u_right.w, 1.0);
            vec2 q = max((abs(v_uv - u_phone.xy) - u_phone.zw) * k + 0.004, 0.0);
            float d = length(q) - 0.030;
            if (inside < 0.5) result.rgb = d < 0.0 ? mix(vec3(0.012), vec3(0.16, 0.17, 0.19), smoothstep(-0.007, -0.003, d)) : result.rgb * (0.50 + 0.2 * smoothstep(0.0, 0.10, d));
        }
    } else if (inside > 0.5) {
        // from the world to the island
        vec3 ro = (u_pos.xyz - u_place.xyz) / u_place.w;
        ro.xz = vec2(u_spin.x * ro.x - u_spin.y * ro.z, u_spin.y * ro.x + u_spin.x * ro.z);
        rd.xz = vec2(u_spin.x * rd.x - u_spin.y * rd.z, u_spin.y * rd.x + u_spin.x * rd.z);
        float table = rd.y < 0.0 ? -ro.y / rd.y : -1.0;
        if (u_spin.z > 0.01 && table > 0.0) {       // the ring that looks for a place
            vec2 q = (ro + rd * table).xz;
            float r = length(q);
            vec2 f = abs(fract(q * 5.0) - 0.5);
            float a = smoothstep(0.03, 0.0, abs(r - 1.0) - 0.012) + 0.55 * smoothstep(0.06, 0.02, 0.5 - max(f.x, f.y)) * smoothstep(1.0, 0.2, r);
            a += 0.8 * smoothstep(0.05, 0.0, abs(r - fract(u_mode.y * 0.8))) * step(r, 1.0) + 0.9 * step(r, 0.05);
            result = vec4(0.25, 1.4, 1.2, clamp(a, 0.0, 1.0) * u_spin.z);
        }
        float hit = -1.0;
        vec3 c = ro - vec3(0.0, 0.42, 0.0);
        float b = dot(c, rd);
        float s = b * b - dot(c, c) + 1.50;
        if (u_grow.x > 0.005 && s > 0.0) {
            float t = max(-b - sqrt(s), 0.02);
            float last = -b + sqrt(s);
            float id = 0.0;
            vec3 sun = normalize(vec3(-0.62, 0.70, 0.45));
            float day = 1.0 - u_mode.w;
            vec3 p = ro + rd * t;
            vec3 n = vec3(0.0);
            float ao = 1.0;
            float sh = 1.0;
            float st = 0.012;
            float job = 0.0;        // the same as in room: one loop for all
            float k = 0.0;
            vec3 q = p;
            for (int i = 0; i < 144; i++) {
                vec2 h = isle(q);
                if (job < 0.5) {
                    if (h.x < 0.0009 * t) {
                        p = q;
                        if (p.y < -0.002) break;
                        id = h.y;
                        job = 1.0;
                        q = p + corner(0.0) * 0.0018;
                    } else {
                        t += min(h.x * 0.85, 0.12);
                        if (t > last || i > 109) break;
                        q = ro + rd * t;
                    }
                } else if (job < 1.5) {
                    n += corner(k) * h.x;
                    k += 1.0;
                    q = p + corner(k) * 0.0018;
                    if (k > 3.5) { n = normalize(n); job = 2.0; k = 1.0; q = p + n * 0.022; }
                } else if (job < 2.5) {
                    ao -= (0.022 * k - min(h.x, 0.022 * k)) * 5.0 / k;
                    k += 1.0;
                    q = p + n * 0.022 * k;
                    if (k > 4.5) { job = 3.0; q = p + n * 0.004 + sun * st; }
                } else {
                    sh = min(sh, 11.0 * h.x / st);
                    st += clamp(h.x, 0.012, 0.07);
                    q = p + n * 0.004 + sun * st;
                    if (sh < 0.02) break;
                }
            }
            if (id > 0.5) {
                hit = t;
                vec3 glow = vec3(0.0);
                vec3 base = isle_colour(p, id, n, glow);
                ao = clamp(ao, 0.2, 1.0);
                sh = clamp(sh, 0.0, 1.0);
                vec3 light = (vec3(0.42, 0.55, 0.74) * (0.60 + 0.40 * n.y) + vec3(0.22, 0.17, 0.12) * max(-n.y, 0.0)) * mix(0.14, 0.75, day);
                light += mix(vec3(0.10, 0.16, 0.32), vec3(2.5, 2.0, 1.45), day) * max(dot(n, sun), 0.0) * sh;
                // the village's lights
                vec3 w = vec3(0.33, 0.22, 0.25) - p;
                light += vec3(1.0, 0.50, 0.16) * u_mode.w * u_grow.z * 0.050 / (0.03 + dot(w, w)) * (0.5 + 0.5 * max(dot(n, normalize(w)), 0.0));
                vec3 col = base * light * ao + glow;
                if (id < 1.5) {
                    vec3 m = n;
                    if (n.y > 0.5) m = normalize(n + vec3(noise(p.xz * 60.0 + u_mode.y) - 0.5, 0.0, noise(p.xz * 60.0 - u_mode.y + 9.0) - 0.5) * 0.22);
                    float fr = 0.04 + 0.96 * pow(1.0 - max(dot(m, -rd), 0.0), 5.0);
                    col += vec3(0.75, 0.88, 1.0) * fr * mix(0.12, 0.8, day) + vec3(2.5, 2.1, 1.5) * pow(max(dot(reflect(rd, m), sun), 0.0), 160.0) * day * sh;
                } else col += 0.10 * light * pow(1.0 + min(dot(rd, n), 0.0), 3.0);
                result = vec4(col * u_spin.w, 1.0);
            } else if (table > 0.0) {                     // its shadow on the real table
                vec2 q = (ro + rd * table).xz;
                float a = 0.55 * u_grow.x * smoothstep(1.20, 0.94, length(q + vec2(-0.05, 0.03)));
                if (a > result.a) result = vec4(0.0, 0.0, 0.0, a * step(1.5, u_mode.x));
            }
        }
        // the lighthouse's beams
        if (u_mode.w > 0.02 && u_grow.z > 0.01) {
            vec3 o = vec3(0.72, 0.405, -0.30);
            float reach = hit > 0.0 ? hit : (table > 0.0 ? table : 9.0);
            for (int i = 0; i < 2; i++) {
                float a = u_mode.y * 0.9 + 3.1416 * float(i);
                vec3 d = vec3(cos(a), -0.05, sin(a));
                vec3 q = o - ro;
                float k = dot(d, rd);
                float along = clamp((dot(q, rd) * k - dot(q, d)) / max(1.0 - k * k, 0.02), 0.0, 1.5);
                vec3 x = o + d * along - ro;
                float ahead = dot(x, rd);
                float away = length(x - rd * ahead);
                float w = 0.012 + 0.13 * along;
                float f = smoothstep(w, 0.0, away) * smoothstep(1.5, 0.1, along) * step(ahead, reach) * u_mode.w * u_grow.z * 0.55;
                result.rgb = result.a > 0.99 ? result.rgb + vec3(1.0, 0.85, 0.5) * f : mix(result.rgb, vec3(1.5, 1.2, 0.7), f);
                result.a = max(result.a, f * 0.7);
            }
        }
    }
    vec3 col = result.rgb * 1.15;
    col = col / (1.0 + max(max(col.r, col.g), col.b) * 0.38);
    col = pow(max(col, 0.0), vec3(0.47));
    gl_FragColor = vec4(col + (hash(v_uv * 917.0) - 0.5) / 255.0, result.a);
}
