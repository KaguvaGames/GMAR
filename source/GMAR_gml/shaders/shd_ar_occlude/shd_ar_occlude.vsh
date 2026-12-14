// ar_occlusion_begin: GameMaker's standard vertex shader that also passes the position in the camera's space
attribute vec3 in_Position;
attribute vec4 in_Colour;
attribute vec2 in_TextureCoord;

varying vec2 v_texcoord;
varying vec4 v_colour;
varying vec3 v_view;

void main()
{
    vec4 p = vec4(in_Position, 1.0);
    gl_Position = gm_Matrices[MATRIX_WORLD_VIEW_PROJECTION] * p;
    v_view = (gm_Matrices[MATRIX_WORLD_VIEW] * p).xyz;
    v_colour = in_Colour;
    v_texcoord = in_TextureCoord;
}
