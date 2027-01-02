// The models of tools/make_models.py. Long animals lie straight along z in their file: here they bend along the points of u_spine.
attribute vec3 in_Position;
attribute vec4 in_Colour;           // the normal, and its matter
attribute vec4 in_TextureCoord;     // colour (its square root), and how much light reaches it
varying vec3 v_place;
varying vec3 v_local;
varying vec3 v_look;
varying vec3 v_view;
varying vec3 v_normal;
varying vec4 v_colour;
varying float v_matter;
uniform vec4 u_spine[12];           // along the animal from its nose; w of the first: its length in the model (0: no bending)
uniform vec4 u_up;                  // which way is up for its back; w: seconds
uniform vec4 u_wing;                // a wing: how far up, its outer half, folded (0..1), side (-1, 1; 0: not a wing)
uniform vec4 u_hinge;               // a jaw: how far open (degrees), where its hinge is (y, z); w: how big the animal is
void main() {
    vec3 q = in_Position;
    vec3 n = in_Colour.xyz * 2.0 - 1.0;
    vec4 p;
    v_matter = floor(in_Colour.a * 255.0 / 32.0);
    v_local = q;
    if (u_wing.w != 0.0) {          // folds at the shoulder and at the wrist, then goes to its side of the back
        float f = u_wing.z;
        float o = max(q.x - 0.29, 0.0);
        float c2 = cos(u_wing.y);
        float s2 = sin(u_wing.y);
        if (q.x > 0.29) { q = vec3(0.29 + o * c2 - q.y * s2, o * s2 + q.y * c2, q.z); n = vec3(n.x * c2 - n.y * s2, n.x * s2 + n.y * c2, n.z); }
        q.y -= 0.16 * q.z * u_wing.x * smoothstep(0.0, 0.5, q.x);       // the skin trails behind the bones
        float c1 = cos(u_wing.x);
        float s1 = sin(u_wing.x);
        q = vec3(q.x * c1 - q.y * s1, q.x * s1 + q.y * c1, q.z);
        n = vec3(n.x * c1 - n.y * s1, n.x * s1 + n.y * c1, n.z);
        q.z += f * q.x * 0.9;
        q.x *= 1.0 - 0.55 * f;
        q = vec3((q.x + 0.030) * u_wing.w, q.y + 0.036, q.z + 0.385);
        n.x *= u_wing.w;
    }
    if (u_hinge.x != 0.0) {
        float a = radians(u_hinge.x);
        vec2 h = q.yz - u_hinge.yz;
        q.yz = u_hinge.yz + vec2(h.x * cos(a) + h.y * sin(a), -h.x * sin(a) + h.y * cos(a));
        n.yz = vec2(n.y * cos(a) + n.z * sin(a), -n.y * sin(a) + n.z * cos(a));
    }
    if (u_spine[0].w > 0.0) {
        float t = clamp(q.z / u_spine[0].w, 0.0, 0.9999) * 11.0;
        float i = clamp(floor(t), 0.0, 10.0);
        float k = t - i;
        vec3 a = u_spine[int(max(i - 1.0, 0.0))].xyz;
        vec3 b = u_spine[int(i)].xyz;
        vec3 c = u_spine[int(i + 1.0)].xyz;
        vec3 d = u_spine[int(min(i + 2.0, 11.0))].xyz;
        if (i < 0.5) a = b * 2.0 - c;
        if (i > 9.5) d = c * 2.0 - b;
        vec3 at = 0.5 * (2.0 * b + (c - a) * k + (2.0 * a - 5.0 * b + 4.0 * c - d) * k * k + (3.0 * b - a - 3.0 * c + d) * k * k * k);
        vec3 z = normalize(0.5 * ((c - a) + 2.0 * (2.0 * a - 5.0 * b + 4.0 * c - d) * k + 3.0 * (3.0 * b - a - 3.0 * c + d) * k * k));
        vec3 x = normalize(cross(u_up.xyz, z));
        vec3 y = cross(z, x);
        p = vec4(at + (x * q.x + y * q.y) * u_hinge.w, 1.0);
        n = x * n.x + y * n.y + z * n.z;
    } else {
        p = gm_Matrices[MATRIX_WORLD] * vec4(q, 1.0);
        n = (gm_Matrices[MATRIX_WORLD] * vec4(n, 0.0)).xyz;
    }
    if (v_matter == 1.0) p.xyz += 0.012 * vec3(sin(u_up.w * 1.9 + p.x * 2.3 + p.z), 0.0, cos(u_up.w * 1.5 + p.z * 2.1)) * max(q.y, 0.0);
    mat4 v = gm_Matrices[MATRIX_VIEW];
    v_view = (v * p).xyz;
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * vec4(v_view, 1.0);
    v_place = p.xyz;
    v_look = p.xyz + vec3(dot(v[0].xyz, v[3].xyz), dot(v[1].xyz, v[3].xyz), dot(v[2].xyz, v[3].xyz));
    v_normal = n;
    v_colour = vec4(in_TextureCoord.rgb * in_TextureCoord.rgb, in_TextureCoord.a);
}
