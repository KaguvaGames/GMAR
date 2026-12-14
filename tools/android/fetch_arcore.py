"""Fetches Google's ARCore C header and libraries into source/.../third_party/arcore (git-ignored).

They are not in this repository because Google licenses them under the ARCore Additional Terms of Service. Run once
before building the Android libraries:  python tools/android/fetch_arcore.py
The version must be the one GMAR.yy asks gradle for (ARCORE_VERSION is also read by tools/sync_yy.py)."""
import hashlib, io, os, sys, urllib.request, zipfile

ARCORE_VERSION = "1.58.0"
AAR = f"https://dl.google.com/dl/android/maven2/com/google/ar/core/{ARCORE_VERSION}/core-{ARCORE_VERSION}.aar"
HEADER = f"https://raw.githubusercontent.com/google-ar/arcore-android-sdk/v{ARCORE_VERSION}/libraries/include/arcore_c_api.h"
AAR_SHA256 = "250533f8e8a3190db715bdb704ae6c757d3fe9dac094690c35351d98ddc4a567"
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
DEST = os.path.join(ROOT, "source", "GMAR_gml", "extensions", "GMAR", "source", "third_party", "arcore")


def get(url):
    print("fetching", url)
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def main():
    aar = get(AAR)
    digest = hashlib.sha256(aar).hexdigest()
    if digest != AAR_SHA256:
        sys.exit(f"core-{ARCORE_VERSION}.aar has sha256 {digest}, expected {AAR_SHA256}: not used")
    os.makedirs(os.path.join(DEST, "include"), exist_ok=True)
    with zipfile.ZipFile(io.BytesIO(aar)) as z:
        for n in z.namelist():
            if n.startswith("jni/") and n.endswith("/libarcore_sdk_c.so"):
                path = os.path.join(DEST, *n.split("/"))
                os.makedirs(os.path.dirname(path), exist_ok=True)
                with open(path, "wb") as f:
                    f.write(z.read(n))
    with open(os.path.join(DEST, "include", "arcore_c_api.h"), "wb") as f:
        f.write(get(HEADER))
    with open(os.path.join(DEST, "VERSION"), "w") as f:
        f.write(ARCORE_VERSION + "\n")
    print("ARCore", ARCORE_VERSION, "in", os.path.normpath(DEST))


if __name__ == "__main__":
    main()
