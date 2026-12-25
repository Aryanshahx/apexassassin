# MOBILE-1: phone and tablet preparation

MOBILE-1 contains the REPAIR-7 independent arms, complete grass patches, resource information controls, privacy link and damage-sound preservation. It adds the following without changing game rules or the saved-data schema:

* A conservative bounding check skips distant cover before the existing exact ray/rectangle test. Sight, shooting and routing still use the same intersections and update rates.
* Permanent blood splatters and footprints are retained beneath lights and cover. They redraw when the existing blood data changes, instead of being re-recorded on every dynamic frame.
* Notch and system-bar safe areas are converted from display to window/viewport coordinates. Insets are refreshed when they change, including without a window-size change. Home, collections, Settings, the wheel and end panels reflow or scale into the available area.
* Settings identifies this source/build as **BUILD: MOBILE-1 / REPAIR-7**. This label appears on a phone only after a new compatible build is installed.

The original portrait orientation, 720×1280 canvas-items/expand scaling, GL Compatibility renderer, Android preset, application ID, signing, saves, progression, all existing audio and the GitHub Actions workflow remain unchanged. The current Android preset selects arm64; this is not a promise of support for 32-bit-only phones or every device.

## Testing and limitations

`tools/run_red_scarf_tests.sh` uses isolated synthetic data. Its MOBILE-1 tests compare the old and new ray results on all 100 levels, exercise phone/tablet safe rectangles and responsive controls, and check the retained decal layer. The optional `tests/mobile_decal_render_probe.gd` compares old/new static decal rendering without launching a gameplay scene; it needs a working GL Compatibility display and should also be run with `--rendering-driver opengl3_es` where available. Desktop/headless and software rendering are **not** substitutes for testing on physical devices. Compare frame times, temperature, battery and touch/safe-area behavior on representative low-end and current Android phones/tablets and iPhone/iPad hardware.

## Android build and existing progress

Applying source files does not build or install an APK. Publish reviewed source and run the existing Android workflow separately if desired. Its debug APK may use a different signing key from an installed app. Verify that the package ID and signing certificate match the existing installation before attempting an update. If they do not match, stop and investigate; do **not** uninstall the app or clear its data. Keep an independent, verified backup if one is available through your normal device procedures.

## iPhone and iPad

No Apple project, signing credentials or iOS preset is invented or included. On a Mac, use Godot **4.7.2** with matching iOS export templates and Xcode, add an iOS export preset, select the appropriate phone/tablet and portrait options, and provide your own Apple team and bundle identifier. If updating an existing iOS installation, use the same app identity and proper signing/provisioning; do not remove the installed app to work around a mismatch. Export an Xcode project, configure signing in Xcode, then build and test on an iPhone and an iPad, including notches, home indicator, audio, touch, background/resume and saved progress. Review current Apple distribution and privacy requirements before release.

Godot's iOS export guide: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_ios.html
