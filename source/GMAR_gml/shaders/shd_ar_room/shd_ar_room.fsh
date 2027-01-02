// The living room that the computer shows where a phone shows its camera: drawn here, point by point. No photo, no camera, no models.
// Its table, floor and back wall are where GMAR's simulated room has them.
precision highp float;
varying vec2 v_uv;
uniform vec4 u_mode;    // 0 colour, 1 depth; seconds; element 8 of the projection; night (0..1)
uniform vec4 u_pos;     // the camera in the world, metres
uniform vec4 u_right;   // its axes; w: elements 0 and 5 of the projection
uniform vec4 u_up;
uniform vec4 u_back;    // w: element 9
uniform vec4 u_set;     // the table, the shelf and its picture: 0 or 1; how bright the lamp is
uniform vec4 u_chair;   // x, z, turn
uniform vec4 u_plant;   // x, z; the lamp's x, z
uniform vec4 u_ball[8]; // round things that throw a shadow: middle and radius
uniform vec4 u_lamp[3]; // where; how strong
uniform vec4 u_lampc[3];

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
    if (u_set.x > 0.5) {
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
    }
    // an armchair, a plant and a lamp behind the table
    vec3 c = p - vec3(u_chair.x, 0.0, u_chair.y);
    c.xz = turn(u_chair.z) * c.xz;
    add(box(c - vec3(0.0, 0.26, 0.0), vec3(0.40, 0.16, 0.36), 0.07), 6.0);
    add(box(c - vec3(0.0, 0.58, -0.30), vec3(0.40, 0.34, 0.11), 0.10), 6.0);
    add(box(vec3(abs(c.x), c.yz) - vec3(0.40, 0.42, 0.02), vec3(0.09, 0.19, 0.36), 0.08), 6.0);
    add(box(c - vec3(0.0, 0.45, 0.05), vec3(0.30, 0.07, 0.31), 0.06), 7.0);
    vec3 g = p - vec3(u_plant.x, 0.0, u_plant.y);
    add(horn(g, vec3(0.0, 0.03, 0.0), vec3(0.0, 0.26, 0.0), 0.12, 0.17), 8.0);
    float a = atan(g.z, g.x);
    float k = floor(a / 0.8976 + 0.5) * 0.8976;
    vec3 l = g - vec3(0.0, 0.35, 0.0);
    l.xz = turn(k) * l.xz;
    float up = 0.45 + 0.35 * hash(vec2(k, 1.0));
    float along = clamp(l.x / 0.42, 0.0, 1.0);
    add((length(vec3(l.x - clamp(l.x, 0.0, 0.42), l.y - up * 1.9 * along * (1.0 - 0.45 * along), l.z * 0.8)) - 0.07 * sin(3.1416 * min(along * 0.92 + 0.08, 1.0))) * 0.5, 9.0);
    vec3 t = p - vec3(u_plant.z, 0.0, u_plant.w);
    add(can(t - vec3(0.0, 0.015, 0.0), 0.14, 0.012), 10.0);
    add(can(t - vec3(0.0, 0.70, 0.0), 0.010, 0.70), 10.0);
    add(max(abs(length(t.xz) - mix(0.19, 0.12, (t.y - 1.30) / 0.24)) - 0.004, abs(t.y - 1.42) - 0.12) * 0.8, 11.0);
    // a shelf with books, and a picture
    if (u_set.y > 0.5) {
    vec3 s = p - vec3(0.95, 1.36, -1.90);
    add(box(s, vec3(0.42, 0.014, 0.10), 0.003), 12.0);
    float n = clamp(floor(s.x / 0.045), -7.0, 2.0);
    float tall = 0.09 + 0.035 * hash(vec2(n, 3.0));
    add(box(s - vec3(n * 0.045 + 0.0225, 0.016 + tall, 0.0), vec3(0.020, tall, 0.075), 0.003), 4.0 + 0.9 * hash(vec2(n, 8.0)));
    add(ball(s - vec3(0.27, 0.075, 0.0), vec3(0.062, 0.062, 0.062)), 2.0);
    add(box(p - vec3(1.52, 1.62, -1.985), vec3(0.17, 0.23, 0.012), 0.003), 13.0);
    }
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
vec3 room(vec3 ro, vec3 rd) {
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
            if (k > 4.5) { job = 3.0; q = p + n * 0.009 + sun * st; }
        } else {
            sh = min(sh, 9.0 * h.x / st);
            st += clamp(h.x, 0.02, 0.12);
            q = p + n * 0.009 + sun * st;
            if (sh < 0.02) break;
        }
    }
    if (u_mode.x > 0.5) {       // how far it is: millimetres along the view, two bytes, as ar_depth_get_surface
        float mm = clamp(dot(p - ro, -u_back.xyz) * 1000.0, 1.0, 65000.0);
        float hi = floor(mm / 256.0);
        return vec3(hi / 255.0, floor(mm - hi * 256.0) / 255.0, 1.0);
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
    vec3 v = vec3(u_plant.z, 1.40, u_plant.w) - p;
    float reach = dot(v, v);
    light += vec3(1.0, 0.60, 0.26) * mix(0.10, 0.36, u_mode.w) * u_set.z * (max(dot(n, normalize(v)), 0.0) * 0.7 + 0.3) / (0.25 + reach);
    if (id > 10.6 && id < 11.6) light += vec3(2.0, 1.4, 0.8) * mix(0.25, 1.6, u_mode.w) * u_set.z;
    // what stands or flies in the room: its shadow in the sun, and the dark where it is near
    float dim = 1.0;
    for (int i = 0; i < 8; i++) {
        vec4 b = u_ball[i];
        if (b.w > 0.0) {
            vec3 o = b.xyz - p;
            float l = max(length(o), 0.0001);
            float h = clamp(b.w / l, 0.0, 1.0);
            dim *= 1.0 - 0.75 * h * h * clamp(dot(n, o / l) * 0.8 + 0.25, 0.0, 1.0);
            float s2 = dot(o, sun);
            if (s2 > 0.0) dim *= 1.0 - 0.55 * day * smoothstep(b.w * 1.25 + 0.05 * s2, b.w * 0.55, length(o - sun * s2)) * max(dot(n, sun), 0.0) * (1.0 - 0.3 * clamp(s2, 0.0, 1.0));
        }
    }
    light *= dim;
    for (int i = 0; i < 3; i++) {       // lights that the page brings
        vec3 o = u_lamp[i].xyz - p;
        float l = dot(o, o);
        light += u_lampc[i].rgb * u_lamp[i].w * (max(dot(n, o / sqrt(max(l, 0.0001))), 0.0) * 0.85 + 0.15) / (0.08 + l);
    }
    vec3 col = c * light * ao;
    col += gloss * pow(max(dot(reflect(rd, n), sun), 0.0), 40.0) * sh * pane * day * vec3(1.0, 0.8, 0.6) + gloss * 0.12 * pow(1.0 + dot(rd, n), 4.0) * light;
    return col;
}

void main() {
    vec2 s = vec2(v_uv.x * 2.0 - 1.0, 1.0 - v_uv.y * 2.0);
    vec3 rd = normalize(u_right.xyz * (s.x + u_mode.z) / u_right.w + u_up.xyz * (s.y + u_back.w) / u_up.w - u_back.xyz);
    vec3 c = room(u_pos.xyz, rd);
    if (u_mode.x > 0.5) { gl_FragColor = vec4(c, 1.0); return; }
    c *= 1.05;
    c = c * (2.51 * c + 0.03) / (c * (2.43 * c + 0.59) + 0.14);
    c = pow(clamp(c, 0.0, 1.0), vec3(0.4545));
    c *= 1.0 - 0.22 * dot(s * vec2(0.62, 0.55), s * vec2(0.62, 0.55));
    gl_FragColor = vec4(c + (hash(v_uv * 917.0 + fract(u_mode.y)) - 0.5) * 0.012, 1.0);
}
