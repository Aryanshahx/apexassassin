# Apex Assassin — POLISH-1

This update builds on the published MOBILE-1 / REPAIR-7 / ARSENAL-1 source.
Settings identifies it as `BUILD: MOBILE-1 / REPAIR-7 / ARSENAL-1 / POLISH-1`.

## Changes

- The daily wheel has a new illustrated rim, pointer and prize icons, plus the supplied `assets/audio/wheel_spin.mp3`. The recording plays only when sound is enabled and stops when the wheel closes. The eight prizes, weights and once-per-day rule are unchanged.
- The selected prize and daily lock are saved together **when a spin starts**. Closing the wheel or app during the animation cannot forfeit a successfully saved reward. If saving fails, neither the reward nor the daily spin is consumed, and the button allows a retry.
- Home-screen cash, diamond and key artwork is larger; displayed balances remain the actual saved amounts. Guard cash drops and the cash collection animation are larger.
- Grass uses complete 4×4, 1×3 and 2×3 tile patches, with no more than two different sizes in one level. Prop-side patches touch the prop collision edge; their visual underlay closes the seam beneath transparent artwork. Open-floor patches and the existing collision, navigation and concealment checks remain.
- Eleven illustrated weapons have their diffuse exterior halos removed in both menu and held artwork, retaining their grip coordinates. The hammer's previously clipped bottom edge is restored. Existing weapons and ownership mappings are not replaced or reset.

Existing player progress, character ownership, combat stats, separate Superior arms, original damage recording, collection recording, application ID, version, signing configuration and Android workflow remain unchanged. No save reset or uninstall is part of this update.

## Verification and builds

`tools/run_red_scarf_tests.sh` runs the new POLISH-1 regression along with the existing suites and start-safety seeds, using disposable synthetic user data. The new test checks wheel save failures, interruption, audio settings and exact recordings, all 100 grass layouts, resource sizes and weapon anchors.

The existing `.github/workflows/android.yml` is the manual Android debug-build workflow. It requires the `approve_test_art_and_audio` checkbox before building an artifact. A GitHub helper can install this update, publish it **only when explicitly instructed**, and request that workflow. Publishing to the public repository exposes the new spin recording and revised art.

An Android debug APK requires a compatible signing certificate to update an existing installation. If Android reports a signature mismatch, do not uninstall the existing app or clear its data; preserve the existing installation and ask for review. An Android build is not an iOS build: iOS still requires building and testing the source with Godot and Xcode on a Mac.
