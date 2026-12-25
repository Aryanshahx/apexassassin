# GRASS-GAP-1

This small source update builds on the published POLISH-1 commit. It corrects gaps between grass and props without moving props or changing collisions, player saves, currencies, ownership, audio, app ID, version or signing settings.

- A patch placed against a prop still shares the prop's actual edge. The visual grass underlay now fills transparent edges on **every** prop touching that patch, not only the prop selected during placement.
- Placement rejects a strip of bare floor narrower than two existing 32-unit tiles between a grass patch and any prop with an overlapping edge (allowing a tiny rounding tolerance). A deliberately separate open-floor patch remains separate rather than being mistaken for a prop-side patch.
- All 100 existing levels retain two or three grass patches, including one prop-side patch and one open patch, with no more than two existing patch sizes per level. Placement stays deterministic and leaves player and guard collision unchanged.
- Settings identifies an installed build with `GRASS-GAP-1`.

## Scope of grass sizing

This is a **gap-only** correction. The current 4×4, 1×3 and 2×3 patch sizes remain measured in the existing 32-unit individual tiles. Four such tiles form one 2×2, 64-unit block. This update does not reinterpret those patch dimensions as counts of four-tile blocks. That distinction needs confirmation before changing physical coverage or level layouts.

## Tests

`tools/run_red_scarf_tests.sh` includes `tests/grass_gap1_test.gd`, which checks every grass patch against every prop in all 100 levels, shared edges and visual underlays, and unchanged obstacle and guard collision. It uses disposable synthetic user data.
