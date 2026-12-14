// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum ArError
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
}

enum ArMode
{
    World = 0,
    Face = 1
}

enum ArState
{
    None = 0,
    Starting = 1,
    Running = 2,
    Paused = 3
}

enum ArPlaneDetection
{
    None = 0,
    Horizontal = 1,
    Vertical = 2,
    Both = 3
}

enum ArLightMode
{
    Off = 0,
    Ambient = 1,
    Hdr = 2
}

enum ArDepthMode
{
    Off = 0,
    Auto = 1
}

enum ArTracking
{
    None = 0,
    Limited = 1,
    Normal = 2
}

enum ArTrackingReason
{
    None = 0,
    Initializing = 1,
    ExcessiveMotion = 2,
    InsufficientFeatures = 3,
    Relocalizing = 4,
    InsufficientLight = 5,
    CameraUnavailable = 6,
    BadState = 7
}

enum ArFeature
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
}

enum ArPlaneType
{
    HorizontalUp = 0,
    HorizontalDown = 1,
    Vertical = 2
}

enum ArPlaneLabel
{
    None = 0,
    Wall = 1,
    Floor = 2,
    Ceiling = 3,
    Table = 4,
    Seat = 5,
    Window = 6,
    Door = 7
}

enum ArHitFilter
{
    PlanePolygon = 1,
    PlaneBounds = 2,
    PlaneInfinite = 4,
    Estimated = 8,
    Planes = 1,
    Default = 9,
    All = 15
}

enum ArHitType
{
    PlanePolygon = 1,
    PlaneBounds = 2,
    PlaneInfinite = 4,
    Estimated = 8
}

enum ArEventType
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
}

enum ArPermission
{
    NotDetermined = 0,
    Denied = 1,
    Granted = 2
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.ArSessionOptions}
 */
function ArSessionOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2834851408;

    self.plane_detection = undefined;
    self.light_mode = undefined;
    self.depth_mode = undefined;
    self.auto_focus = undefined;
    self.depth_near = undefined;
    self.depth_far = undefined;
    self.reset = undefined;

}

/**
 * @returns {Struct.ArSupportResult}
 */
function ArSupportResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2184334808;

    self.success = undefined;
    self.code = undefined;
    self.error = undefined;
    self.mode = undefined;
    self.supported = undefined;
    self.needs_install = undefined;

}

/**
 * @returns {Struct.ArPermissionResult}
 */
function ArPermissionResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2005093516;

    self.success = undefined;
    self.code = undefined;
    self.error = undefined;
    self.status = undefined;

}

/**
 * @returns {Struct.ArSessionResult}
 */
function ArSessionResult() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 290705719;

    self.success = undefined;
    self.code = undefined;
    self.error = undefined;
    self.mode = undefined;
    self.features = undefined;

}

/**
 * @returns {Struct.ArEvent}
 */
function ArEvent() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 4165158070;

    self.type = undefined;
    self.handle = undefined;
    self.value = undefined;
    self.reason = undefined;
    self.message = undefined;

}

/**
 * @returns {Struct.ArPlane}
 */
function ArPlane() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1183478028;

    self.plane = undefined;
    self.type = undefined;
    self.label = undefined;
    self.tracked = undefined;
    self.width = undefined;
    self.length = undefined;
    self.revision = undefined;
    self.pose = undefined;
    self.polygon = undefined;

}

/**
 * @returns {Struct.ArHit}
 */
function ArHit() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3299282395;

    self.type = undefined;
    self.distance = undefined;
    self.plane = undefined;
    self.pose = undefined;

}

/**
 * @returns {Struct.ArLight}
 */
function ArLight() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 446837662;

    self.valid = undefined;
    self.intensity = undefined;
    self.temperature = undefined;
    self.red = undefined;
    self.green = undefined;
    self.blue = undefined;
    self.has_direction = undefined;
    self.direction_x = undefined;
    self.direction_y = undefined;
    self.direction_z = undefined;
    self.main_red = undefined;
    self.main_green = undefined;
    self.main_blue = undefined;
    self.harmonics = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __ArSessionOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArSessionOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArSessionOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: plane_detection, type: optional<Int32>
        if (is_undefined(self.plane_detection))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.plane_detection)) show_error($"{_where} :: self.plane_detection expected number", true);
            buffer_write(_buffer, buffer_s32, self.plane_detection);
        }

        // field: light_mode, type: optional<Int32>
        if (is_undefined(self.light_mode))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.light_mode)) show_error($"{_where} :: self.light_mode expected number", true);
            buffer_write(_buffer, buffer_s32, self.light_mode);
        }

        // field: depth_mode, type: optional<Int32>
        if (is_undefined(self.depth_mode))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.depth_mode)) show_error($"{_where} :: self.depth_mode expected number", true);
            buffer_write(_buffer, buffer_s32, self.depth_mode);
        }

        // field: auto_focus, type: optional<Bool>
        if (is_undefined(self.auto_focus))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.auto_focus)) show_error($"{_where} :: self.auto_focus expected bool", true);
            buffer_write(_buffer, buffer_bool, self.auto_focus);
        }

        // field: depth_near, type: optional<Float64>
        if (is_undefined(self.depth_near))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.depth_near)) show_error($"{_where} :: self.depth_near expected number", true);
            buffer_write(_buffer, buffer_f64, self.depth_near);
        }

        // field: depth_far, type: optional<Float64>
        if (is_undefined(self.depth_far))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.depth_far)) show_error($"{_where} :: self.depth_far expected number", true);
            buffer_write(_buffer, buffer_f64, self.depth_far);
        }

        // field: reset, type: optional<Bool>
        if (is_undefined(self.reset))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.reset)) show_error($"{_where} :: self.reset expected bool", true);
            buffer_write(_buffer, buffer_bool, self.reset);
        }

    }
}

/**
 * @func __ArSessionOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArSessionOptions}
 * @ignore
 */
function __ArSessionOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArSessionOptions();
    with (_inst)
    {
        // field: plane_detection, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.plane_detection = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.plane_detection = undefined;
        }

        // field: light_mode, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.light_mode = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.light_mode = undefined;
        }

        // field: depth_mode, type: optional<Int32>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.depth_mode = buffer_read(_buffer, buffer_s32);
        }
        else
        {
            self.depth_mode = undefined;
        }

        // field: auto_focus, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.auto_focus = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.auto_focus = undefined;
        }

        // field: depth_near, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.depth_near = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.depth_near = undefined;
        }

        // field: depth_far, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.depth_far = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.depth_far = undefined;
        }

        // field: reset, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.reset = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.reset = undefined;
        }

    }

    return _inst;
}

/**
 * @func __ArSupportResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArSupportResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArSupportResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: code, type: Int32
        if (!is_numeric(self.code)) show_error($"{_where} :: self.code expected number", true);
        buffer_write(_buffer, buffer_s32, self.code);

        // field: error, type: String
        if (!is_string(self.error)) show_error($"{_where} :: self.error expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error));
        buffer_write(_buffer, buffer_string, self.error);

        // field: mode, type: Int32
        if (!is_numeric(self.mode)) show_error($"{_where} :: self.mode expected number", true);
        buffer_write(_buffer, buffer_s32, self.mode);

        // field: supported, type: Bool
        if (!is_bool(self.supported)) show_error($"{_where} :: self.supported expected bool", true);
        buffer_write(_buffer, buffer_bool, self.supported);

        // field: needs_install, type: Bool
        if (!is_bool(self.needs_install)) show_error($"{_where} :: self.needs_install expected bool", true);
        buffer_write(_buffer, buffer_bool, self.needs_install);

    }
}

/**
 * @func __ArSupportResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArSupportResult}
 * @ignore
 */
function __ArSupportResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArSupportResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: code, type: Int32
        self.code = buffer_read(_buffer, buffer_s32);

        // field: error, type: String
        buffer_read(_buffer, buffer_u32);
        self.error = buffer_read(_buffer, buffer_string);

        // field: mode, type: Int32
        self.mode = buffer_read(_buffer, buffer_s32);

        // field: supported, type: Bool
        self.supported = bool(buffer_read(_buffer, buffer_bool));

        // field: needs_install, type: Bool
        self.needs_install = bool(buffer_read(_buffer, buffer_bool));

    }

    return _inst;
}

/**
 * @func __ArPermissionResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArPermissionResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArPermissionResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: code, type: Int32
        if (!is_numeric(self.code)) show_error($"{_where} :: self.code expected number", true);
        buffer_write(_buffer, buffer_s32, self.code);

        // field: error, type: String
        if (!is_string(self.error)) show_error($"{_where} :: self.error expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error));
        buffer_write(_buffer, buffer_string, self.error);

        // field: status, type: Int32
        if (!is_numeric(self.status)) show_error($"{_where} :: self.status expected number", true);
        buffer_write(_buffer, buffer_s32, self.status);

    }
}

/**
 * @func __ArPermissionResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArPermissionResult}
 * @ignore
 */
function __ArPermissionResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArPermissionResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: code, type: Int32
        self.code = buffer_read(_buffer, buffer_s32);

        // field: error, type: String
        buffer_read(_buffer, buffer_u32);
        self.error = buffer_read(_buffer, buffer_string);

        // field: status, type: Int32
        self.status = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __ArSessionResult_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArSessionResult} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArSessionResult_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: code, type: Int32
        if (!is_numeric(self.code)) show_error($"{_where} :: self.code expected number", true);
        buffer_write(_buffer, buffer_s32, self.code);

        // field: error, type: String
        if (!is_string(self.error)) show_error($"{_where} :: self.error expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error));
        buffer_write(_buffer, buffer_string, self.error);

        // field: mode, type: Int32
        if (!is_numeric(self.mode)) show_error($"{_where} :: self.mode expected number", true);
        buffer_write(_buffer, buffer_s32, self.mode);

        // field: features, type: Int32
        if (!is_numeric(self.features)) show_error($"{_where} :: self.features expected number", true);
        buffer_write(_buffer, buffer_s32, self.features);

    }
}

/**
 * @func __ArSessionResult_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArSessionResult}
 * @ignore
 */
function __ArSessionResult_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArSessionResult();
    with (_inst)
    {
        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: code, type: Int32
        self.code = buffer_read(_buffer, buffer_s32);

        // field: error, type: String
        buffer_read(_buffer, buffer_u32);
        self.error = buffer_read(_buffer, buffer_string);

        // field: mode, type: Int32
        self.mode = buffer_read(_buffer, buffer_s32);

        // field: features, type: Int32
        self.features = buffer_read(_buffer, buffer_s32);

    }

    return _inst;
}

/**
 * @func __ArEvent_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArEvent} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArEvent_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: Int32
        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: handle, type: Int32
        if (!is_numeric(self.handle)) show_error($"{_where} :: self.handle expected number", true);
        buffer_write(_buffer, buffer_s32, self.handle);

        // field: value, type: Int32
        if (!is_numeric(self.value)) show_error($"{_where} :: self.value expected number", true);
        buffer_write(_buffer, buffer_s32, self.value);

        // field: reason, type: Int32
        if (!is_numeric(self.reason)) show_error($"{_where} :: self.reason expected number", true);
        buffer_write(_buffer, buffer_s32, self.reason);

        // field: message, type: String
        if (!is_string(self.message)) show_error($"{_where} :: self.message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.message));
        buffer_write(_buffer, buffer_string, self.message);

    }
}

/**
 * @func __ArEvent_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArEvent}
 * @ignore
 */
function __ArEvent_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArEvent();
    with (_inst)
    {
        // field: type, type: Int32
        self.type = buffer_read(_buffer, buffer_s32);

        // field: handle, type: Int32
        self.handle = buffer_read(_buffer, buffer_s32);

        // field: value, type: Int32
        self.value = buffer_read(_buffer, buffer_s32);

        // field: reason, type: Int32
        self.reason = buffer_read(_buffer, buffer_s32);

        // field: message, type: String
        buffer_read(_buffer, buffer_u32);
        self.message = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

/**
 * @func __ArPlane_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArPlane} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArPlane_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: plane, type: Int32
        if (!is_numeric(self.plane)) show_error($"{_where} :: self.plane expected number", true);
        buffer_write(_buffer, buffer_s32, self.plane);

        // field: type, type: Int32
        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: label, type: Int32
        if (!is_numeric(self.label)) show_error($"{_where} :: self.label expected number", true);
        buffer_write(_buffer, buffer_s32, self.label);

        // field: tracked, type: Bool
        if (!is_bool(self.tracked)) show_error($"{_where} :: self.tracked expected bool", true);
        buffer_write(_buffer, buffer_bool, self.tracked);

        // field: width, type: Float64
        if (!is_numeric(self.width)) show_error($"{_where} :: self.width expected number", true);
        buffer_write(_buffer, buffer_f64, self.width);

        // field: length, type: Float64
        if (!is_numeric(self.length)) show_error($"{_where} :: self.length expected number", true);
        buffer_write(_buffer, buffer_f64, self.length);

        // field: revision, type: Int32
        if (!is_numeric(self.revision)) show_error($"{_where} :: self.revision expected number", true);
        buffer_write(_buffer, buffer_s32, self.revision);

        // field: pose, type: Float64[]
        if (!is_array(self.pose)) show_error($"{_where} :: self.pose expected array", true);
        var __length__ = array_length(self.pose);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.pose[_i])) show_error($"{_where} :: self.pose[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.pose[_i]);
        }

        // field: polygon, type: Float64[]
        if (!is_array(self.polygon)) show_error($"{_where} :: self.polygon expected array", true);
        var __length__ = array_length(self.polygon);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.polygon[_i])) show_error($"{_where} :: self.polygon[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.polygon[_i]);
        }

    }
}

/**
 * @func __ArPlane_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArPlane}
 * @ignore
 */
function __ArPlane_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArPlane();
    with (_inst)
    {
        // field: plane, type: Int32
        self.plane = buffer_read(_buffer, buffer_s32);

        // field: type, type: Int32
        self.type = buffer_read(_buffer, buffer_s32);

        // field: label, type: Int32
        self.label = buffer_read(_buffer, buffer_s32);

        // field: tracked, type: Bool
        self.tracked = bool(buffer_read(_buffer, buffer_bool));

        // field: width, type: Float64
        self.width = buffer_read(_buffer, buffer_f64);

        // field: length, type: Float64
        self.length = buffer_read(_buffer, buffer_f64);

        // field: revision, type: Int32
        self.revision = buffer_read(_buffer, buffer_s32);

        // field: pose, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.pose = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.pose[_i] = buffer_read(_buffer, buffer_f64);
        }

        // field: polygon, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.polygon = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.polygon[_i] = buffer_read(_buffer, buffer_f64);
        }

    }

    return _inst;
}

/**
 * @func __ArHit_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArHit} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArHit_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: type, type: Int32
        if (!is_numeric(self.type)) show_error($"{_where} :: self.type expected number", true);
        buffer_write(_buffer, buffer_s32, self.type);

        // field: distance, type: Float64
        if (!is_numeric(self.distance)) show_error($"{_where} :: self.distance expected number", true);
        buffer_write(_buffer, buffer_f64, self.distance);

        // field: plane, type: Int32
        if (!is_numeric(self.plane)) show_error($"{_where} :: self.plane expected number", true);
        buffer_write(_buffer, buffer_s32, self.plane);

        // field: pose, type: Float64[]
        if (!is_array(self.pose)) show_error($"{_where} :: self.pose expected array", true);
        var __length__ = array_length(self.pose);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.pose[_i])) show_error($"{_where} :: self.pose[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.pose[_i]);
        }

    }
}

/**
 * @func __ArHit_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArHit}
 * @ignore
 */
function __ArHit_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArHit();
    with (_inst)
    {
        // field: type, type: Int32
        self.type = buffer_read(_buffer, buffer_s32);

        // field: distance, type: Float64
        self.distance = buffer_read(_buffer, buffer_f64);

        // field: plane, type: Int32
        self.plane = buffer_read(_buffer, buffer_s32);

        // field: pose, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.pose = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.pose[_i] = buffer_read(_buffer, buffer_f64);
        }

    }

    return _inst;
}

/**
 * @func __ArLight_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.ArLight} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __ArLight_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: valid, type: Bool
        if (!is_bool(self.valid)) show_error($"{_where} :: self.valid expected bool", true);
        buffer_write(_buffer, buffer_bool, self.valid);

        // field: intensity, type: Float64
        if (!is_numeric(self.intensity)) show_error($"{_where} :: self.intensity expected number", true);
        buffer_write(_buffer, buffer_f64, self.intensity);

        // field: temperature, type: Float64
        if (!is_numeric(self.temperature)) show_error($"{_where} :: self.temperature expected number", true);
        buffer_write(_buffer, buffer_f64, self.temperature);

        // field: red, type: Float64
        if (!is_numeric(self.red)) show_error($"{_where} :: self.red expected number", true);
        buffer_write(_buffer, buffer_f64, self.red);

        // field: green, type: Float64
        if (!is_numeric(self.green)) show_error($"{_where} :: self.green expected number", true);
        buffer_write(_buffer, buffer_f64, self.green);

        // field: blue, type: Float64
        if (!is_numeric(self.blue)) show_error($"{_where} :: self.blue expected number", true);
        buffer_write(_buffer, buffer_f64, self.blue);

        // field: has_direction, type: Bool
        if (!is_bool(self.has_direction)) show_error($"{_where} :: self.has_direction expected bool", true);
        buffer_write(_buffer, buffer_bool, self.has_direction);

        // field: direction_x, type: Float64
        if (!is_numeric(self.direction_x)) show_error($"{_where} :: self.direction_x expected number", true);
        buffer_write(_buffer, buffer_f64, self.direction_x);

        // field: direction_y, type: Float64
        if (!is_numeric(self.direction_y)) show_error($"{_where} :: self.direction_y expected number", true);
        buffer_write(_buffer, buffer_f64, self.direction_y);

        // field: direction_z, type: Float64
        if (!is_numeric(self.direction_z)) show_error($"{_where} :: self.direction_z expected number", true);
        buffer_write(_buffer, buffer_f64, self.direction_z);

        // field: main_red, type: Float64
        if (!is_numeric(self.main_red)) show_error($"{_where} :: self.main_red expected number", true);
        buffer_write(_buffer, buffer_f64, self.main_red);

        // field: main_green, type: Float64
        if (!is_numeric(self.main_green)) show_error($"{_where} :: self.main_green expected number", true);
        buffer_write(_buffer, buffer_f64, self.main_green);

        // field: main_blue, type: Float64
        if (!is_numeric(self.main_blue)) show_error($"{_where} :: self.main_blue expected number", true);
        buffer_write(_buffer, buffer_f64, self.main_blue);

        // field: harmonics, type: Float64[]
        if (!is_array(self.harmonics)) show_error($"{_where} :: self.harmonics expected array", true);
        var __length__ = array_length(self.harmonics);
        buffer_write(_buffer, buffer_u32, __length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            if (!is_numeric(self.harmonics[_i])) show_error($"{_where} :: self.harmonics[_i] expected number", true);
            buffer_write(_buffer, buffer_f64, self.harmonics[_i]);
        }

    }
}

/**
 * @func __ArLight_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.ArLight}
 * @ignore
 */
function __ArLight_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new ArLight();
    with (_inst)
    {
        // field: valid, type: Bool
        self.valid = bool(buffer_read(_buffer, buffer_bool));

        // field: intensity, type: Float64
        self.intensity = buffer_read(_buffer, buffer_f64);

        // field: temperature, type: Float64
        self.temperature = buffer_read(_buffer, buffer_f64);

        // field: red, type: Float64
        self.red = buffer_read(_buffer, buffer_f64);

        // field: green, type: Float64
        self.green = buffer_read(_buffer, buffer_f64);

        // field: blue, type: Float64
        self.blue = buffer_read(_buffer, buffer_f64);

        // field: has_direction, type: Bool
        self.has_direction = bool(buffer_read(_buffer, buffer_bool));

        // field: direction_x, type: Float64
        self.direction_x = buffer_read(_buffer, buffer_f64);

        // field: direction_y, type: Float64
        self.direction_y = buffer_read(_buffer, buffer_f64);

        // field: direction_z, type: Float64
        self.direction_z = buffer_read(_buffer, buffer_f64);

        // field: main_red, type: Float64
        self.main_red = buffer_read(_buffer, buffer_f64);

        // field: main_green, type: Float64
        self.main_green = buffer_read(_buffer, buffer_f64);

        // field: main_blue, type: Float64
        self.main_blue = buffer_read(_buffer, buffer_f64);

        // field: harmonics, type: Float64[]
        var __length__ = buffer_read(_buffer, buffer_u32);
        self.harmonics = array_create(__length__);
        for (var _i = 0; _i < __length__; ++_i)
        {
            self.harmonics[_i] = buffer_read(_buffer, buffer_f64);
        }

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function __ar_get_version (no wrapper is required)


// Skipping function __ar_last_error (no wrapper is required)


// Skipping function __ar_is_available (no wrapper is required)


/**
 * @param {Real} _mode
 * @param {Function} _callback
 * @returns {Real}
 */
function __ar_is_session_supported(_mode, _callback)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMAR_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _mode, type: Int32
    if (!is_numeric(_mode)) show_error($"{_GMFUNCTION_} :: _mode expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _mode);

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ar_is_session_supported(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_camera_permission_status (no wrapper is required)


/**
 * @param {Function} _callback
 * @returns {Real}
 */
function __ar_camera_permission_request(_callback)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMAR_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ar_camera_permission_request(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_simulation_set_enabled (no wrapper is required)


// Skipping function __ar_simulation_is_enabled (no wrapper is required)


// Skipping function __ar_simulation_set_camera (no wrapper is required)


// Skipping function __ar_simulation_set_tracking (no wrapper is required)


/**
 * @param {Real} _mode
 * @param {Struct.ArSessionOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function __ar_session_request(_mode, _options, _callback)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMAR_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _mode, type: Int32
    if (!is_numeric(_mode)) show_error($"{_GMFUNCTION_} :: _mode expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _mode);

    // param: _options, type: optional<struct ArSessionOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 2834851408) show_error($"{_GMFUNCTION_} :: _options expected ArSessionOptions", true);
        __ArSessionOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ar_session_request(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Struct.ArSessionOptions} _options
 * @returns {Real}
 */
function __ar_session_configure(_options)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _options, type: struct ArSessionOptions
    if (_options.__uid != 2834851408) show_error($"{_GMFUNCTION_} :: _options expected ArSessionOptions", true);
    __ArSessionOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);

    var __return_value__ = ____ar_session_configure(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_session_pause (no wrapper is required)


// Skipping function __ar_session_resume (no wrapper is required)


// Skipping function __ar_session_end (no wrapper is required)


// Skipping function __ar_session_get_state (no wrapper is required)


// Skipping function __ar_session_get_mode (no wrapper is required)


// Skipping function __ar_session_get_features (no wrapper is required)


/**
 * @param {Function} _callback
 * @returns {Real}
 */
function __ar_set_event_callback(_callback)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMAR_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = ____ar_set_event_callback(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_clear_event_callback (no wrapper is required)


// Skipping function __ar_frame_update (no wrapper is required)


/**
 * @returns {Array[Real]}
 */
function __ar_frame_get()
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_frame_get(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

// Skipping function __ar_camera_get_method (no wrapper is required)


// Skipping function __ar_camera_render (no wrapper is required)


// Skipping function __ar_camera_probe (no wrapper is required)


/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _width
 * @param {Real} _height
 * @returns {Real}
 */
function __ar_camera_read(_buffer, _offset, _width, _height)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMAR_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _width, type: Int32
    if (!is_numeric(_width)) show_error($"{_GMFUNCTION_} :: _width expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _width);

    // param: _height, type: Int32
    if (!is_numeric(_height)) show_error($"{_GMFUNCTION_} :: _height expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _height);

    var __return_value__ = ____ar_camera_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_depth_get (no wrapper is required)


// Skipping function __ar_depth_is_available (no wrapper is required)


/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _width
 * @param {Real} _height
 * @returns {Real}
 */
function __ar_depth_read(_buffer, _offset, _width, _height)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMAR_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _width, type: Int32
    if (!is_numeric(_width)) show_error($"{_GMFUNCTION_} :: _width expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _width);

    // param: _height, type: Int32
    if (!is_numeric(_height)) show_error($"{_GMFUNCTION_} :: _height expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _height);

    var __return_value__ = ____ar_depth_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @returns {Struct.ArLight}
 */
function __ar_light_get()
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_light_get(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __ArLight_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @returns {Array[Real]}
 */
function __ar_plane_get_list()
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_plane_get_list(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_s32);
    }
    return __result__;
}

/**
 * @param {Real} _plane
 * @returns {Struct.ArPlane}
 */
function __ar_plane_get(_plane)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_plane_get(_plane, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    if (buffer_read(__ret_buffer__, buffer_bool))
    {
        __result__ = __ArPlane_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    else
    {
        __result__ = undefined;
    }
    return __result__;
}

// Skipping function __ar_hit_test (no wrapper is required)


// Skipping function __ar_hit_test_ray (no wrapper is required)


/**
 * @param {Real} _index
 * @returns {Struct.ArHit}
 */
function __ar_hit_test_get(_index)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_hit_test_get(_index, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    if (buffer_read(__ret_buffer__, buffer_bool))
    {
        __result__ = __ArHit_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    }
    else
    {
        __result__ = undefined;
    }
    return __result__;
}

/**
 * @param {Array[Real]} _pose
 * @returns {Real}
 */
function __ar_anchor_create(_pose)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _pose, type: Float64[]
    if (!is_array(_pose)) show_error($"{_GMFUNCTION_} :: _pose expected array", true);
    var __length__ = array_length(_pose);
    buffer_write(__args_buffer__, buffer_u32, __length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        if (!is_numeric(_pose[_i])) show_error($"{_GMFUNCTION_} :: _pose[_i] expected number", true);
        buffer_write(__args_buffer__, buffer_f64, _pose[_i]);
    }

    var __return_value__ = ____ar_anchor_create(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_anchor_create_from_hit (no wrapper is required)


/**
 * @returns {Array[Real]}
 */
function __ar_anchor_get_list()
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_anchor_get_list(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_s32);
    }
    return __result__;
}

// Skipping function __ar_anchor_destroy (no wrapper is required)


// Skipping function __ar_anchor_is_tracked (no wrapper is required)


/**
 * @returns {Array[Real]}
 */
function __ar_face_get_list()
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_face_get_list(buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_s32);
    }
    return __result__;
}

// Skipping function __ar_face_is_tracked (no wrapper is required)


// Skipping function __ar_face_get_vertex_count (no wrapper is required)


/**
 * @param {Real} _face
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function __ar_face_write(_face, _buffer, _offset)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _face, type: Int32
    if (!is_numeric(_face)) show_error($"{_GMFUNCTION_} :: _face expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _face);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMAR_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = ____ar_face_write(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_face_get_blend_shape (no wrapper is required)


/**
 * @param {Real} _kind
 * @param {Real} _handle
 * @returns {Array[Real]}
 */
function __ar_pose_get(_kind, _handle)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = ____ar_pose_get(_kind, _handle, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    var __length__ = buffer_read(__ret_buffer__, buffer_u32);
    __result__ = array_create(__length__);
    for (var _i = 0; _i < __length__; ++_i)
    {
        __result__[_i] = buffer_read(__ret_buffer__, buffer_f64);
    }
    return __result__;
}

/**
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function __ar_points_read(_buffer, _offset)
{
    var __available__ = __GMAR_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMAR_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = ____ar_points_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function __ar_points_get_count (no wrapper is required)


// Skipping function __ar_frames_set_enabled (no wrapper is required)


// Skipping function __ar_frames_get_state (no wrapper is required)


// Skipping function __ar_shutdown (no wrapper is required)


/// @ignore
function __GMAR_get_decoders()
{
    static __decoders__ = [
        __ArSessionOptions_decode,
        __ArSupportResult_decode,
        __ArPermissionResult_decode,
        __ArSessionResult_decode,
        __ArEvent_decode,
        __ArPlane_decode,
        __ArHit_decode,
        __ArLight_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMAR_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMAR_invocation_handler, __GMAR_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMAR_is_available()
{
    static __available__ = extension_exists("GMAR");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export ArError, ArMode, ArState, ArPlaneDetection, ArLightMode, ArDepthMode, ArTracking, ArTrackingReason, ArFeature, ArPlaneType, ArPlaneLabel, ArHitFilter, ArHitType, ArEventType, ArPermission, ArSessionOptions, ArSupportResult, ArPermissionResult, ArSessionResult, ArEvent, ArPlane, ArHit, ArLight, __ar_is_session_supported, __ar_camera_permission_request, __ar_session_request, __ar_session_configure, __ar_set_event_callback, __ar_frame_get, __ar_camera_read, __ar_depth_read, __ar_light_get, __ar_plane_get_list, __ar_plane_get, __ar_hit_test_get, __ar_anchor_create, __ar_anchor_get_list, __ar_face_get_list, __ar_face_write, __ar_pose_get, __ar_points_read
