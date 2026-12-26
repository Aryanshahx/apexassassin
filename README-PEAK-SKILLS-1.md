# Apex Assassin: Peak Skills, Shop and Rewarded Keys

This is a source update for the `0.7.2` project. It does not reset saved games, change signing keys, automatically publish to GitHub, or automatically build an APK.

## Skills and shop

- Existing and new saves start with three hand grenades and three smoke grenades. Unused stock persists across levels and restarts. In **Knives**, the Peak Skills section sells one replacement grenade for 100 cash and one smoke for 75 cash; the 20-weapon selection remains separate.
- In a level, press and hold the round **PEAK SKILLS** button, slide to grenade or smoke, and release without lifting in between. Grenade travels toward the nearest living enemy at release; smoke deploys immediately at the player. Release on the centre or outside a choice to cancel. No stock is spent for a cancelled gesture, an empty skill, a failed save, or a grenade with no living target. See `README-PEAK-SKILLS-2.md` for the revised controls and privacy diagnostics.
- Initial gameplay tuning, pending owner approval: the grenade has a 100-world-unit, cover-blocked lethal radius; smoke has an 85-unit radius and lasts six seconds. Smoke blocks sight and firing through the cloud but, like grass, does not conceal a player physically touching a guard. These numbers are configurable in `scripts/game/level.gd`.
- The home Shop button and cash, diamond and key plus buttons open the separate Shop. Only a key-ad reward was specified. Cash and diamond ads/purchases are intentionally not enabled without agreed reward amounts and ad units.

## Optional key ads

A player must choose **Watch Ad**; an earned-reward callback gives exactly one key. Dismissal alone gives none. Up to three ad views are reserved per local device day, including an ad that is closed without earning a reward. A failed-to-show callback attempts to return the reserved view. The limit uses the device's date and a local save, not a trusted server: a clock or data reset can bypass it. A crash after reservation but before display can consume a slot. If a save fails after earning a reward, the game offers a retry during that session; a process shutdown before a successful save can lose that pending retry. No server-side verification or cross-device reward recovery is included.

A third key creates the existing deferred locker board. Additional earned keys are saved for later boards rather than discarded. The usual level-win requirement before opening a new board remains in effect.

## AdMob and privacy checks before release

- Android application ID: `ca-app-pub-8874449394681109~2418323197`; production rewarded-key unit: `ca-app-pub-8874449394681109/7882402864`. Debug builds use Google's rewarded **test** unit `ca-app-pub-3940256099942544/5224354917` instead. Never test by clicking a live ad.
- The Poing Studios AdMob plugin is vendored under `addons/admob` with its MIT license. Its Android Gradle libraries and Google dependencies are required. The editor does not automatically download plugin binaries. The Android export enables internet access and requires Android 7.0 / API 24 or newer.
- The app attempts UMP consent refresh and required forms, checks UMP `canRequestAds()` through Godot's Android Java bridge, and fails closed if that check is unavailable. It sets under-age-of-consent treatment and a T maximum content rating. **Ages 13+ alone do not establish consent age in every region.** Configure and publish the appropriate AdMob/UMP messages and review the treatment with qualified privacy advice.
- Review `privacypolicy.md` and Play Console's Data safety, ads, target audience and applicable age/privacy declarations against the final SDKs and actual practices. Ad availability, consent messages, privacy options, connectivity failures, repeated callbacks and the Java bridge require Android device testing. The privacy choices button is shown when UMP reports it is required.
- The debug APK workflow is manual and requires explicit approval of the included temporary art/audio. A debug APK may be signed with a different key than the installed app. If Android refuses the update, do not uninstall the app or clear its data; identify the original signing key or use a correctly signed upgrade.

## Local tests

With Godot `4.7.2` installed, run `GODOT=/path/to/godot bash tools/run_red_scarf_tests.sh` from the project root. The runner creates isolated synthetic user-data directories. It does not test a phone, real advertising delivery, publisher setup, or live consent forms.
