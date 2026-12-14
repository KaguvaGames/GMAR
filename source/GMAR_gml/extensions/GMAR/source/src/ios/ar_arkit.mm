// ARKit backend (iOS 13 or later).
//
// Threads: the game runs on the main thread, and so does every Backend call. The session's delegate gets its calls on
// the main thread too (delegateQueue = nil), and only for interruptions and failures: the frames are polled with
// currentFrame, so GMAR never queues more than one and never starves ARKit's small pool of camera images.
#import <ARKit/ARKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreVideo/CVOpenGLESTextureCache.h>
#import <OpenGLES/EAGL.h>
#import <UIKit/UIKit.h>
#include <TargetConditionals.h>
#include <cstring>
#include <map>
#include "ar_backend.h"
#include "ar_ios_image.h"
#include "gl/ar_gl.h"

// The ...ForOrientation: calls and plane.extent are deprecated in the newest SDKs; their replacements need iOS 16 to 27.
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
#pragma clang diagnostic ignored "-Wgnu-conditional-omitted-operand"

namespace ar {
class ArKit;
}

API_AVAILABLE(ios(13.0))
@interface GMARSessionDelegate : NSObject <ARSessionDelegate>
@property(nonatomic) ar::ArKit* owner;
@end

namespace ar {
namespace {

Mat4 mat(const simd_float4x4& m) {
    Mat4 r;
    std::memcpy(r.m, &m, sizeof(r.m));
    return r;
}
Pose pose(const simd_float4x4& m) { return pose_from_mat(mat(m)); }
simd_float4x4 simd(const Pose& p) {
    const Mat4 m = mat_from_pose(p);
    simd_float4x4 r;
    std::memcpy(&r, m.m, sizeof(m.m));
    return r;
}

// ARKit's identity of an anchor, as the 64-bit key the core wants (0 means none)
uint64_t key_of(NSUUID* id) {
    uint8_t b[16];
    [id getUUIDBytes:b];
    uint64_t v[2];
    std::memcpy(v, b, sizeof(v));
    const uint64_t k = v[0] ^ (v[1] * 0x9E3779B97F4A7C15ull);
    return k ? k : 1;
}

UIInterfaceOrientation screen_orientation() {
    UIApplication* app = UIApplication.sharedApplication;
    if (@available(iOS 13.0, *)) {
        for (UIScene* s in app.connectedScenes) {
            if (![s isKindOfClass:UIWindowScene.class]) continue;
            const UIInterfaceOrientation o = ((UIWindowScene*)s).interfaceOrientation;
            if (o != UIInterfaceOrientationUnknown) return o;
        }
    }
    const UIInterfaceOrientation o = app.statusBarOrientation;
    return o == UIInterfaceOrientationUnknown ? UIInterfaceOrientationPortrait : o;
}

API_AVAILABLE(ios(13.0))
int label_of(ARPlaneAnchor* p) {
    if (!ARPlaneAnchor.isClassificationSupported) return 0;
    switch (p.classification) { // ArPlaneLabel
        case ARPlaneClassificationWall: return 1;
        case ARPlaneClassificationFloor: return 2;
        case ARPlaneClassificationCeiling: return 3;
        case ARPlaneClassificationTable: return 4;
        case ARPlaneClassificationSeat: return 5;
        case ARPlaneClassificationWindow: return 6;
        case ARPlaneClassificationDoor: return 7;
        default: return 0;
    }
}

// Colour temperature (kelvin) -> RGB with green 1 (Tanner Helland's fit of the black-body curve, in gamma space)
void temperature_rgb(float kelvin, float* rgb) {
    const float t = std::max(1000.0f, std::min(40000.0f, kelvin)) / 100.0f;
    const float r = t <= 66 ? 255.0f : 329.698727446f * std::pow(t - 60, -0.1332047592f);
    const float g = t <= 66 ? 99.4708025861f * std::log(t) - 161.1195681661f : 288.1221695283f * std::pow(t - 60, -0.0755148492f);
    const float b = t >= 66 ? 255.0f : t <= 19 ? 0.0f : 138.5177312231f * std::log(t - 10) - 305.0447927307f;
    const float top = std::max(1.0f, std::min(255.0f, g));
    rgb[0] = std::max(0.0f, std::min(255.0f, r)) / top;
    rgb[1] = 1;
    rgb[2] = std::max(0.0f, std::min(255.0f, b)) / top;
}

} // namespace

class API_AVAILABLE(ios(13.0)) ArKit final : public Backend {
public:
    ArKit() {
        delegate_ = [GMARSessionDelegate new];
        delegate_.owner = this;
    }
    ~ArKit() override { delegate_.owner = nullptr; }

    const char* name() const override { return "ARKit"; }
    bool available() override { return ARWorldTrackingConfiguration.isSupported; }

    void check_support(int mode, std::function<void(const Support&)> done) override {
        Support r;
        r.supported = mode == MODE_FACE ? ARFaceTrackingConfiguration.isSupported : ARWorldTrackingConfiguration.isSupported;
        if (!r.supported) r.message = why_not(mode);
        done(r);
    }

    int permission_status() override {
        switch ([AVCaptureDevice authorizationStatusForMediaType:AVMediaTypeVideo]) {
            case AVAuthorizationStatusAuthorized: return PERM_GRANTED;
            case AVAuthorizationStatusNotDetermined: return PERM_UNKNOWN;
            default: return PERM_DENIED;
        }
    }

    void permission_request(std::function<void(int)> done) override {
        if (![NSBundle.mainBundle objectForInfoDictionaryKey:@"NSCameraUsageDescription"]) { // iOS would close the game
            Host::set_error("Info.plist has no NSCameraUsageDescription (GMAR's extension options add it)");
            done(PERM_DENIED);
            return;
        }
        auto cb = std::make_shared<std::function<void(int)>>(std::move(done));
        [AVCaptureDevice requestAccessForMediaType:AVMediaTypeVideo completionHandler:^(BOOL granted) {
            dispatch_async(dispatch_get_main_queue(), ^{ (*cb)(granted ? PERM_GRANTED : PERM_DENIED); });
        }];
    }

    void start(int mode, const Options& o, Started done) override {
        const bool ok = mode == MODE_FACE ? ARFaceTrackingConfiguration.isSupported : ARWorldTrackingConfiguration.isSupported;
        if (!ok) {
            done(NOT_SUPPORTED, why_not(mode), 0);
            return;
        }
        const uint64_t gen = ++generation_;
        mode_ = mode;
        permission_request([this, gen, o, done](int status) {
            if (gen != generation_) return; // ended while the player was asked
            if (status != PERM_GRANTED) {
                done(PERMISSION_DENIED, "The player did not allow the camera", 0);
                return;
            }
            int features = 0;
            session_ = [ARSession new];
            session_.delegate = delegate_;
            [session_ runWithConfiguration:configuration(o, &features)
                                   options:ARSessionRunOptionResetTracking | ARSessionRunOptionRemoveExistingAnchors];
            interrupted_ = paused_ = false;
            done(OK, "", features);
        });
    }

    int configure(const Options& o, int* features, std::string* message) override {
        if (!session_) {
            *message = "The session is not running";
            return FAILED;
        }
        const ARSessionRunOptions how = o.reset ? ARSessionRunOptionResetTracking | ARSessionRunOptionRemoveExistingAnchors : 0;
        ARConfiguration* c = configuration(o, features);
        if (o.reset) own_.clear();
        if (paused_) { // running it would end the pause: resume() does
            pending_ = c;
            pending_how_ = how;
        } else {
            [session_ runWithConfiguration:c options:how];
        }
        return OK;
    }

    int pause() override {
        paused_ = true;
        pending_ = nil;
        pending_how_ = 0;
        [session_ pause];
        return OK;
    }

    int resume(std::string* message) override {
        ARConfiguration* c = pending_ ?: session_.configuration;
        if (!session_ || !c) {
            *message = "The session has no configuration";
            return FAILED;
        }
        paused_ = false;
        [session_ runWithConfiguration:c options:pending_how_];
        pending_ = nil;
        pending_how_ = 0;
        return OK;
    }

    void stop() override {
        generation_++;
        session_.delegate = nil;
        [session_ pause];
        session_ = nil;
        frame_ = nil;
        pending_ = nil;
        own_.clear();
        image_.release();
        textures_time_ = -1;
        if (EAGLContext.currentContext) gl::release();
        interrupted_ = paused_ = false;
        time_ = 0;
    }

    int update(int width, int height, const Options& o, FrameSnap& out) override {
        @autoreleasepool {
            ARFrame* f = session_.currentFrame;
            if (!f || paused_ || f.timestamp == time_) return 0;
            time_ = f.timestamp;
            frame_ = f; // only the newest one is ever held
            out.time_ns = static_cast<int64_t>(f.timestamp * 1e9);

            ARCamera* cam = f.camera;
            const UIInterfaceOrientation turn = screen_orientation();
            const CGSize size = CGSizeMake(width, height);
            switch (cam.trackingState) {
                case ARTrackingStateNormal: out.tracking = TRACK_NORMAL; out.reason = WHY_NONE; break;
                case ARTrackingStateLimited:
                    out.tracking = TRACK_LIMITED;
                    switch (cam.trackingStateReason) {
                        case ARTrackingStateReasonExcessiveMotion: out.reason = WHY_MOTION; break;
                        case ARTrackingStateReasonInsufficientFeatures: out.reason = WHY_FEATURES; break;
                        case ARTrackingStateReasonRelocalizing: out.reason = WHY_RELOCALIZING; break;
                        default: out.reason = WHY_INITIALIZING; break;
                    }
                    break;
                default: out.tracking = TRACK_NONE; out.reason = WHY_INITIALIZING; break;
            }
            out.view = mat([cam viewMatrixForOrientation:turn]);
            out.proj = mat([cam projectionMatrixForOrientation:turn viewportSize:size zNear:o.zn zFar:o.zf]);

            // displayTransform: image 0-1 -> view 0-1, both from the top-left. GMAR wants the way back.
            const CGAffineTransform t = CGAffineTransformInvert([f displayTransformForOrientation:turn viewportSize:size]);
            uv_.a = static_cast<float>(t.a); uv_.b = static_cast<float>(t.b); uv_.c = static_cast<float>(t.c);
            uv_.d = static_cast<float>(t.d); uv_.e = static_cast<float>(t.tx); uv_.f = static_cast<float>(t.ty);
            out.uv = uv_;
            const simd_float3x3 k = cam.intrinsics;
            out.intrinsics[0] = k.columns[0][0];
            out.intrinsics[1] = k.columns[1][1];
            out.intrinsics[2] = k.columns[2][0];
            out.intrinsics[3] = k.columns[2][1];
            out.intrinsics[4] = static_cast<float>(cam.imageResolution.width);
            out.intrinsics[5] = static_cast<float>(cam.imageResolution.height);

            read_light(f, out);
            for (ARAnchor* a in f.anchors) {
                if ([a isKindOfClass:ARPlaneAnchor.class]) out.planes.push_back(read_plane((ARPlaneAnchor*)a));
                else if ([a isKindOfClass:ARFaceAnchor.class]) {
                    FaceSnap s;
                    s.key = key_of(a.identifier);
                    s.tracked = ((ARFaceAnchor*)a).isTracked;
                    s.pose = pose(a.transform);
                    out.faces.push_back(s);
                }
            }
            return 1;
        }
    }

    // ---- the camera image ----

    int camera_method() override { return 1; }

    int camera_render(int width, int height, bool top_first) override {
        if (!frame_) return NO_FRAME;
        if (textures_time_ != time_) {
            std::string why;
            if (!image_.make(frame_.capturedImage, source_, &why)) {
                Host::set_error(why);
                return FAILED;
            }
            textures_time_ = time_;
        }
        const char* error = "";
        if (gl::draw(source_, uv_, width, height, top_first, &error)) return OK;
        Host::set_error(error);
        return FAILED;
    }

    int camera_probe() override { return EAGLContext.currentContext ? gl::probe() : -1; }

    bool raw_image(RawImage& out) override {
        if (!frame_) return false;
        CVPixelBufferRef image = frame_.capturedImage;
        if (CVPixelBufferGetPlaneCount(image) != 2) return false;
        const OSType type = CVPixelBufferGetPixelFormatType(image);
        if (type != kCVPixelFormatType_420YpCbCr8BiPlanarFullRange && type != kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange) return false;
        if (CVPixelBufferLockBaseAddress(image, kCVPixelBufferLock_ReadOnly) != kCVReturnSuccess) return false;
        CVPixelBufferRetain(image);
        out.hold = std::shared_ptr<void>(image, [](void* p) {
            CVPixelBufferRef b = static_cast<CVPixelBufferRef>(p);
            CVPixelBufferUnlockBaseAddress(b, kCVPixelBufferLock_ReadOnly);
            CVPixelBufferRelease(b);
        });
        out.width = static_cast<int>(CVPixelBufferGetWidth(image));
        out.height = static_cast<int>(CVPixelBufferGetHeight(image));
        out.format = IMAGE_NV12;
        out.matrix = IMAGE_BT601; // ARFrame.capturedImage: "full range ... ITU R. 601-4"
        out.full_range = type == kCVPixelFormatType_420YpCbCr8BiPlanarFullRange ? 1 : 0;
        out.time_ns = static_cast<int64_t>(time_ * 1e9);
        for (size_t p = 0; p < 2; p++) {
            out.planes[p] = static_cast<const uint8_t*>(CVPixelBufferGetBaseAddressOfPlane(image, p));
            out.strides[p] = static_cast<int>(CVPixelBufferGetBytesPerRowOfPlane(image, p));
        }
        out.native_buffer = image;
        out.max_held = 3; // ARKit stops delivering frames when too many of its images are kept
        return out.planes[0] && out.planes[1];
    }

    // ---- the world ----

    bool depth(DepthImage& out) override {
        if (!frame_) return false;
        CVPixelBufferRef map = nullptr;
        if (@available(iOS 14.0, *)) {
            ARDepthData* d = frame_.smoothedSceneDepth ?: frame_.sceneDepth;
            if (d) map = d.depthMap;
        }
        if (!map) map = frame_.estimatedDepthData; // people only; 0 = nobody there = unknown
        if (!map || CVPixelBufferGetPixelFormatType(map) != kCVPixelFormatType_DepthFloat32) return false;
        if (CVPixelBufferLockBaseAddress(map, kCVPixelBufferLock_ReadOnly) != kCVReturnSuccess) return false;
        const size_t w = CVPixelBufferGetWidth(map), h = CVPixelBufferGetHeight(map), stride = CVPixelBufferGetBytesPerRow(map);
        const uint8_t* base = static_cast<const uint8_t*>(CVPixelBufferGetBaseAddress(map));
        if (base && w && h) {
            out.width = static_cast<int>(w);
            out.height = static_cast<int>(h);
            out.mm.resize(w * h);
            for (size_t y = 0; y < h; y++) {
                const float* row = reinterpret_cast<const float*>(base + y * stride);
                for (size_t x = 0; x < w; x++) {
                    const float mm = row[x] * 1000.0f;
                    out.mm[y * w + x] = mm > 0 && mm < 65535 ? static_cast<uint16_t>(mm) : 0; // also drops NaN
                }
            }
        }
        CVPixelBufferUnlockBaseAddress(map, kCVPixelBufferLock_ReadOnly);
        return base && w && h;
    }

    void hit_estimated(const Ray& ray, bool, float, float, std::vector<EstimatedHit>& out) override {
        if (!session_ || mode_ != MODE_WORLD) return;
        @autoreleasepool {
            ARRaycastQuery* q = [[ARRaycastQuery alloc] initWithOrigin:simd_make_float3(ray.o.x, ray.o.y, ray.o.z)
                                                             direction:simd_make_float3(ray.d.x, ray.d.y, ray.d.z)
                                                        allowingTarget:ARRaycastTargetEstimatedPlane
                                                             alignment:ARRaycastTargetAlignmentAny];
            ARRaycastResult* r = [session_ raycast:q].firstObject;
            if (!r) return;
            const Mat4 m = mat(r.worldTransform);
            EstimatedHit e;
            e.position = { m.m[12], m.m[13], m.m[14] };
            e.normal = { m.m[4], m.m[5], m.m[6] };
            e.distance = length(e.position - ray.o);
            if (dot(e.normal, ray.d) > 0) e.normal = e.normal * -1.0f; // towards the player
            out.push_back(e);
        }
    }

    // ARKit has no anchor "on a plane": it moves every anchor as it learns the room
    int anchor_create(const Pose& p, uint64_t, uint64_t* key) override {
        if (!session_) return NO_SESSION;
        ARAnchor* a = [[ARAnchor alloc] initWithName:@"GMAR" transform:simd(p)];
        [session_ addAnchor:a];
        *key = key_of(a.identifier);
        own_[*key] = { a, time_ };
        return OK;
    }

    bool anchor_get(uint64_t key, AnchorSnap& out) override {
        const auto it = own_.find(key);
        if (it == own_.end() || !frame_) return false;
        Own& o = it->second;
        for (ARAnchor* a in frame_.anchors) {
            if (![a.identifier isEqual:o.anchor.identifier]) continue;
            o.anchor = a;
            o.seen = true;
            out.pose = pose(a.transform);
            // plain anchors have no tracking state of their own: they are as good as the camera's
            out.tracked = frame_.camera.trackingState != ARTrackingStateNotAvailable;
            return true;
        }
        if (o.seen) return false;
        out.pose = pose(o.anchor.transform); // added, but not in a frame yet
        out.tracked = true;
        return true;
    }

    void anchor_destroy(uint64_t key) override {
        const auto it = own_.find(key);
        if (it == own_.end()) return;
        [session_ removeAnchor:it->second.anchor];
        own_.erase(it);
    }

    bool face_mesh(uint64_t key, FaceMesh& out) override {
        ARFaceAnchor* a = face(key);
        if (!a) return false;
        ARFaceGeometry* g = a.geometry;
        const NSUInteger n = g.vertexCount, tri = g.triangleCount;
        if (!n || !tri) return false;
        out.position.resize(n * 3);
        out.uv.resize(n * 2);
        for (NSUInteger i = 0; i < n; i++) {
            const vector_float3 v = g.vertices[i];
            out.position[i * 3] = v.x;
            out.position[i * 3 + 1] = v.y;
            out.position[i * 3 + 2] = v.z;
            const vector_float2 t = g.textureCoordinates[i];
            out.uv[i * 2] = t.x;
            out.uv[i * 2 + 1] = t.y;
        }
        out.index.resize(tri * 3);
        for (NSUInteger i = 0; i < tri * 3; i++) out.index[i] = static_cast<uint16_t>(g.triangleIndices[i]);
        smooth_normals(out);
        return true;
    }

    float face_blend_shape(uint64_t key, const std::string& name) override {
        ARFaceAnchor* a = face(key);
        if (!a) return -1;
        NSNumber* v = a.blendShapes[[NSString stringWithUTF8String:name.c_str()] ?: @""];
        return v ? v.floatValue : -1;
    }

    void points(std::vector<float>& out) override {
        ARPointCloud* c = frame_.rawFeaturePoints;
        if (!c) return;
        out.reserve(c.count * 4);
        for (NSUInteger i = 0; i < c.count; i++) {
            const vector_float3 p = c.points[i];
            out.insert(out.end(), { p.x, p.y, p.z, 1.0f }); // ARKit gives no confidence
        }
    }

    // ---- from the delegate ----

    void interrupted() {
        interrupted_ = true;
        Host::system_paused();
    }
    void interruption_ended() {
        if (!interrupted_) return;
        interrupted_ = false;
        Host::system_resumed(); // ARKit goes on by itself and finds its place again
    }
    void failed(NSError* error) {
        const std::string why = error.localizedDescription.UTF8String ?: "ARKit failed";
        if (error.code == ARErrorCodeWorldTrackingFailed) { // Apple's advice: start again
            Host::error(FAILED, why);
            ARConfiguration* c = session_.configuration;
            if (c) [session_ runWithConfiguration:c options:ARSessionRunOptionResetTracking];
            return;
        }
        Host::ended(error.code == ARErrorCodeCameraUnauthorized ? "The player did not allow the camera" : why);
    }

private:
    struct Own {
        ARAnchor* anchor = nil;
        NSTimeInterval since = 0;
        bool seen = false;
    };

    static std::string why_not(int mode) {
#if TARGET_OS_SIMULATOR
        (void)mode;
        return "ARKit does not run in the iOS simulator";
#else
        return mode == MODE_FACE ? "Face tracking needs an iPhone or iPad with a TrueDepth camera or an A12 chip"
                                 : "This device does not support ARKit";
#endif
    }

    ARConfiguration* configuration(const Options& o, int* features) {
        int f = o.auto_focus ? F_AUTOFOCUS : 0;
        if (o.light != LIGHT_OFF) f |= F_LIGHT;
        ARConfiguration* result;
        if (mode_ == MODE_FACE) {
            ARFaceTrackingConfiguration* c = [ARFaceTrackingConfiguration new];
            f = (f & ~F_AUTOFOCUS) | F_FACE | F_BLENDSHAPES; // the front camera's focus is fixed
            result = c;
        } else {
            ARWorldTrackingConfiguration* c = [ARWorldTrackingConfiguration new];
            f |= F_WORLD;
            ARPlaneDetection planes = ARPlaneDetectionNone;
            if (o.planes & PLANES_HORIZONTAL) {
                planes |= ARPlaneDetectionHorizontal;
                f |= F_HORIZONTAL;
            }
            if (o.planes & PLANES_VERTICAL) {
                planes |= ARPlaneDetectionVertical;
                f |= F_VERTICAL;
            }
            c.planeDetection = planes;
            c.autoFocusEnabled = o.auto_focus;
            if (o.depth) {
                if (@available(iOS 14.0, *)) {
                    if ([ARWorldTrackingConfiguration supportsFrameSemantics:ARFrameSemanticSmoothedSceneDepth]) {
                        c.frameSemantics = ARFrameSemanticSmoothedSceneDepth;
                        f |= F_DEPTH;
                    }
                }
                if (!(f & F_DEPTH) && [ARWorldTrackingConfiguration supportsFrameSemantics:ARFrameSemanticPersonSegmentationWithDepth]) {
                    c.frameSemantics = ARFrameSemanticPersonSegmentationWithDepth;
                    f |= F_PEOPLE;
                }
            }
            result = c;
        }
        result.worldAlignment = ARWorldAlignmentGravity;
        result.lightEstimationEnabled = o.light != LIGHT_OFF;
        result.providesAudioData = NO;
        *features = f;
        return result;
    }

    static PlaneSnap read_plane(ARPlaneAnchor* a) {
        PlaneSnap p;
        p.key = key_of(a.identifier);
        p.label = label_of(a);
        Mat4 m = mat(a.transform);
        if (a.alignment == ARPlaneAnchorAlignmentVertical) p.type = PLANE_VERTICAL;
        else p.type = p.label == 3 ? PLANE_DOWN : PLANE_UP; // ARKit only names ceilings by their label
        // the rectangle is centred away from the anchor, and since iOS 16 turned around its y axis
        float turn = 0, w = a.extent.x, l = a.extent.z;
        if (@available(iOS 16.0, *)) {
            turn = a.planeExtent.rotationOnYAxis;
            w = a.planeExtent.width;
            l = a.planeExtent.height;
        }
        const Vec3 centre = { a.center.x, a.center.y, a.center.z };
        const Vec3 at = transform_point(m, centre);
        const float c = std::cos(turn), s = std::sin(turn);
        Mat4 r = m; // m * rotation about y
        for (int k = 0; k < 3; k++) {
            r.m[k] = m.m[k] * c - m.m[8 + k] * s;
            r.m[8 + k] = m.m[k] * s + m.m[8 + k] * c;
        }
        r.m[12] = at.x; r.m[13] = at.y; r.m[14] = at.z;
        p.pose = pose_from_mat(r);
        p.width = w;
        p.length = l;
        ARPlaneGeometry* g = a.geometry;
        p.polygon.reserve(g.boundaryVertexCount * 2);
        for (NSUInteger i = 0; i < g.boundaryVertexCount; i++) { // the outline is in the anchor's space
            const float x = g.boundaryVertices[i].x - centre.x, z = g.boundaryVertices[i].z - centre.z;
            p.polygon.push_back(x * c - z * s);
            p.polygon.push_back(x * s + z * c);
        }
        return p;
    }

    static void read_light(ARFrame* f, FrameSnap& out) {
        ARLightEstimate* e = f.lightEstimate;
        if (!e) return;
        LightSnap& l = out.light;
        l.valid = true;
        l.intensity = static_cast<float>(e.ambientIntensity / 1000.0); // 1000 lumen = a normally lit room
        l.temperature = static_cast<float>(e.ambientColorTemperature);
        temperature_rgb(l.temperature, l.rgb);
        if (![e isKindOfClass:ARDirectionalLightEstimate.class]) return;
        ARDirectionalLightEstimate* d = (ARDirectionalLightEstimate*)e;
        const vector_float3 dir = d.primaryLightDirection; // where it shines to
        l.has_direction = true;
        l.direction[0] = dir.x; l.direction[1] = dir.y; l.direction[2] = dir.z;
        for (int i = 0; i < 3; i++) l.main_rgb[i] = static_cast<float>(d.primaryLightIntensity / 1000.0) * l.rgb[i];
        NSData* sh = d.sphericalHarmonicsCoefficients; // 9 reds, 9 greens, 9 blues
        if (sh.length >= 27 * sizeof(float)) {
            float v[27];
            std::memcpy(v, sh.bytes, sizeof(v));
            l.sh.resize(27);
            for (size_t i = 0; i < 9; i++)
                for (size_t c = 0; c < 3; c++) l.sh[i * 3 + c] = v[c * 9 + i];
        }
    }

    ARFaceAnchor* face(uint64_t key) {
        for (ARAnchor* a in frame_.anchors)
            if ([a isKindOfClass:ARFaceAnchor.class] && key_of(a.identifier) == key) return (ARFaceAnchor*)a;
        return nil;
    }

    // ARKit's face geometry has no normals
    static void smooth_normals(FaceMesh& m) {
        m.normal.assign(m.position.size(), 0.0f);
        auto at = [&](size_t i) { return Vec3{ m.position[i * 3], m.position[i * 3 + 1], m.position[i * 3 + 2] }; };
        for (size_t t = 0; t + 2 < m.index.size(); t += 3) {
            const Vec3 a = at(m.index[t]), n = cross(at(m.index[t + 1]) - a, at(m.index[t + 2]) - a); // weighted by area
            for (size_t k = 0; k < 3; k++) {
                const size_t v = m.index[t + k] * size_t(3);
                m.normal[v] += n.x;
                m.normal[v + 1] += n.y;
                m.normal[v + 2] += n.z;
            }
        }
        for (size_t v = 0; v < m.normal.size(); v += 3) {
            const Vec3 n = normalize({ m.normal[v], m.normal[v + 1], m.normal[v + 2] });
            m.normal[v] = n.x;
            m.normal[v + 1] = n.y;
            m.normal[v + 2] = n.z;
        }
    }

    GMARSessionDelegate* delegate_;
    ARSession* session_ = nil;
    ARFrame* frame_ = nil;
    ARConfiguration* pending_ = nil;
    ARSessionRunOptions pending_how_ = 0;
    uint64_t generation_ = 0;
    int mode_ = MODE_WORLD;
    bool interrupted_ = false, paused_ = false;
    NSTimeInterval time_ = 0, textures_time_ = -1;
    UvMat uv_;
    std::map<uint64_t, Own> own_;
    IosImage image_;
    gl::Source source_;
};

std::unique_ptr<Backend> make_platform_backend() {
    if (@available(iOS 13.0, *)) return std::make_unique<ArKit>();
    return nullptr;
}
std::unique_ptr<Backend> make_simulation() { return nullptr; }

} // namespace ar

@implementation GMARSessionDelegate
- (void)sessionWasInterrupted:(ARSession*)session {
    if (_owner) _owner->interrupted();
}
- (void)sessionInterruptionEnded:(ARSession*)session {
    if (_owner) _owner->interruption_ended();
}
- (BOOL)sessionShouldAttemptRelocalization:(ARSession*)session {
    return YES; // keep the anchors where they were after a phone call
}
- (void)session:(ARSession*)session didFailWithError:(NSError*)error {
    if (_owner) _owner->failed(error);
}
@end
