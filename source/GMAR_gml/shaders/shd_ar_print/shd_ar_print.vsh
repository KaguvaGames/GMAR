// The measuring tape's printed side and its cards
attribute vec3 in_Position;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;
varying vec2 v_uv;
varying vec3 v_view;
varying vec4 v_colour;
void main()
{
    vec4 p = vec4(in_Position, 1.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
    v_view = (gm_Matrices[MATRIX_WORLD_VIEW] * p).xyz;
    v_uv = in_TextureCoord;
    v_colour = in_Colour;
}
