obj_ar_app.message = "";
// A struct, not this instance, gets the answers: on Android they can come after the page was left
support = { world: "checking...", face: "checking..." };
describe = method(undefined, function(_e)
{
    if (_e.supported) return _e.needs_install ? "supported (Google Play Services for AR will be installed)" : "supported";
    return "not supported on this device";
});
ar_is_session_supported(ArMode.World, method({ out: support, describe: describe }, function(_e) { out.world = describe(_e); }));
ar_is_session_supported(ArMode.Face, method({ out: support, describe: describe }, function(_e) { out.face = describe(_e); }));
