/**
 * @function_partial __ar_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial __ar_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial __ar_is_available
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial __ar_is_session_supported
 * @param {Real} mode
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_camera_permission_status
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_camera_permission_request
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_simulation_set_enabled
 * @param {Bool} enabled
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_simulation_is_enabled
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial __ar_simulation_set_camera
 * @param {Real} x
 * @param {Real} y
 * @param {Real} z
 * @param {Real} yaw
 * @param {Real} pitch
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_simulation_set_tracking
 * @param {Real} tracking
 * @param {Real} reason
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_request
 * @param {Real} mode
 * @param {Struct.ArSessionOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_configure
 * @param {Struct.ArSessionOptions} options
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_pause
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_resume
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_end
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_get_state
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_get_mode
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_session_get_features
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_set_event_callback
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_clear_event_callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_frame_update
 * @param {Real} width
 * @param {Real} height
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_frame_get
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __ar_camera_get_method
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_camera_render
 * @param {Real} width
 * @param {Real} height
 * @param {Bool} top_first
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_camera_probe
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_camera_read
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} width
 * @param {Real} height
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_depth_get
 * @param {Real} u
 * @param {Real} v
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_depth_is_available
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial __ar_depth_read
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} width
 * @param {Real} height
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_light_get
 * @returns {Struct.ArLight}
 * @function_end
 */

/**
 * @function_partial __ar_plane_get_list
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __ar_plane_get
 * @param {Real} plane
 * @returns {Struct.ArPlane}
 * @function_end
 */

/**
 * @function_partial __ar_hit_test
 * @param {Real} u
 * @param {Real} v
 * @param {Real} filter
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_hit_test_ray
 * @param {Real} ox
 * @param {Real} oy
 * @param {Real} oz
 * @param {Real} dx
 * @param {Real} dy
 * @param {Real} dz
 * @param {Real} filter
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_hit_test_get
 * @param {Real} index
 * @returns {Struct.ArHit}
 * @function_end
 */

/**
 * @function_partial __ar_anchor_create
 * @param {Array[Real]} pose
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_anchor_create_from_hit
 * @param {Real} index
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_anchor_get_list
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __ar_anchor_destroy
 * @param {Real} anchor
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_anchor_is_tracked
 * @param {Real} anchor
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial __ar_face_get_list
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __ar_face_is_tracked
 * @param {Real} face
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial __ar_face_get_vertex_count
 * @param {Real} face
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_face_write
 * @param {Real} face
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_face_get_blend_shape
 * @param {Real} face
 * @param {String} name
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_pose_get
 * @param {Real} kind
 * @param {Real} handle
 * @returns {Array[Real]}
 * @function_end
 */

/**
 * @function_partial __ar_points_read
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_points_get_count
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_frames_set_enabled
 * @param {Bool} enabled
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_frames_get_state
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial __ar_shutdown
 * @function_end
 */

/**
 * @struct_partial ArSessionOptions
 * @member {Real} [plane_detection]
 * @member {Real} [light_mode]
 * @member {Real} [depth_mode]
 * @member {Bool} [auto_focus]
 * @member {Real} [depth_near]
 * @member {Real} [depth_far]
 * @member {Bool} [reset]
 * @struct_end
 */

/**
 * @struct_partial ArSupportResult
 * @member {Bool} success
 * @member {Real} code
 * @member {String} error
 * @member {Real} mode
 * @member {Bool} supported
 * @member {Bool} needs_install
 * @struct_end
 */

/**
 * @struct_partial ArPermissionResult
 * @member {Bool} success
 * @member {Real} code
 * @member {String} error
 * @member {Real} status
 * @struct_end
 */

/**
 * @struct_partial ArSessionResult
 * @member {Bool} success
 * @member {Real} code
 * @member {String} error
 * @member {Real} mode
 * @member {Real} features
 * @struct_end
 */

/**
 * @struct_partial ArEvent
 * @member {Real} type
 * @member {Real} handle
 * @member {Real} value
 * @member {Real} reason
 * @member {String} message
 * @struct_end
 */

/**
 * @struct_partial ArPlane
 * @member {Real} plane
 * @member {Real} type
 * @member {Real} label
 * @member {Bool} tracked
 * @member {Real} width
 * @member {Real} length
 * @member {Real} revision
 * @member {Array[Real]} pose
 * @member {Array[Real]} polygon
 * @struct_end
 */

/**
 * @struct_partial ArHit
 * @member {Real} type
 * @member {Real} distance
 * @member {Real} plane
 * @member {Array[Real]} pose
 * @struct_end
 */

/**
 * @struct_partial ArLight
 * @member {Bool} valid
 * @member {Real} intensity
 * @member {Real} temperature
 * @member {Real} red
 * @member {Real} green
 * @member {Real} blue
 * @member {Bool} has_direction
 * @member {Real} direction_x
 * @member {Real} direction_y
 * @member {Real} direction_z
 * @member {Real} main_red
 * @member {Real} main_green
 * @member {Real} main_blue
 * @member {Array[Real]} harmonics
 * @struct_end
 */

/**
 * @enum_partial ArError
 * @member Ok
 * @member NotSupported
 * @member NoSession
 * @member Busy
 * @member InvalidArgument
 * @member InvalidHandle
 * @member NoFrame
 * @member Failed
 * @member PermissionDenied
 * @member NotInstalled
 * @member CameraUnavailable
 * @member NotTracking
 * @member LimitReached
 * @member Cancelled
 * @enum_end
 */

/**
 * @enum_partial ArMode
 * @member World
 * @member Face
 * @enum_end
 */

/**
 * @enum_partial ArState
 * @member None
 * @member Starting
 * @member Running
 * @member Paused
 * @enum_end
 */

/**
 * @enum_partial ArPlaneDetection
 * @member None
 * @member Horizontal
 * @member Vertical
 * @member Both
 * @enum_end
 */

/**
 * @enum_partial ArLightMode
 * @member Off
 * @member Ambient
 * @member Hdr
 * @enum_end
 */

/**
 * @enum_partial ArDepthMode
 * @member Off
 * @member Auto
 * @enum_end
 */

/**
 * @enum_partial ArTracking
 * @member None
 * @member Limited
 * @member Normal
 * @enum_end
 */

/**
 * @enum_partial ArTrackingReason
 * @member None
 * @member Initializing
 * @member ExcessiveMotion
 * @member InsufficientFeatures
 * @member Relocalizing
 * @member InsufficientLight
 * @member CameraUnavailable
 * @member BadState
 * @enum_end
 */

/**
 * @enum_partial ArFeature
 * @member WorldTracking
 * @member HorizontalPlanes
 * @member VerticalPlanes
 * @member LightEstimation
 * @member LightHdr
 * @member Depth
 * @member PeopleOcclusion
 * @member FaceTracking
 * @member FaceBlendShapes
 * @member AutoFocus
 * @enum_end
 */

/**
 * @enum_partial ArPlaneType
 * @member HorizontalUp
 * @member HorizontalDown
 * @member Vertical
 * @enum_end
 */

/**
 * @enum_partial ArPlaneLabel
 * @member None
 * @member Wall
 * @member Floor
 * @member Ceiling
 * @member Table
 * @member Seat
 * @member Window
 * @member Door
 * @enum_end
 */

/**
 * @enum_partial ArHitFilter
 * @member PlanePolygon
 * @member PlaneBounds
 * @member PlaneInfinite
 * @member Estimated
 * @member Planes
 * @member Default
 * @member All
 * @enum_end
 */

/**
 * @enum_partial ArHitType
 * @member PlanePolygon
 * @member PlaneBounds
 * @member PlaneInfinite
 * @member Estimated
 * @enum_end
 */

/**
 * @enum_partial ArEventType
 * @member TrackingChanged
 * @member PlaneAdded
 * @member PlaneUpdated
 * @member PlaneRemoved
 * @member AnchorTracking
 * @member FaceAdded
 * @member FaceRemoved
 * @member SessionPaused
 * @member SessionResumed
 * @member SessionEnded
 * @member SessionError
 * @enum_end
 */

/**
 * @enum_partial ArPermission
 * @member NotDetermined
 * @member Denied
 * @member Granted
 * @enum_end
 */

