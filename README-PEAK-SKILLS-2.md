# Apex Assassin: one-hold Peak Skills and ad privacy diagnostics

This is a source update for the existing `0.7.2` game. It does not reset saves, change the Android signing key, publish a commit, or start an APK build.

## In-game controls

1. Press and hold the round **PEAK SKILLS** button at the lower left.
2. Without lifting, slide to **GRENADE** or **SMOKE**.
3. Release over that choice to use it. Grenades travel toward the nearest living enemy's position at the instant of release; the enemy can move during the throw. Smoke appears immediately at the player's position. No second selection or map-aim gesture is needed.

Releasing on the central circle or outside both choices cancels. Pausing, a cancelled touch or backgrounding also cancels. Empty stock, a failed save, or no living enemy for a grenade does not consume an item. Remaining stock persists, starting with three of each for new/migrated saves; replacements in Knives are 100 cash for a grenade and 75 for smoke. The separate Shop and 20-weapon selection are unchanged.

The initial gameplay tuning remains as before and still needs owner approval: a cover-blocked 100-world-unit lethal grenade blast, and a smoke radius of 85 units lasting six seconds. Smoke blocks sight and firing through the cloud but does not hide someone touching a guard. The new fire, sparks, pressure ring and drifting smoke are cosmetic; they do not change those rules.

The two original Drive recordings are used without transcoding:

- `assets/audio/peak_grenade.mp3`: SHA-256 `e654a159eeac24b2de85166d7e57f439abe01aa1097b804672a9b333eaf764de`.
- `assets/audio/peak_smoke.mp3`: SHA-256 `e1ddd59ef5e07bb4839de931fd3b9a8ea9fa535d7a93a39f1fddc595f2a93c11`.

The recordings are part of the source update. **If you commit and push them to the public repository, they become public.** The optional GitHub debug-build workflow also checks their exact hashes and requires explicit approval of project audio and temporary art.

## Diagnosing the ad privacy message

“3 of 3 ad views left” means the device-local allowance has not been spent; it does not mean an ad is loaded or privacy permission has been obtained. The old generic message did not identify the underlying failure.

- The Shop now shows the UMP error code and message, plus a distinct Java/UMP check diagnostic when applicable. The same diagnostic is written to the device log prefixed `[Ad privacy]`. Capture the full Shop message for troubleshooting; review or redact any identifying details before sharing logs publicly.
- Retry performs another privacy refresh even if the ad SDK was already initialized. An error does **not** imply permission. Only if the actual UMP `canRequestAds()` returns true may the app proceed using the SDK's existing state; the check is repeated before loading and showing an ad. A false result or unavailable bridge blocks the ad. Privacy choices remain available when UMP says they are required.
- Check the device connection and the *specific* error code/message. In AdMob, confirm that the account is approved and that any applicable privacy messages are published and associated with app ID `ca-app-pub-8874449394681109~2418323197`. Network, account, publisher-message configuration and the Android bridge are distinct possibilities; the previous message alone cannot distinguish them. See [Google's UMP setup and troubleshooting](https://developers.google.com/admob/android/privacy).
- Debug builds use Google's rewarded test unit `ca-app-pub-3940256099942544/5224354917`; release builds use `ca-app-pub-8874449394681109/7882402864`. Use test ads during testing; do not click live ads.
- The app retains under-age-of-consent treatment and a T maximum content rating. Ages 13+ alone do not determine the consent age in every jurisdiction. Review actual age treatment, privacy messages, Play disclosures and the policy with qualified advice.

Ads still require an explicit Watch action, award exactly one key only on the earned callback, and are limited to three device-local views per day. The local cap can be bypassed by clock/data changes. A crash after reserving a view may consume it, and an earned key whose save failed is retryable only while that process remains open.

## Test and build limitations

Run `GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64 bash tools/run_red_scarf_tests.sh` in the project. Tests use isolated synthetic saves; simulated consent results do not prove the real Android Java bridge, UMP form, publisher setup or ad delivery. Test those on a phone with test ads and appropriate privacy configurations before release.

The existing Android build action is manual and produces a debug preview. A different signing key cannot update an existing app: if installation is refused, **do not uninstall the existing app or clear its data**; find the original signing key and use a correctly signed upgrade. Before a Play release, also use the appropriate release signing and a higher version code.
