package ${YYAndroidPackageName};

import com.kaguvagames.gmar.GMARPlatform;

// The ar_* functions are C++ (GMARInternal calls them). This class only passes on what the activity tells GameMaker.
public final class GMAR extends GMARInternal {
    public GMAR() {
        GMARPlatform.attach(() -> RunnerActivity.CurrentActivity);
    }

    @Override
    public void onPause() {
        GMARPlatform.pause();
    }

    @Override
    public void onResume() {
        GMARPlatform.resume();
    }

    @Override
    public void onRequestPermissionsResult(int requestCode, String[] permissions, int[] grantResults) {
        GMARPlatform.permissionResult(requestCode);
    }
}
