// Runs in the iOS simulator without GameMaker: draws a known camera image (NV12 in a CVPixelBuffer, as ARKit gives it)
// with ar_gl.cpp into a framebuffer, the way GMAR does inside GameMaker's Draw event, and reads the pixels back.
//     bash tests/ios_gl/run.sh      (on the Mac)
#import <CoreVideo/CoreVideo.h>
#import <Foundation/Foundation.h>
#import <OpenGLES/EAGL.h>
#import <OpenGLES/ES2/gl.h>
#import <OpenGLES/ES2/glext.h>
#include <string>
#include "ios/ar_ios_image.h"

static int passed = 0, failed = 0;
static void check(bool ok, const char* what) {
    (ok ? passed : failed)++;
    printf("%s %s\n", ok ? "PASS" : "FAIL", what);
}

struct Rgb { int r, g, b; };
static const Rgb QUAD[4] = { { 220, 30, 40 }, { 40, 200, 60 }, { 30, 60, 210 }, { 230, 230, 230 } }; // image: TL, TR, BL, BR

static CVPixelBufferRef camera_image(int w, int h) {
    CVPixelBufferRef image = nullptr;
    NSDictionary* attributes = @{ (id)kCVPixelBufferIOSurfacePropertiesKey : @{}, (id)kCVPixelBufferOpenGLESCompatibilityKey : @YES };
    CVPixelBufferCreate(nullptr, (size_t)w, (size_t)h, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, (__bridge CFDictionaryRef)attributes, &image);
    CVPixelBufferLockBaseAddress(image, 0);
    for (int y = 0; y < h; y++)
        for (int x = 0; x < w; x++) {
            const Rgb c = QUAD[(y >= h / 2 ? 2 : 0) + (x >= w / 2 ? 1 : 0)];
            uint8_t* luma = (uint8_t*)CVPixelBufferGetBaseAddressOfPlane(image, 0) + (size_t)y * CVPixelBufferGetBytesPerRowOfPlane(image, 0);
            uint8_t* chroma = (uint8_t*)CVPixelBufferGetBaseAddressOfPlane(image, 1) + (size_t)(y / 2) * CVPixelBufferGetBytesPerRowOfPlane(image, 1);
            luma[x] = (uint8_t)lround(0.299 * c.r + 0.587 * c.g + 0.114 * c.b);
            chroma[x / 2 * 2] = (uint8_t)lround(128 - 0.168736 * c.r - 0.331264 * c.g + 0.5 * c.b);
            chroma[x / 2 * 2 + 1] = (uint8_t)lround(128 + 0.5 * c.r - 0.418688 * c.g - 0.081312 * c.b);
        }
    CVPixelBufferUnlockBaseAddress(image, 0);
    return image;
}

static void run(EAGLRenderingAPI api, const char* name) {
    printf("-- %s\n", name);
    EAGLContext* context = [[EAGLContext alloc] initWithAPI:api];
    check(context && [EAGLContext setCurrentContext:context], "context");
    if (!context) return;
    CVPixelBufferRef image = camera_image(64, 48);
    const int W = 40, H = 60;
    GLuint fbo, color, ignored[2], buffer;
    glGenTextures(1, &color);
    glBindTexture(GL_TEXTURE_2D, color);
    glTexImage2D(GL_TEXTURE_2D, 0, GL_RGBA, W, H, 0, GL_RGBA, GL_UNSIGNED_BYTE, nullptr);
    glTexParameteri(GL_TEXTURE_2D, GL_TEXTURE_MIN_FILTER, GL_LINEAR);
    glGenFramebuffers(1, &fbo);
    glBindFramebuffer(GL_FRAMEBUFFER, fbo);
    glFramebufferTexture2D(GL_FRAMEBUFFER, GL_COLOR_ATTACHMENT0, GL_TEXTURE_2D, color, 0);
    check(glCheckFramebufferStatus(GL_FRAMEBUFFER) == GL_FRAMEBUFFER_COMPLETE, "framebuffer");

    // a state like a renderer's in the middle of its work
    glGenTextures(2, ignored);
    glGenBuffers(1, &buffer);
    glBindBuffer(GL_ARRAY_BUFFER, buffer);
    glBufferData(GL_ARRAY_BUFFER, 400, nullptr, GL_STATIC_DRAW);
    glVertexAttribPointer(0, 3, GL_FLOAT, GL_FALSE, 24, (void*)8);
    glEnableVertexAttribArray(0);
    glVertexAttribPointer(2, 4, GL_UNSIGNED_BYTE, GL_TRUE, 24, (void*)4);
    glEnableVertexAttribArray(2);
    for (int i = 0; i < 2; i++) { glActiveTexture((GLenum)(GL_TEXTURE0 + i)); glBindTexture(GL_TEXTURE_2D, ignored[i]); }
    glActiveTexture(GL_TEXTURE1);
    glEnable(GL_BLEND); glEnable(GL_SCISSOR_TEST); glScissor(3, 3, 5, 5); glEnable(GL_CULL_FACE);
    glDepthMask(GL_TRUE); glColorMask(GL_TRUE, GL_FALSE, GL_TRUE, GL_TRUE); glViewport(1, 2, 30, 31);

    ar::gl::Source source;
    std::string why;
    ar::IosImage textures;
    check(textures.make(image, source, &why), ("the image becomes textures " + why).c_str());
    printf("   way %d (1 luminance, 2 red-green, 3 copied)\n", textures.way());
    check(textures.make(image, source, &why), "and again, for the next frame");
    struct Case { const char* name; ar::UvMat uv; int corner[4]; }; // which image quadrant the view's TL, TR, BL, BR show
    const Case cases[] = {
        { "landscape", { 1, 0, 0, 1, 0, 0 }, { 0, 1, 2, 3 } },
        { "portrait (turned 90 degrees clockwise)", { 0, -1, 1, 0, 0, 1 }, { 2, 0, 3, 1 } },
        { "upside-down landscape", { -1, 0, 0, -1, 1, 1 }, { 3, 2, 1, 0 } },
    };
    for (const Case& c : cases) for (int top_first = 0; top_first < 2; top_first++) {
        const char* error = "";
        const bool drawn = ar::gl::draw(source, c.uv, W, H, top_first != 0, &error);
        std::string label = std::string(c.name) + (top_first ? ", top row first" : ", bottom row first");
        check(drawn, (label + ": draw " + error).c_str());
        bool right = true;
        for (int k = 0; k < 4; k++) {
            const int x = k & 1 ? W * 3 / 4 : W / 4, from_top = k & 2 ? H * 3 / 4 : H / 4;
            GLubyte px[4] = {};
            glReadPixels(x, top_first ? from_top : H - 1 - from_top, 1, 1, GL_RGBA, GL_UNSIGNED_BYTE, px);
            const Rgb want = QUAD[c.corner[k]];
            if (abs(px[0] - want.r) > 6 || abs(px[1] - want.g) > 6 || abs(px[2] - want.b) > 6 || px[3] != 255) {
                right = false;
                printf("   corner %d: %d %d %d %d, want %d %d %d\n", k, px[0], px[1], px[2], px[3], want.r, want.g, want.b);
            }
        }
        check(right, (label + ": the colours are right in all four corners").c_str());
    }

    // everything as it was
    GLint v[4], on, size, stride; void* pointer; GLboolean mask[4], depth;
    glGetIntegerv(GL_ACTIVE_TEXTURE, v); check(v[0] == GL_TEXTURE1, "active texture restored");
    glGetIntegerv(GL_TEXTURE_BINDING_2D, v); check(v[0] == (GLint)ignored[1], "texture 1 restored");
    glActiveTexture(GL_TEXTURE0); glGetIntegerv(GL_TEXTURE_BINDING_2D, v); check(v[0] == (GLint)ignored[0], "texture 0 restored");
    glGetIntegerv(GL_ARRAY_BUFFER_BINDING, v); check(v[0] == (GLint)buffer, "array buffer restored");
    glGetIntegerv(GL_FRAMEBUFFER_BINDING, v); check(v[0] == (GLint)fbo, "framebuffer restored");
    glGetIntegerv(GL_VIEWPORT, v); check(v[0] == 1 && v[1] == 2 && v[2] == 30 && v[3] == 31, "viewport restored");
    glGetIntegerv(GL_CURRENT_PROGRAM, v); check(v[0] == 0, "program restored");
    check(glIsEnabled(GL_BLEND) && glIsEnabled(GL_SCISSOR_TEST) && glIsEnabled(GL_CULL_FACE) && !glIsEnabled(GL_DEPTH_TEST), "switches restored");
    glGetBooleanv(GL_COLOR_WRITEMASK, mask); glGetBooleanv(GL_DEPTH_WRITEMASK, &depth);
    check(mask[0] && !mask[1] && mask[2] && mask[3] && depth, "write masks restored");
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_ENABLED, &on); glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_SIZE, &size);
    glGetVertexAttribiv(0, GL_VERTEX_ATTRIB_ARRAY_STRIDE, &stride); glGetVertexAttribPointerv(0, GL_VERTEX_ATTRIB_ARRAY_POINTER, &pointer);
    check(on && size == 3 && stride == 24 && pointer == (void*)8, "vertex attribute 0 restored");
    glGetVertexAttribiv(2, GL_VERTEX_ATTRIB_ARRAY_ENABLED, &on); check(on, "vertex attribute 2 restored");
    glGetVertexAttribiv(1, GL_VERTEX_ATTRIB_ARRAY_ENABLED, &on); check(!on, "vertex attribute 1 still off");

    // the probe: which half is bright
    glDisable(GL_SCISSOR_TEST); glColorMask(GL_TRUE, GL_TRUE, GL_TRUE, GL_TRUE);
    glClearColor(1, 1, 1, 1); glClear(GL_COLOR_BUFFER_BIT); check(ar::gl::probe() == 1, "probe: bright");
    glClearColor(0, 0, 0, 1); glClear(GL_COLOR_BUFFER_BIT); check(ar::gl::probe() == 0, "probe: dark");
    check(glGetError() == GL_NO_ERROR, "no OpenGL errors left");
    ar::gl::release();
    textures.release();
    check(glGetError() == GL_NO_ERROR, "no errors after the clean-up");
    CVPixelBufferRelease(image);
    [EAGLContext setCurrentContext:nil];
}

int main() {
    @autoreleasepool {
        setvbuf(stdout, nullptr, _IONBF, 0);
        run(kEAGLRenderingAPIOpenGLES2, "OpenGL ES 2");
        run(kEAGLRenderingAPIOpenGLES3, "OpenGL ES 3");
        printf("RESULT %d passed, %d failed\n", passed, failed);
    }
    return failed ? 1 : 0;
}
