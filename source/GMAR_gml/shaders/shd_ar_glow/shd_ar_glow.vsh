// Light in the air: sparks, blades, halos. A piece runs from in_Position to in_Colour1's place and always shows its broad side.
attribute vec3 in_Position;
attribute vec3 in_Normal;           // the other end
attribute vec4 in_Colour;
attribute vec4 in_TextureCoord;     // across (-1..1), along (0 or 1), half its width in meters, its kind: 0 streak or halo, 1 blade, 2 a sheet (no widening), 3 smoke
varying vec4 v_colour;
varying vec4 v_uv;
varying float v_long;
varying vec3 v_view;
void main() {
    mat4 m = gm_Matrices[MATRIX_WORLD_VIEW];
    vec4 a = m * vec4(in_Position, 1.0);
    vec4 b = m * vec4(in_Normal, 1.0);
    float w = in_TextureCoord.z;
    vec4 p = a;
    v_long = 0.0;
    if (in_TextureCoord.w != 2.0) {
        p = mix(a, b, in_TextureCoord.y);
        vec3 way = b.xyz - a.xyz;
        float l = length(way);
        v_long = l / max(w, 0.0001);
        vec3 along = l > 0.0001 ? way / l : vec3(0.0, 1.0, 0.0);
        vec3 side = cross(along, normalize(p.xyz));
        float s = length(side);
        side = s > 0.02 ? side / s : vec3(1.0, 0.0, 0.0);
        if (l <= 0.0001) { side = vec3(1.0, 0.0, 0.0); along = vec3(0.0, 1.0, 0.0); }
        p.xyz += side * in_TextureCoord.x * w + along * (in_TextureCoord.y * 2.0 - 1.0) * w;
    }
    gl_Position = gm_Matrices[MATRIX_PROJECTION] * p;
    v_view = p.xyz;
    v_colour = in_Colour;
    v_uv = in_TextureCoord;
}
