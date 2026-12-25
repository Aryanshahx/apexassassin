# REPAIR-7: independent Superior arms, grass, resources and privacy

This update starts from public main `83582efc24abf8bf3dabb68c084329c569da7cff` (REPAIR-6 plus the existing empty privacy-policy file).

* The ten Superior looks now use separate, cleaned knife-arm and free-arm layers cut from their supplied portraits. Each arm stays continuous across its elbow and hand; a shader bends its pixels while the shoulder rotates. The same Standard joint angles drive the animations, with a separated neutral free hand because the original painted hands shared a handle. All five independently equipped weapons remain on the gripping wrist. Original portrait files are retained, and Standard and other looks are not replaced. No foreign Standard legs are grafted onto the Superior looks.
* Grass patches are complete 2×2, 3×3, 2×3 or rotated 3×2 groups of 32-unit tiles. Prop-edge patches still touch their props, with the existing visual-only seam underlay. Neither grass nor this change alters walls, cover, collision or the navigation grids. Player-region and guard-access checks still apply.
* Cash, diamonds and keys have aligned, tappable plus buttons. Their panels explain in-game earning; they do not initiate a purchase or automatically award anything. Automatic home claim notices remain suppressed.
* Settings has a Privacy Policy button that opens the public GitHub page externally. `privacypolicy.md` is populated with the supplied developer contact. Review it whenever the app's data practices change.
* Existing tracked `assets/audio/hurt.mp3` and the REPAIR-6 damage-sound logic are preserved unchanged. No saves, unlocks, signing keys, workflow, audio or unrelated assets are replaced by this update.

The isolated test runner checks touch controls, the URL and policy, arm pivots and grips, grass placement and access, audio, progression, geometry and other regression suites. Actor-only software GL/GLES renders provide an additional artwork check; they are **not** a phone test. The separate Android workflow must be run after the update is published. A signature mismatch means stop and check the signing setup; never remove the installed app or clear its data to work around it.
