// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMARInternal_native.h"
#include "GMARInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMAR_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMAR_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE____ar_get_version()
{
    static std::string __result;
    __result = __ar_get_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE____ar_last_error()
{
    static std::string __result;
    __result = __ar_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE____ar_is_available()
{
    auto&& __result = __ar_is_available();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_is_session_supported(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: mode, type: Int32
    std::int32_t mode = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __ar_is_session_supported(mode, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_camera_permission_status()
{
    auto&& __result = __ar_camera_permission_status();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_camera_permission_request(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __ar_camera_permission_request(callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_simulation_set_enabled(double enabled)
{
    auto&& __result = __ar_simulation_set_enabled(static_cast<bool>(enabled));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_simulation_is_enabled()
{
    auto&& __result = __ar_simulation_is_enabled();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_simulation_set_camera(double x, double y, double z, double yaw, double pitch)
{
    auto&& __result = __ar_simulation_set_camera(static_cast<double>(x), static_cast<double>(y), static_cast<double>(z), static_cast<double>(yaw), static_cast<double>(pitch));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_simulation_set_tracking(double tracking, double reason)
{
    auto&& __result = __ar_simulation_set_tracking(static_cast<std::int32_t>(tracking), static_cast<std::int32_t>(reason));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_request(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: mode, type: Int32
    std::int32_t mode = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: options, type: optional<struct ArSessionOptions>
    std::optional<gm_structs::ArSessionOptions> options = gm::wire::codec::readOptional<gm_structs::ArSessionOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __ar_session_request(mode, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_configure(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: options, type: struct ArSessionOptions
    gm_structs::ArSessionOptions options = gm::wire::codec::readValue<gm_structs::ArSessionOptions>(__br);

    auto&& __result = __ar_session_configure(options);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_pause()
{
    auto&& __result = __ar_session_pause();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_resume()
{
    auto&& __result = __ar_session_resume();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_end()
{
    auto&& __result = __ar_session_end();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_get_state()
{
    auto&& __result = __ar_session_get_state();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_get_mode()
{
    auto&& __result = __ar_session_get_mode();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_session_get_features()
{
    auto&& __result = __ar_session_get_features();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_set_event_callback(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = __ar_set_event_callback(callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_clear_event_callback()
{
    auto&& __result = __ar_clear_event_callback();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_frame_update(double width, double height)
{
    auto&& __result = __ar_frame_update(static_cast<std::int32_t>(width), static_cast<std::int32_t>(height));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_frame_get(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_frame_get();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_camera_get_method()
{
    auto&& __result = __ar_camera_get_method();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_camera_render(double width, double height, double top_first)
{
    auto&& __result = __ar_camera_render(static_cast<std::int32_t>(width), static_cast<std::int32_t>(height), static_cast<bool>(top_first));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_camera_probe()
{
    auto&& __result = __ar_camera_probe();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_camera_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: width, type: Int32
    std::int32_t width = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: height, type: Int32
    std::int32_t height = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __ar_camera_read(buffer, offset, width, height);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_depth_get(double u, double v)
{
    auto&& __result = __ar_depth_get(static_cast<double>(u), static_cast<double>(v));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_depth_is_available()
{
    auto&& __result = __ar_depth_is_available();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_depth_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: width, type: Int32
    std::int32_t width = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: height, type: Int32
    std::int32_t height = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __ar_depth_read(buffer, offset, width, height);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_light_get(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_light_get();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct ArLight
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_plane_get_list(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_plane_get_list();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Int32[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_plane_get(double plane, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_plane_get(static_cast<std::int32_t>(plane));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: optional<struct ArPlane>
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_hit_test(double u, double v, double filter)
{
    auto&& __result = __ar_hit_test(static_cast<double>(u), static_cast<double>(v), static_cast<std::int32_t>(filter));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_hit_test_ray(double ox, double oy, double oz, double dx, double dy, double dz, double filter)
{
    auto&& __result = __ar_hit_test_ray(static_cast<double>(ox), static_cast<double>(oy), static_cast<double>(oz), static_cast<double>(dx), static_cast<double>(dy), static_cast<double>(dz), static_cast<std::int32_t>(filter));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_hit_test_get(double index, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_hit_test_get(static_cast<std::int32_t>(index));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: optional<struct ArHit>
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_anchor_create(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: pose, type: Float64[]
    std::vector<double> pose = gm::wire::codec::readVector<double>(__br);

    auto&& __result = __ar_anchor_create(pose);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_anchor_create_from_hit(double index)
{
    auto&& __result = __ar_anchor_create_from_hit(static_cast<std::int32_t>(index));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_anchor_get_list(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_anchor_get_list();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Int32[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_anchor_destroy(double anchor)
{
    auto&& __result = __ar_anchor_destroy(static_cast<std::int32_t>(anchor));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_anchor_is_tracked(double anchor)
{
    auto&& __result = __ar_anchor_is_tracked(static_cast<std::int32_t>(anchor));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_face_get_list(char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_face_get_list();
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Int32[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_face_is_tracked(double face)
{
    auto&& __result = __ar_face_is_tracked(static_cast<std::int32_t>(face));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_face_get_vertex_count(double face)
{
    auto&& __result = __ar_face_get_vertex_count(static_cast<std::int32_t>(face));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_face_write(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: face, type: Int32
    std::int32_t face = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __ar_face_write(face, buffer, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_face_get_blend_shape(double face, char* name)
{
    auto&& __result = __ar_face_get_blend_shape(static_cast<std::int32_t>(face), name);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_pose_get(double kind, double handle, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = __ar_pose_get(static_cast<std::int32_t>(kind), static_cast<std::int32_t>(handle));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: Float64[]
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE____ar_points_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = __ar_points_read(buffer, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_points_get_count()
{
    auto&& __result = __ar_points_get_count();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_frames_set_enabled(double enabled)
{
    auto&& __result = __ar_frames_set_enabled(static_cast<bool>(enabled));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_frames_get_state()
{
    auto&& __result = __ar_frames_get_state();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE____ar_shutdown()
{
    __ar_shutdown();
    return 0;
}

