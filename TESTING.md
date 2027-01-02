# Testing GMAR

## Without a device

| Test | Where | Command |
|---|---|---|
| Autotest: API, maths, error paths, events and rendering against the simulated room, then a tour of the demo pages | Windows, in a logged-in desktop session | `bash tools/windows/all.sh <out folder>` from the laptop, or `tools\windows\build.ps1` and `task.ps1` on the PC |
| The same | macOS | `bash tools/mac/run_mac.sh` |
| The "no AR here" answers in a browser | HTML5 | `bash tools/web/run_web.sh` |
| Drawing ARKit's camera image with OpenGL ES, and giving GameMaker its state back | iOS simulator | `bash tests/ios_gl/run.sh` |
| Frames for other extensions, with sanitizers | macOS or Linux | `bash tests/handoff/run.sh` |
| iOS compiles and links, device and simulator | macOS | `bash tools/mac/ios_build.sh` |
| Android compiles, all three ABIs | | `bash tools/android/build_native.sh` |
| The demo APK | Windows | `tools\android\build_apk.ps1` |

Pictures and `gmar_autotest_log.txt` are in the save folder (the scripts copy them to their output folder). The most
telling one is `gmar_autotest_view.png`: a flat magenta rectangle has to cover the table's top exactly.

**What these can't show:** that ARKit and ARCore really deliver what the code expects. Everything below needs a phone.

## On a device

Use a room with texture (a wooden floor, a rug, a table with things on it) and normal light. Start with **Self test** in
the demo's menu: it starts a real session and checks what can be checked in any room. Walk slowly while it runs, and
send `gmar_autotest_log.txt` and `gmar_autotest_camera.png` with a report.

Then, by hand. iOS and Android, each in portrait and landscape:

### 1. Start

- [ ] The menu says **World: supported**
- [ ] The first start asks for the camera. On iOS with the text of the extension option
- [ ] Refuse it: the page says why and nothing crashes. `ar_session_request` answers `PermissionDenied` again, without a
      new question on iOS. Allow it in the system's settings: the next start works
- [ ] Android, without Google Play Services for AR (uninstall its updates or disable it): the install screen comes, and
      after it the session starts by itself. Cancel it: `NotInstalled`
- [ ] Android device without ARCore: **not supported**, no crash, and the game installs

### 2. The camera image

- [ ] Upright, not mirrored, not stretched (hold up something round), in portrait and landscape
- [ ] Turn the phone with the page open: right again after at most a moment
- [ ] Colours like the phone's own camera app (blue stays blue: swapped chroma shows at once)
- [ ] The rest of the game draws normally: buttons, text, no flicker, no black textures
- [ ] `ar_frame_update` keeps the game at its frame rate (check `fps_real`)

### 3. Tracking and planes

- [ ] A grid grows over the floor within about 5 seconds of slow movement; a table gets its own; a wall too
- [ ] Planes lie **on** the surfaces, their outline follows the real edges roughly, and no plane is turned sideways (iOS 16+)
- [ ] Cover the camera: the hint changes, objects vanish. Uncover it: they come back in their places
- [ ] Shake the phone: "Move more slowly". A white wall: "more detail"

### 4. Placing

- [ ] Put the 10 cm cube down next to a ruler: it is 10 cm
- [ ] The robot stands on the floor and looks at you, where you tapped and not beside it
- [ ] Walk around it, 2 m away and back: it stays within a centimetre or two
- [ ] Tap before any plane is there: it still lands on something (estimated surface)
- [ ] On a wall, things stick out of it

### 5. Measuring tape

- [ ] Measure a table edge or an A4 sheet (29.7 cm): within about 1 cm at half a metre
- [ ] The line's ends stay on their points while you walk

### 6. Occlusion

- [ ] iPhone or iPad with LiDAR, or an ARCore device with depth: put the robot behind a chair: the chair hides it
- [ ] iPhone without LiDAR (A12 or newer): your hand or a person in front hides it
- [ ] Others: the button says **No depth** and everything still draws

### 7. Light

- [ ] The number at the top of **Place objects** is near 1 in a lit room and drops when you switch the light off

### 8. Faces

- [ ] The mask sits on the face and follows it, the same way round as the picture. **Check left and right**: close your
      left eye. If the mask moves against the face, the front camera's mirroring is wrong on this platform
- [ ] iOS: `eyeBlinkLeft` follows your left eye, `jawOpen` your mouth
- [ ] Leave the picture: the mask goes

### 8b. Dragon, wall and the new models (made 2027-01-01, not tried on a phone yet)

- [ ] **Dragon**: tap the floor behind a chair. On a device with depth the chair hides it; without depth it is drawn in front
- [ ] **Wall**: point at a wall with pictures or a pattern, tap it: the hole sits flat on the wall and stays there as you walk
- [ ] The toys, the tape and the three masks are drawn, the right size, and the mask fits the face
- [ ] Every page still runs smoothly (the models have more triangles than before)

### 9. Life cycle

- [ ] Go to the home screen for 10 seconds and come back: the camera goes on, objects return to their places
- [ ] Lock and unlock the phone; take a call (iOS); split screen (iPad, Android): AR pauses or goes on, nothing crashes
- [ ] Open and leave the AR pages 20 times: no growing memory, no freeze on leaving (ARCore needs seconds to close, in the
      background)
- [ ] After leaving an AR page the phone's camera light is off, and the camera app works
- [ ] Android: rotate during the permission question and during the install screen

### 10. With other extensions

- [ ] GMCamera has a camera open: `ar_session_request` answers `CameraUnavailable` (Android) or takes it over (iOS).
      Close it: AR starts
- [ ] `ar_frames_set_enabled(true)` with GMCamera in the game: the camera `ext:ar` shows up, and its picture is upright

### 11. Stores

- [ ] iOS archive: Info.plist has `NSCameraUsageDescription` **once** when GMCamera is in the game too (else turn GMAR's
      option off)
- [ ] Android bundle: `com.google.ar.core` is `optional`, `android.hardware.camera.ar` is not required, so Google Play
      still offers the game to devices without ARCore
