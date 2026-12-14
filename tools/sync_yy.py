"""Brings GMAR.yy up to date after an extgen run (extgen's patch mode owns only the function list).
Sets, every time (safe to run again): the targets, the extension options, the iOS frameworks and Info.plist text, the
Android permission, manifest entries and gradle dependency.   python tools/sync_yy.py"""
import json, os, re, sys, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
YY = os.path.join(ROOT, "source", "GMAR_gml", "extensions", "GMAR", "GMAR.yy")
ARCORE = re.search(r'ARCORE_VERSION = "([^"]+)"', open(os.path.join(ROOT, "tools", "android", "fetch_arcore.py")).read()).group(1)
HTML5 = 32
LABEL, BOOL, STRING = 5, 0, 2


def option(name, opt_type, default, display="", description=""):
    return {"$GMExtensionOption": "", "%Name": name, "defaultValue": default, "description": description,
            "displayName": display, "exportToINI": False, "extensionId": None,
            "guid": str(uuid.uuid5(uuid.NAMESPACE_URL, "gmar-option-" + name)), "hidden": False, "listItems": [],
            "name": name, "optType": opt_type, "resourceType": "GMExtensionOption", "resourceVersion": "2.0"}


OPTIONS = [
    option("__label_ios", LABEL, "iOS:"),
    option("ios_camera_permission", BOOL, "True", "Add the camera text",
           "Adds NSCameraUsageDescription to Info.plist. Without it iOS closes the game when AR starts. Turn it off only "
           "when another extension (GMCamera) already adds it: the key may be there once."),
    option("ios_camera_text", STRING, "This game uses the camera to place things in the room around you.", "Camera text",
           "Why the game wants the camera: iOS shows it when it asks the player."),
    option("ios_ar_required", BOOL, "False", "Only devices with ARKit",
           "Adds arkit to UIRequiredDeviceCapabilities: the App Store then offers the game only to devices that can run it."),
    option("__label_android", LABEL, "Android:"),
    option("android_ar_optional", BOOL, "True", "AR is optional",
           "On: the game installs everywhere and ar_session_request asks to install Google Play Services for AR when it is "
           "missing (com.google.ar.core = optional)."),
    option("android_ar_required", BOOL, "False", "AR is required",
           "On: Google Play offers the game only to ARCore devices and installs Google Play Services for AR with it "
           "(com.google.ar.core = required). Turn 'AR is optional' off when you turn this on: exactly one of the two."),
]

IOS = """
<YYIosPlist>
<toExpand condition='${YYEXTOPT_GMAR_ios_camera_permission}'>
<key>NSCameraUsageDescription</key>
<string>${YYEXTOPT_GMAR_ios_camera_text}</string>
</toExpand>
<toExpand condition='${YYEXTOPT_GMAR_ios_ar_required}'>
<key>UIRequiredDeviceCapabilities</key>
<array>
<string>arkit</string>
</array>
</toExpand>
</YYIosPlist>
"""

ANDROID = """
<YYAndroidManifestManifestInject>
<uses-permission android:name="android.permission.CAMERA" />
<uses-feature android:name="android.hardware.camera" android:required="false" />
<toExpand condition='${YYEXTOPT_GMAR_android_ar_required}'>
<uses-feature android:name="android.hardware.camera.ar" android:required="true" />
</toExpand>
</YYAndroidManifestManifestInject>

<YYAndroidManifestApplicationInject>
<toExpand condition='${YYEXTOPT_GMAR_android_ar_optional}'>
<meta-data android:name="com.google.ar.core" android:value="optional" />
</toExpand>
<toExpand condition='${YYEXTOPT_GMAR_android_ar_required}'>
<meta-data android:name="com.google.ar.core" android:value="required" />
</toExpand>
</YYAndroidManifestApplicationInject>

<YYAndroidGradleDependencies>
implementation 'com.google.ar:core:%s'
</YYAndroidGradleDependencies>
""" % ARCORE


def framework(name, weak=False, embed=0):
    return {"$GMExtensionFrameworkEntry": "", "%Name": name, "embed": embed, "name": name,
            "resourceType": "GMExtensionFrameworkEntry", "resourceVersion": "2.0", "weakReference": weak}


RUNNER_MEMORY = ["__Zn%sm%s" % (k, n) for k in "wa" for n in ("", "RKSt9nothrow_t")] + \
                ["__Zd%sPv%s" % (k, n) for k in "la" for n in ("", "m", "RKSt9nothrow_t")]


def main():
    with open(YY, encoding="utf-8") as f:
        d = json.load(f)
    native = next(f for f in d["files"] if f["filename"] == "GMAR.ext")
    native["copyToTargets"] = 9223372036854775807 & ~HTML5
    native["final"] = "__ar_shutdown"
    if not any(f["name"] == "__ar_shutdown" for f in native["functions"]):
        sys.exit("GMAR.yy has no __ar_shutdown: run extgen first")
    d["options"] = OPTIONS
    d["ioscodeinjection"] = IOS.replace("\n", "\r\n")
    d["androidcodeinjection"] = ANDROID.replace("\n", "\r\n")
    d["androidPermissions"] = []
    d["iosSystemFrameworkEntries"] = [framework(n + ".framework") for n in
                                      ("ARKit", "AVFoundation", "CoreVideo", "OpenGLES", "Foundation", "UIKit")]
    d["iosThirdPartyFrameworkEntries"] = [framework("GMAR.xcframework"), framework("GMARMemory.xcframework", embed=1)]
    # the runner's operator new and delete stay inside the game: tools/mac/ar_memory_framework.cpp says why
    d["maclinkerflags"] = '"-ObjC", "-Wl,%s"' % ",".join("-unexported_symbol," + n for n in RUNNER_MEMORY) # Igor puts it in a list as it is
    with open(YY, "w", encoding="utf-8", newline="\n") as f:
        json.dump(d, f, indent=2, ensure_ascii=False)
        f.write("\n")
    print("GMAR.yy: %d functions, %d options, ARCore %s" % (len(native["functions"]), len(OPTIONS), ARCORE))


if __name__ == "__main__":
    sys.exit(main())
