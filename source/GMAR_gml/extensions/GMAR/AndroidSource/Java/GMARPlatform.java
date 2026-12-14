package com.kaguvagames.gmar;

import android.Manifest;
import android.app.Activity;
import android.content.Context;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.util.Log;
import android.view.Display;

import androidx.annotation.Keep;

/**
 * The few things GMAR's C++ (source/src/android/ar_arcore.cpp) needs from Java: the activity, the camera permission,
 * the screen's rotation, the activity's pause and resume, and a way onto the main thread. Its package is fixed so the
 * C++ can name the native methods; @Keep because C++ looks the others up by name.
 */
@Keep
public final class GMARPlatform {
    /** GameMaker's activity, whenever it is asked (it changes when Android recreates it). */
    public interface ActivitySource {
        Activity get();
    }

    private static final String TAG = "GMAR";
    private static final int REQUEST_CAMERA = 0x6A52; // below 65536, as Android asks
    private static final Handler MAIN = new Handler(Looper.getMainLooper());
    private static volatile ActivitySource source;
    private static volatile boolean nativeReady;

    private GMARPlatform() {}

    private static native void nativeInit();
    private static native void nativePause();
    private static native void nativeResume();
    private static native void nativePermission(boolean granted);
    private static native void nativeTask(long task);

    public static void attach(ActivitySource activity) {
        source = activity;
        if (nativeReady) return;
        try {
            System.loadLibrary("GMAR");
            nativeInit();
            nativeReady = true;
        } catch (Throwable t) { // an ABI without libarcore_sdk_c.so: AR is then simply not available
            Log.e(TAG, "GMAR can't start", t);
        }
    }

    public static void pause() {
        if (nativeReady) nativePause();
    }

    public static void resume() {
        if (nativeReady) nativeResume();
    }

    public static void permissionResult(int requestCode) {
        if (requestCode == REQUEST_CAMERA && nativeReady) nativePermission(cameraStatus() == 2);
    }

    // ---- called from C++ ----

    @Keep
    static Activity activity() {
        ActivitySource s = source;
        return s == null ? null : s.get();
    }

    /** ArPermission: 0 not asked yet, 1 denied, 2 granted. */
    @Keep
    static int cameraStatus() {
        Activity a = activity();
        if (a == null) return 0;
        if (a.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) return 2;
        return prefs(a).getBoolean("camera_asked", false) ? 1 : 0;
    }

    /** Shows Android's question (Android itself answers "no" without showing it after the player refused twice). */
    @Keep
    static void requestCamera() {
        MAIN.post(() -> {
            Activity a = activity();
            if (a == null) {
                nativePermission(false);
                return;
            }
            prefs(a).edit().putBoolean("camera_asked", true).apply();
            a.requestPermissions(new String[] {Manifest.permission.CAMERA}, REQUEST_CAMERA);
        });
    }

    /** Surface.ROTATION_0 to ROTATION_270. */
    @Keep
    @SuppressWarnings("deprecation")
    static int displayRotation() {
        Activity a = activity();
        if (a == null) return 0;
        Display d = Build.VERSION.SDK_INT >= 30 ? a.getDisplay() : a.getWindowManager().getDefaultDisplay();
        return d == null ? 0 : d.getRotation();
    }

    /** Runs a C++ task on the main thread (Google Play Services for AR has to be asked for there). */
    @Keep
    static void post(long task) {
        MAIN.post(() -> nativeTask(task));
    }

    private static SharedPreferences prefs(Context c) {
        return c.getSharedPreferences("gmar", Context.MODE_PRIVATE);
    }
}
