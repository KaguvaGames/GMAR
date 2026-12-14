package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMARBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMAR");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMAR_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__GMAR_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI____ar_get_version();
    public static native String __EXT_JNI____ar_last_error();
    public static native double __EXT_JNI____ar_is_available();
    public static native double __EXT_JNI____ar_is_session_supported(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_camera_permission_status();
    public static native double __EXT_JNI____ar_camera_permission_request(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_simulation_set_enabled(double enabled);
    public static native double __EXT_JNI____ar_simulation_is_enabled();
    public static native double __EXT_JNI____ar_simulation_set_camera(double x, double y, double z, double yaw, double pitch);
    public static native double __EXT_JNI____ar_simulation_set_tracking(double tracking, double reason);
    public static native double __EXT_JNI____ar_session_request(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_session_configure(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_session_pause();
    public static native double __EXT_JNI____ar_session_resume();
    public static native double __EXT_JNI____ar_session_end();
    public static native double __EXT_JNI____ar_session_get_state();
    public static native double __EXT_JNI____ar_session_get_mode();
    public static native double __EXT_JNI____ar_session_get_features();
    public static native double __EXT_JNI____ar_set_event_callback(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_clear_event_callback();
    public static native double __EXT_JNI____ar_frame_update(double width, double height);
    public static native double __EXT_JNI____ar_frame_get(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_camera_get_method();
    public static native double __EXT_JNI____ar_camera_render(double width, double height, double top_first);
    public static native double __EXT_JNI____ar_camera_probe();
    public static native double __EXT_JNI____ar_camera_read(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_depth_get(double u, double v);
    public static native double __EXT_JNI____ar_depth_is_available();
    public static native double __EXT_JNI____ar_depth_read(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_light_get(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_plane_get_list(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_plane_get(double plane, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_hit_test(double u, double v, double filter);
    public static native double __EXT_JNI____ar_hit_test_ray(double ox, double oy, double oz, double dx, double dy, double dz, double filter);
    public static native double __EXT_JNI____ar_hit_test_get(double index, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_anchor_create(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_anchor_create_from_hit(double index);
    public static native double __EXT_JNI____ar_anchor_get_list(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_anchor_destroy(double anchor);
    public static native double __EXT_JNI____ar_anchor_is_tracked(double anchor);
    public static native double __EXT_JNI____ar_face_get_list(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_face_is_tracked(double face);
    public static native double __EXT_JNI____ar_face_get_vertex_count(double face);
    public static native double __EXT_JNI____ar_face_write(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_face_get_blend_shape(double face, String name);
    public static native double __EXT_JNI____ar_pose_get(double kind, double handle, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI____ar_points_read(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI____ar_points_get_count();
    public static native double __EXT_JNI____ar_frames_set_enabled(double enabled);
    public static native double __EXT_JNI____ar_frames_get_state();
    public static native double __EXT_JNI____ar_shutdown();
}