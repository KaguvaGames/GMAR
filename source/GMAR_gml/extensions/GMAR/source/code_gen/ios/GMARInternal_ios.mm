// ##### extgen :: Auto-generated file do not edit!! #####

#import "GMARInternal_ios.h"
#import "native/GMARInternal_exports.h"
#import <objc/runtime.h>


extern "C" const char* extOptGetString(char* _ext, char* _opt);

// Adapter: matches const signature expected by the C++ API
static const char* ExtOptGetString(const char* ext, const char* opt)
{
    return extOptGetString(const_cast<char*>(ext), const_cast<char*>(opt));
}

static BOOL GMIsSubclassOf(Class cls, Class base)
{
    for (Class c = cls; c != Nil; c = class_getSuperclass(c)) {
        if (c == base) return YES;
    }
    return NO;
}

static void GMInjectSelectorsIntoSubclass(Class subclass, Class base)
{
    // Build set of methods already defined on subclass
    unsigned subCount = 0;
    Method *subList = class_copyMethodList(subclass, &subCount);

    CFMutableSetRef owned = CFSetCreateMutable(kCFAllocatorDefault, 0, NULL);
    for (unsigned i = 0; i < subCount; ++i) {
        CFSetAddValue(owned, method_getName(subList[i]));
    }

    // Walk base class methods
    unsigned baseCount = 0;
    Method *baseList = class_copyMethodList(base, &baseCount);

    for (unsigned i = 0; i < baseCount; ++i) {
        SEL sel = method_getName(baseList[i]);
        const char *name = sel_getName(sel);

        // Only inject extension selectors (methods prefixed with __EXT_NATIVE__)
        if (!name || strncmp(name, "__EXT_NATIVE__", 13) != 0) continue;

        // Add only if subclass doesn't already have it
        if (!CFSetContainsValue(owned, sel)) {
            IMP imp = method_getImplementation(baseList[i]);
            const char *types = method_getTypeEncoding(baseList[i]);
            if (class_addMethod(subclass, sel, imp, types)) {
                CFSetAddValue(owned, sel);
            }
        }
    }

    if (subList) free(subList);
    if (baseList) free(baseList);
    if (owned) CFRelease(owned);
}

@implementation GMARInternal

+ (void)load
{
    // Find all loaded classes
    int num = objc_getClassList(NULL, 0);
    if (num <= 0) return;

    Class *classes = (Class *)malloc(sizeof(Class) * (unsigned)num);
    num = objc_getClassList(classes, num);

    Class base = [GMARInternal class];

    for (int i = 0; i < num; ++i) {
        Class cls = classes[i];
        if (cls == base) continue;

        // We only care about direct or indirect subclasses
        if (GMIsSubclassOf(cls, base)) {
            GMInjectSelectorsIntoSubclass(cls, base);
        }
    }

    free(classes);

    gm::details::GMRTRunnerInterface ri{};
    ri.ExtOptGetString = &ExtOptGetString;
    GMExtensionInitialise(&ri, sizeof(ri));
}

- (char*)__EXT_NATIVE____ar_get_version
{
    return __EXT_NATIVE____ar_get_version();
}
- (char*)__EXT_NATIVE____ar_last_error
{
    return __EXT_NATIVE____ar_last_error();
}
- (double)__EXT_NATIVE____ar_is_available
{
    return __EXT_NATIVE____ar_is_available();
}
- (double)__EXT_NATIVE____ar_is_session_supported:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_is_session_supported(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_camera_permission_status
{
    return __EXT_NATIVE____ar_camera_permission_status();
}
- (double)__EXT_NATIVE____ar_camera_permission_request:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_camera_permission_request(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_simulation_set_enabled:(double)enabled
{
    return __EXT_NATIVE____ar_simulation_set_enabled(enabled);
}
- (double)__EXT_NATIVE____ar_simulation_is_enabled
{
    return __EXT_NATIVE____ar_simulation_is_enabled();
}
- (double)__EXT_NATIVE____ar_simulation_set_camera:(double)x arg1:(double)y arg2:(double)z arg3:(double)yaw arg4:(double)pitch
{
    return __EXT_NATIVE____ar_simulation_set_camera(x, y, z, yaw, pitch);
}
- (double)__EXT_NATIVE____ar_simulation_set_tracking:(double)tracking arg1:(double)reason
{
    return __EXT_NATIVE____ar_simulation_set_tracking(tracking, reason);
}
- (double)__EXT_NATIVE____ar_session_request:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_session_request(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_session_configure:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_session_configure(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_session_pause
{
    return __EXT_NATIVE____ar_session_pause();
}
- (double)__EXT_NATIVE____ar_session_resume
{
    return __EXT_NATIVE____ar_session_resume();
}
- (double)__EXT_NATIVE____ar_session_end
{
    return __EXT_NATIVE____ar_session_end();
}
- (double)__EXT_NATIVE____ar_session_get_state
{
    return __EXT_NATIVE____ar_session_get_state();
}
- (double)__EXT_NATIVE____ar_session_get_mode
{
    return __EXT_NATIVE____ar_session_get_mode();
}
- (double)__EXT_NATIVE____ar_session_get_features
{
    return __EXT_NATIVE____ar_session_get_features();
}
- (double)__EXT_NATIVE____ar_set_event_callback:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_set_event_callback(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_clear_event_callback
{
    return __EXT_NATIVE____ar_clear_event_callback();
}
- (double)__EXT_NATIVE____ar_frame_update:(double)width arg1:(double)height
{
    return __EXT_NATIVE____ar_frame_update(width, height);
}
- (double)__EXT_NATIVE____ar_frame_get:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_frame_get(__ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_camera_get_method
{
    return __EXT_NATIVE____ar_camera_get_method();
}
- (double)__EXT_NATIVE____ar_camera_render:(double)width arg1:(double)height arg2:(double)top_first
{
    return __EXT_NATIVE____ar_camera_render(width, height, top_first);
}
- (double)__EXT_NATIVE____ar_camera_probe
{
    return __EXT_NATIVE____ar_camera_probe();
}
- (double)__EXT_NATIVE____ar_camera_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_camera_read(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_depth_get:(double)u arg1:(double)v
{
    return __EXT_NATIVE____ar_depth_get(u, v);
}
- (double)__EXT_NATIVE____ar_depth_is_available
{
    return __EXT_NATIVE____ar_depth_is_available();
}
- (double)__EXT_NATIVE____ar_depth_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_depth_read(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_light_get:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_light_get(__ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_plane_get_list:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_plane_get_list(__ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_plane_get:(double)plane arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_plane_get(plane, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_hit_test:(double)u arg1:(double)v arg2:(double)filter
{
    return __EXT_NATIVE____ar_hit_test(u, v, filter);
}
- (double)__EXT_NATIVE____ar_hit_test_ray:(double)ox arg1:(double)oy arg2:(double)oz arg3:(double)dx arg4:(double)dy arg5:(double)dz arg6:(double)filter
{
    return __EXT_NATIVE____ar_hit_test_ray(ox, oy, oz, dx, dy, dz, filter);
}
- (double)__EXT_NATIVE____ar_hit_test_get:(double)index arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_hit_test_get(index, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_anchor_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_anchor_create(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_anchor_create_from_hit:(double)index
{
    return __EXT_NATIVE____ar_anchor_create_from_hit(index);
}
- (double)__EXT_NATIVE____ar_anchor_get_list:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_anchor_get_list(__ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_anchor_destroy:(double)anchor
{
    return __EXT_NATIVE____ar_anchor_destroy(anchor);
}
- (double)__EXT_NATIVE____ar_anchor_is_tracked:(double)anchor
{
    return __EXT_NATIVE____ar_anchor_is_tracked(anchor);
}
- (double)__EXT_NATIVE____ar_face_get_list:(char*)__ret_buffer arg1:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_face_get_list(__ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_face_is_tracked:(double)face
{
    return __EXT_NATIVE____ar_face_is_tracked(face);
}
- (double)__EXT_NATIVE____ar_face_get_vertex_count:(double)face
{
    return __EXT_NATIVE____ar_face_get_vertex_count(face);
}
- (double)__EXT_NATIVE____ar_face_write:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_face_write(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_face_get_blend_shape:(double)face arg1:(char*)name
{
    return __EXT_NATIVE____ar_face_get_blend_shape(face, name);
}
- (double)__EXT_NATIVE____ar_pose_get:(double)kind arg1:(double)handle arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length
{
    return __EXT_NATIVE____ar_pose_get(kind, handle, __ret_buffer, __ret_buffer_length);
}
- (double)__EXT_NATIVE____ar_points_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE____ar_points_read(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE____ar_points_get_count
{
    return __EXT_NATIVE____ar_points_get_count();
}
- (double)__EXT_NATIVE____ar_frames_set_enabled:(double)enabled
{
    return __EXT_NATIVE____ar_frames_set_enabled(enabled);
}
- (double)__EXT_NATIVE____ar_frames_get_state
{
    return __EXT_NATIVE____ar_frames_get_state();
}
- (double)__EXT_NATIVE____ar_shutdown
{
    return __EXT_NATIVE____ar_shutdown();
}
- (double)__EXT_NATIVE__GMAR_invocation_handler:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMAR_invocation_handler(__arg_buffer, __arg_buffer_length);
}
- (double)__EXT_NATIVE__GMAR_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length
{
    return __EXT_NATIVE__GMAR_queue_buffer(__arg_buffer, __arg_buffer_length);
}
@end

