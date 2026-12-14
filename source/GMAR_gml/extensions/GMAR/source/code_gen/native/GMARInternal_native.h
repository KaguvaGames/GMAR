// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class ArError : std::int32_t
    {
        Ok = 0,
        NotSupported = -1,
        NoSession = -2,
        Busy = -3,
        InvalidArgument = -4,
        InvalidHandle = -5,
        NoFrame = -6,
        Failed = -7,
        PermissionDenied = -8,
        NotInstalled = -9,
        CameraUnavailable = -10,
        NotTracking = -11,
        LimitReached = -12,
        Cancelled = -13
    };

    enum class ArMode : std::int32_t
    {
        World = 0,
        Face = 1
    };

    enum class ArState : std::int32_t
    {
        None = 0,
        Starting = 1,
        Running = 2,
        Paused = 3
    };

    enum class ArPlaneDetection : std::int32_t
    {
        None = 0,
        Horizontal = 1,
        Vertical = 2,
        Both = 3
    };

    enum class ArLightMode : std::int32_t
    {
        Off = 0,
        Ambient = 1,
        Hdr = 2
    };

    enum class ArDepthMode : std::int32_t
    {
        Off = 0,
        Auto = 1
    };

    enum class ArTracking : std::int32_t
    {
        None = 0,
        Limited = 1,
        Normal = 2
    };

    enum class ArTrackingReason : std::int32_t
    {
        None = 0,
        Initializing = 1,
        ExcessiveMotion = 2,
        InsufficientFeatures = 3,
        Relocalizing = 4,
        InsufficientLight = 5,
        CameraUnavailable = 6,
        BadState = 7
    };

    enum class ArFeature : std::int32_t
    {
        WorldTracking = 1,
        HorizontalPlanes = 2,
        VerticalPlanes = 4,
        LightEstimation = 8,
        LightHdr = 16,
        Depth = 32,
        PeopleOcclusion = 64,
        FaceTracking = 128,
        FaceBlendShapes = 256,
        AutoFocus = 512
    };

    enum class ArPlaneType : std::int32_t
    {
        HorizontalUp = 0,
        HorizontalDown = 1,
        Vertical = 2
    };

    enum class ArPlaneLabel : std::int32_t
    {
        None = 0,
        Wall = 1,
        Floor = 2,
        Ceiling = 3,
        Table = 4,
        Seat = 5,
        Window = 6,
        Door = 7
    };

    enum class ArHitFilter : std::int32_t
    {
        PlanePolygon = 1,
        PlaneBounds = 2,
        PlaneInfinite = 4,
        Estimated = 8,
        Planes = 1,
        Default = 9,
        All = 15
    };

    enum class ArHitType : std::int32_t
    {
        PlanePolygon = 1,
        PlaneBounds = 2,
        PlaneInfinite = 4,
        Estimated = 8
    };

    enum class ArEventType : std::int32_t
    {
        TrackingChanged = 1,
        PlaneAdded = 2,
        PlaneUpdated = 3,
        PlaneRemoved = 4,
        AnchorTracking = 5,
        FaceAdded = 6,
        FaceRemoved = 7,
        SessionPaused = 8,
        SessionResumed = 9,
        SessionEnded = 10,
        SessionError = 11
    };

    enum class ArPermission : std::int32_t
    {
        NotDetermined = 0,
        Denied = 1,
        Granted = 2
    };

}


namespace gm_structs
{
    struct ArSessionOptions;
    struct ArSupportResult;
    struct ArPermissionResult;
    struct ArSessionResult;
    struct ArEvent;
    struct ArPlane;
    struct ArHit;
    struct ArLight;

    struct ArSessionOptions
    {
        std::optional<std::int32_t> plane_detection;
        std::optional<std::int32_t> light_mode;
        std::optional<std::int32_t> depth_mode;
        std::optional<bool> auto_focus;
        std::optional<double> depth_near;
        std::optional<double> depth_far;
        std::optional<bool> reset;
    };

    struct ArSupportResult
    {
        bool success;
        std::int32_t code;
        std::string error;
        std::int32_t mode;
        bool supported;
        bool needs_install;
    };

    struct ArPermissionResult
    {
        bool success;
        std::int32_t code;
        std::string error;
        std::int32_t status;
    };

    struct ArSessionResult
    {
        bool success;
        std::int32_t code;
        std::string error;
        std::int32_t mode;
        std::int32_t features;
    };

    struct ArEvent
    {
        std::int32_t type;
        std::int32_t handle;
        std::int32_t value;
        std::int32_t reason;
        std::string message;
    };

    struct ArPlane
    {
        std::int32_t plane;
        std::int32_t type;
        std::int32_t label;
        bool tracked;
        double width;
        double length;
        std::int32_t revision;
        std::vector<double> pose;
        std::vector<double> polygon;
    };

    struct ArHit
    {
        std::int32_t type;
        double distance;
        std::int32_t plane;
        std::vector<double> pose;
    };

    struct ArLight
    {
        bool valid;
        double intensity;
        double temperature;
        double red;
        double green;
        double blue;
        bool has_direction;
        double direction_x;
        double direction_y;
        double direction_z;
        double main_red;
        double main_green;
        double main_blue;
        std::vector<double> harmonics;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::ArSessionOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::ArSessionOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.plane_detection);
        gm::wire::codec::writeValue(_buf, obj.light_mode);
        gm::wire::codec::writeValue(_buf, obj.depth_mode);
        gm::wire::codec::writeValue(_buf, obj.auto_focus);
        gm::wire::codec::writeValue(_buf, obj.depth_near);
        gm::wire::codec::writeValue(_buf, obj.depth_far);
        gm::wire::codec::writeValue(_buf, obj.reset);
    }

    template<>
    inline gm_structs::ArSessionOptions readValue<gm_structs::ArSessionOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArSessionOptions obj;
        obj.plane_detection = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.light_mode = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.depth_mode = gm::wire::codec::readOptional<std::int32_t>(_buf);
        obj.auto_focus = gm::wire::codec::readOptional<bool>(_buf);
        obj.depth_near = gm::wire::codec::readOptional<double>(_buf);
        obj.depth_far = gm::wire::codec::readOptional<double>(_buf);
        obj.reset = gm::wire::codec::readOptional<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArSupportResult>(gm::byteio::IByteWriter& _buf, const gm_structs::ArSupportResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.code);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.mode);
        gm::wire::codec::writeValue(_buf, obj.supported);
        gm::wire::codec::writeValue(_buf, obj.needs_install);
    }

    template<>
    inline gm_structs::ArSupportResult readValue<gm_structs::ArSupportResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArSupportResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::string>(_buf);
        obj.mode = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.supported = gm::wire::codec::readValue<bool>(_buf);
        obj.needs_install = gm::wire::codec::readValue<bool>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArPermissionResult>(gm::byteio::IByteWriter& _buf, const gm_structs::ArPermissionResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.code);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.status);
    }

    template<>
    inline gm_structs::ArPermissionResult readValue<gm_structs::ArPermissionResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArPermissionResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::string>(_buf);
        obj.status = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArSessionResult>(gm::byteio::IByteWriter& _buf, const gm_structs::ArSessionResult& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.code);
        gm::wire::codec::writeValue(_buf, obj.error);
        gm::wire::codec::writeValue(_buf, obj.mode);
        gm::wire::codec::writeValue(_buf, obj.features);
    }

    template<>
    inline gm_structs::ArSessionResult readValue<gm_structs::ArSessionResult>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArSessionResult obj;
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.code = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error = gm::wire::codec::readValue<std::string>(_buf);
        obj.mode = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.features = gm::wire::codec::readValue<std::int32_t>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArEvent>(gm::byteio::IByteWriter& _buf, const gm_structs::ArEvent& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.handle);
        gm::wire::codec::writeValue(_buf, obj.value);
        gm::wire::codec::writeValue(_buf, obj.reason);
        gm::wire::codec::writeValue(_buf, obj.message);
    }

    template<>
    inline gm_structs::ArEvent readValue<gm_structs::ArEvent>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArEvent obj;
        obj.type = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.handle = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.value = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.reason = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.message = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArPlane>(gm::byteio::IByteWriter& _buf, const gm_structs::ArPlane& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.plane);
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.label);
        gm::wire::codec::writeValue(_buf, obj.tracked);
        gm::wire::codec::writeValue(_buf, obj.width);
        gm::wire::codec::writeValue(_buf, obj.length);
        gm::wire::codec::writeValue(_buf, obj.revision);
        gm::wire::codec::writeValue(_buf, obj.pose);
        gm::wire::codec::writeValue(_buf, obj.polygon);
    }

    template<>
    inline gm_structs::ArPlane readValue<gm_structs::ArPlane>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArPlane obj;
        obj.plane = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.type = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.label = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.tracked = gm::wire::codec::readValue<bool>(_buf);
        obj.width = gm::wire::codec::readValue<double>(_buf);
        obj.length = gm::wire::codec::readValue<double>(_buf);
        obj.revision = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.pose = gm::wire::codec::readVector<double>(_buf);
        obj.polygon = gm::wire::codec::readVector<double>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArHit>(gm::byteio::IByteWriter& _buf, const gm_structs::ArHit& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.type);
        gm::wire::codec::writeValue(_buf, obj.distance);
        gm::wire::codec::writeValue(_buf, obj.plane);
        gm::wire::codec::writeValue(_buf, obj.pose);
    }

    template<>
    inline gm_structs::ArHit readValue<gm_structs::ArHit>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArHit obj;
        obj.type = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.distance = gm::wire::codec::readValue<double>(_buf);
        obj.plane = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.pose = gm::wire::codec::readVector<double>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::ArLight>(gm::byteio::IByteWriter& _buf, const gm_structs::ArLight& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.valid);
        gm::wire::codec::writeValue(_buf, obj.intensity);
        gm::wire::codec::writeValue(_buf, obj.temperature);
        gm::wire::codec::writeValue(_buf, obj.red);
        gm::wire::codec::writeValue(_buf, obj.green);
        gm::wire::codec::writeValue(_buf, obj.blue);
        gm::wire::codec::writeValue(_buf, obj.has_direction);
        gm::wire::codec::writeValue(_buf, obj.direction_x);
        gm::wire::codec::writeValue(_buf, obj.direction_y);
        gm::wire::codec::writeValue(_buf, obj.direction_z);
        gm::wire::codec::writeValue(_buf, obj.main_red);
        gm::wire::codec::writeValue(_buf, obj.main_green);
        gm::wire::codec::writeValue(_buf, obj.main_blue);
        gm::wire::codec::writeValue(_buf, obj.harmonics);
    }

    template<>
    inline gm_structs::ArLight readValue<gm_structs::ArLight>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::ArLight obj;
        obj.valid = gm::wire::codec::readValue<bool>(_buf);
        obj.intensity = gm::wire::codec::readValue<double>(_buf);
        obj.temperature = gm::wire::codec::readValue<double>(_buf);
        obj.red = gm::wire::codec::readValue<double>(_buf);
        obj.green = gm::wire::codec::readValue<double>(_buf);
        obj.blue = gm::wire::codec::readValue<double>(_buf);
        obj.has_direction = gm::wire::codec::readValue<bool>(_buf);
        obj.direction_x = gm::wire::codec::readValue<double>(_buf);
        obj.direction_y = gm::wire::codec::readValue<double>(_buf);
        obj.direction_z = gm::wire::codec::readValue<double>(_buf);
        obj.main_red = gm::wire::codec::readValue<double>(_buf);
        obj.main_green = gm::wire::codec::readValue<double>(_buf);
        obj.main_blue = gm::wire::codec::readValue<double>(_buf);
        obj.harmonics = gm::wire::codec::readVector<double>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::ArSessionOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArSupportResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArPermissionResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArSessionResult>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArEvent>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 4;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArPlane>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 5;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArHit>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 6;
    };

    template<>
    struct gm_struct_traits<gm_structs::ArLight>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 7;
    };

}

std::string __ar_get_version();
std::string __ar_last_error();
bool __ar_is_available();
std::int32_t __ar_is_session_supported(std::int32_t mode, const gm::wire::GMFunction& callback);
std::int32_t __ar_camera_permission_status();
std::int32_t __ar_camera_permission_request(const gm::wire::GMFunction& callback);
std::int32_t __ar_simulation_set_enabled(bool enabled);
bool __ar_simulation_is_enabled();
std::int32_t __ar_simulation_set_camera(double x, double y, double z, double yaw, double pitch);
std::int32_t __ar_simulation_set_tracking(std::int32_t tracking, std::int32_t reason);
std::int32_t __ar_session_request(std::int32_t mode, const std::optional<gm_structs::ArSessionOptions>& options, const gm::wire::GMFunction& callback);
std::int32_t __ar_session_configure(const gm_structs::ArSessionOptions& options);
std::int32_t __ar_session_pause();
std::int32_t __ar_session_resume();
std::int32_t __ar_session_end();
std::int32_t __ar_session_get_state();
std::int32_t __ar_session_get_mode();
std::int32_t __ar_session_get_features();
std::int32_t __ar_set_event_callback(const gm::wire::GMFunction& callback);
std::int32_t __ar_clear_event_callback();
std::int32_t __ar_frame_update(std::int32_t width, std::int32_t height);
std::vector<double> __ar_frame_get();
std::int32_t __ar_camera_get_method();
std::int32_t __ar_camera_render(std::int32_t width, std::int32_t height, bool top_first);
std::int32_t __ar_camera_probe();
std::int32_t __ar_camera_read(gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height);
double __ar_depth_get(double u, double v);
bool __ar_depth_is_available();
std::int32_t __ar_depth_read(gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height);
gm_structs::ArLight __ar_light_get();
std::vector<std::int32_t> __ar_plane_get_list();
std::optional<gm_structs::ArPlane> __ar_plane_get(std::int32_t plane);
std::int32_t __ar_hit_test(double u, double v, std::int32_t filter);
std::int32_t __ar_hit_test_ray(double ox, double oy, double oz, double dx, double dy, double dz, std::int32_t filter);
std::optional<gm_structs::ArHit> __ar_hit_test_get(std::int32_t index);
std::int32_t __ar_anchor_create(const std::vector<double>& pose);
std::int32_t __ar_anchor_create_from_hit(std::int32_t index);
std::vector<std::int32_t> __ar_anchor_get_list();
std::int32_t __ar_anchor_destroy(std::int32_t anchor);
bool __ar_anchor_is_tracked(std::int32_t anchor);
std::vector<std::int32_t> __ar_face_get_list();
bool __ar_face_is_tracked(std::int32_t face);
std::int32_t __ar_face_get_vertex_count(std::int32_t face);
std::int32_t __ar_face_write(std::int32_t face, gm::wire::GMBuffer buffer, std::int32_t offset);
double __ar_face_get_blend_shape(std::int32_t face, std::string_view name);
std::vector<double> __ar_pose_get(std::int32_t kind, std::int32_t handle);
std::int32_t __ar_points_read(gm::wire::GMBuffer buffer, std::int32_t offset);
std::int32_t __ar_points_get_count();
std::int32_t __ar_frames_set_enabled(bool enabled);
std::int32_t __ar_frames_get_state();
void __ar_shutdown();
