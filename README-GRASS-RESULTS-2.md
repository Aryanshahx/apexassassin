# GRASS-RESULTS-2

This source update follows the published GRASS-GAP-1 revision. It changes the grass placement/rendering and the level result presentation without changing level data, prop collision, progression rules, save format, audio, weapons or the Android package configuration.

## Grass

- Four existing 32×32 tiles are treated as one 2×2 grass unit. **Assumption:** the previously requested 4×4, 1×3 and 2×3 dimensions count these whole grass units. The arrangement and unit interpretation were not explicitly confirmed.
- Patches are complete rectangles of 4×4, 1×3 or 2×3 grass units, with rotations permitted and no more than two distinct sizes per level. There are no standalone 1×1 grass units or individual grass tiles.
- Every level retains a prop-edge patch. A separate open-floor patch is preferred when a bounded search finds a safe location; crowded maps fall back to additional prop-edge patches. No blockers are moved.
- Nearby grass either shares a real prop edge or is clearly separated: short side and diagonal gaps and point-only corner contacts are rejected. Grass can continue beneath overlapping props, but only up to one quarter of a patch is covered. At both flush edges and partial overlaps, the floor underlay extends to the actual visible prop silhouette, accounting for transparent artwork. Repeated prop-art parts and multiple approach sides are handled separately. The upper grass canopy remains clipped around cover. Underlay is visual only and does not change collision or stealth.
- The checks sample visible connectivity after all prop occluders, exposed player reachability, guard entry, geometry and alpha profiles on the 100 authored levels. Sampling and desktop screenshots do not guarantee every visual edge on every device.

## Result screens

Wins, bonus wins and defeats use new character-portrait result cards. Normal victories show stars and the existing earned cash/diamond totals; bonus victories and already-claimed bonuses retain their existing rules. Defeats show eliminations. Next Level, Bonus Level, Retry and Home use the existing navigation actions. Rapid repeated input is ignored once an action is taken.

Completion is still saved by the existing GameState before the win screen is displayed. A failed save still offers Retry Save; locker rewards continue to appear above the result when eligible. No saved data is reset or migrated by this update.

## Checks and limitations

`tests/grass_results2_test.gd` and `tests/level_result_test.gd` join the existing isolated-save suite in `tools/run_red_scarf_tests.sh`. The result-flow test deliberately obstructs its disposable save path twice to check failure recovery, so two expected `Could not write save file` errors appear in its log.

For an optional display-backed visual seam regression, run `godot --audio-driver Dummy --path . --script tests/grass_alpha_gpu_test.gd`. It exercises flush and partially overlapping transparent props on all four sides; it needs a graphical display and must not be run with `--headless`.

The tests run on desktop Godot and use synthetic touch events and saves. They are not a substitute for playing the updated build on the target phone. Local installation, public Git publication and the optional Android debug-build workflow are separate actions.
