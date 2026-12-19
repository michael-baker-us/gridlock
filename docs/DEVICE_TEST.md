# iPhone device acceptance

Open `build/release-1.3.0/ios/Gridlock.xcodeproj` in Xcode, select your development team and a connected and trusted iPhone, and use the Release configuration. The generated iPhone app is unsigned and requires signing before installation.

| Exercise | Expected result |
| --- | --- |
| Cold launch in airplane mode | Opening traffic and swipe hint appear. |
| Swipe in each direction from either comfortable thumb position | All eligible groups in the corresponding direction release, with a ring at every affected crossing. |
| Swipe right on Park Avenue, up on Downtown | Multiple crossing releases with one gesture. |
| Swipe right or down on Bakery District | Traffic reaches the roundabout approach, then enters on the matching swipe when the circle is free. Both routes clear safely. |
| Hold a second finger, tap, or cancel a short swipe | No accidental additional release. |
| Ignore a full queue | Three curb marks drain, affected queue is highlighted and the game freezes at loss. |
| Swipe up after loss or completion | Retry the current layout or enter the next level. |
| Pause, background and resume | No elapsed simulation time or stale touch. |
| Reload after unlocking levels and changing settings | Per-level records, unlocks and preferences persist. |
| Disable sound, haptics and motion | Arrow and queue cues remain readable. |

Test at least 50 strokes from each grip on compact and large iPhones, including projected-axis swipes. Measure first feedback, retry motion and cold launch using high-frame-rate video. Run a 900-second stress session with `-- --stress-seconds=900` in the Xcode Run arguments on the oldest supported phone, and record frame timing, temperature and energy. The proposed targets are 95% correct gestures, p95 response within 50 ms, cold launch within two seconds, retry within 250 ms and 95% of frames under 18 ms. These are physical-device targets and remain unmeasured until a signed build runs on hardware.
