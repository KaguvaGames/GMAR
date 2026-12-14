// Draws the camera image into the framebuffer GameMaker has bound, on the GPU. GameMaker renders with OpenGL ES on
// both phones (on iOS too: Metal only shows the result), so one small GLES 2 renderer serves ARKit and ARCore.
#pragma once
#if defined(__APPLE__)
#  include <OpenGLES/ES2/gl.h>
#  include <OpenGLES/ES2/glext.h>
#else
#  include <GLES2/gl2.h>
#  include <GLES2/gl2ext.h>
#endif
#include "ar_math.h"

namespace ar::gl {

// Everything GMAR or ARCore touches, put back as it was: GameMaker's renderer remembers what it set and would not
// set it again.
class StateGuard {
public:
    StateGuard();
    ~StateGuard();
    StateGuard(const StateGuard&) = delete;
    StateGuard& operator=(const StateGuard&) = delete;

private:
    GLint program_ = 0, active_ = 0, buffer_ = 0, fbo_ = 0, tex2d_[2] = {}, texoes_[2] = {}, viewport_[4] = {};
    GLboolean blend_, depth_, cull_, scissor_, stencil_, depth_mask_, color_mask_[4];
    GLint at_enabled_ = 0, at_size_ = 4, at_type_ = GL_FLOAT, at_norm_ = 0, at_stride_ = 0, at_buffer_ = 0;
    void* at_pointer_ = nullptr;
    GLint others_[7] = {}; // attributes 1 to 7: switched off meanwhile, their buffers may be gone
};

// What the camera gives: one external texture (Android), or luma + chroma textures (iOS, full-range BT.601)
struct Source {
    bool external = false;
    bool red_green = false; // chroma is in r and g, not in luminance and alpha
    GLuint tex[2] = {};
};

// Fills a width x height viewport of the bound framebuffer. top_first: the first row in memory is the picture's top.
// Returns false with the reason in *error (a const string).
bool draw(const Source& source, const UvMat& uv, int width, int height, bool top_first, const char** error);

// 1 = the first pixel in memory of the bound framebuffer is bright, 0 = dark, -1 = it can't be read
int probe();

GLuint make_external_texture();

void release(); // the program and the quad

} // namespace ar::gl
