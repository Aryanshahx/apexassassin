# Apex Assassin — ARSENAL-1

This source update builds on the published MOBILE-1 / REPAIR-7 project. Settings identifies a build made from these sources as `BUILD: MOBILE-1 / REPAIR-7 / ARSENAL-1`.

## Changes

- Level and bonus wins and deliberately claimed missions show cash flying toward the wallet and play the supplied `money_collection.mp3` when sound is enabled. Guard drops and completion rewards retain their original accounting. A failed claim or completion save is not treated as paid; a failed completion offers **Retry Save**.
- Grass groups use full 32-unit tiles in only **4×4** or **2×1** rectangles. Placement still checks real floor, separation, player reachability and a guard-accessible entry.
- New players start with the free Standard look. Other Standard looks cost 200–2,800 cash, with a confirmation before spending. Existing players who previously had all Standard looks free keep access to all of them, including when their old character-selection file is their only saved file.
- Superior looks cost 40–120 diamonds, twice the previous price. Already-owned looks and pending locker rewards remain owned or available. All character bonuses, old loadout entitlements and combat stats remain unchanged.
- The character and weapon lists support swipes in both directions, the mouse wheel and fixed up/down buttons. Character category tabs stay visible while the list scrolls. A drag does not buy or equip a character.
- The 20 illustrated weapons in the supplied image replace the old visible weapon choices. They are cosmetic and use the player's existing combat stats. A saved old weapon is mapped to a pictured replacement; no old gameplay weapon entitlement is removed.

The supplied collection recording is added as `assets/audio/money_collection.mp3`. Existing audio, including `assets/audio/hurt.mp3`, is not replaced. Other existing project assets, the privacy policy, independent Superior arm animation, saved data, project/export identifiers and signing configuration are retained.

## Installation and publication

Use the ARSENAL-1 updater's read-only preflight, then `--apply` for a backed-up local source update. The updater does not uninstall an app, clear a phone, build an APK or push source. Its optional `--publish` is a separate, explicit action that would upload the reviewed source, new user-supplied audio and illustrated artwork to the public GitHub repository.

The Android workflow is a separate manual step. A new debug build may use a different signing key and fail to update an existing installation; do not uninstall the app or clear its data to work around a signature mismatch. These tests are headless source tests, not a real-device performance or installation test.
