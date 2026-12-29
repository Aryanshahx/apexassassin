#!/usr/bin/env bash
# Test in isolated temporary user-data directories. Never run suites against a real save.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."
GODOT="${GODOT:-godot}"
command -v "$GODOT" >/dev/null || { echo "Godot 4.7.2 not found: $GODOT" >&2; exit 1; }
case "$("$GODOT" --version)" in 4.7.2.*) ;; *) echo 'Expected Godot 4.7.2.' >&2; exit 1;; esac
TEST_TMP="$(mktemp -d "${TMPDIR:-/tmp}/apex-red-scarf-tests-XXXXXXXX")"
trap 'rm -rf -- "$TEST_TMP"' EXIT
mkdir -p "$TEST_TMP/import/data" "$TEST_TMP/import/config" "$TEST_TMP/import/cache"
# Import modifies only the project import cache; XDG paths isolate user settings and saves.
XDG_DATA_HOME="$TEST_TMP/import/data" XDG_CONFIG_HOME="$TEST_TMP/import/config" \
  XDG_CACHE_HOME="$TEST_TMP/import/cache" "$GODOT" --headless --path . --import
# These are the existing gameplay/progression suites, plus the new visual/save test.
# The old smoke/home/roster tests describe retired visuals. Adapted combat and
# locker tests preserve their gameplay checks but expect the new preview artwork.
# The randomized legacy traffic stress test is a separate optional diagnostic.
# Daily Rewards was superseded; the replacement suite tests streak migration and UI.
tests=(campaign_2000_test sprite_integrity_test refresh16_rig_test refresh16_ui_combat_test refresh15_outcome_test refresh14_ui_test refresh13_logic_test refresh13_ui_rig_test standard_character11_test refresh12_test win_streak11_test shop_settings_result9_test result_wheel8_test purchase_confirmation7_test selection_wheel6_test selection_fullscreen5_test reference_selection4_test selection_economy_footsteps_test selection_responsive_test mission_rewards_update_test shop_responsive_test peak_skills_shop_test grass_results2_test level_result_test grass_gap1_test polish1_regression_test arsenal_reward_update_test mobile_optimization_test repair7_independent_resources_policy_test repair6_continuity_hud_audio_test repair5_rewards_test gallery_rig_depth_v4_test roster_rewards_v3_test build_verification_test depth_grass_polish_test superior_bonus_grass_test special_enemies_and_missions_test background_music_test ten_character_selection_test ten_character_grass_test grass_contact_one_hit_test world_effects_and_ui_test movement_test roaming_test transition_test red_scarf_combat_test
 collision_test splash_test layout_test gate_test ten_characters_enemies_test player_path_test
 loot_speed_test button_feedback_test tap_audio_import_test five_looks_locker_test
 v72_deferred_locker_test v72_progression_test v72_key_audio_import_test
 five_looks_legacy_combat_test v64_path_stress_test
 v65_combat_audio_test v66_mechanics_test v67_behavior_test v71_visual_sync_test)
failed=()
first_error=0
record_failure() {
  failed+=("$1")
  if (( first_error == 0 )); then first_error=$2; fi
}
for test in "${tests[@]}"; do
  [ -f "tests/$test.gd" ] || { echo "Required test is missing: tests/$test.gd" >&2; exit 1; }
  sandbox="$TEST_TMP/$test"; mkdir -p "$sandbox/data" "$sandbox/config" "$sandbox/cache"
  echo "--- $test (isolated user data)"
  if APEX_REDSCARF_TEST_ROOT="$sandbox/data" APEX_FIVE_TEST_ROOT="$sandbox/data" XDG_DATA_HOME="$sandbox/data" \
    XDG_CONFIG_HOME="$sandbox/config" XDG_CACHE_HOME="$sandbox/cache" \
    timeout 300 "$GODOT" --headless --path . --script "tests/$test.gd" 2>&1 | tee "$sandbox/test.log"; then
    # Godot can exit successfully after a script error; do not silently pass it.
    if grep -Eq 'SCRIPT ERROR:|Parse Error:|Failed to load script' "$sandbox/test.log"; then
      echo "::error title=Godot script error::$test logged a script or parse error"
      record_failure "$test" 1
    fi
  else
    result=$?
    echo "::error title=Godot regression test failed::$test exited with status $result"
    grep '^FAIL:' "$sandbox/test.log" | head -n 5 | while IFS= read -r line; do
      echo "::error title=$test::$line"
    done || true
    record_failure "$test" "$result"
  fi
  if [[ "$test" == sprite_integrity_test && "$first_error" != 0 ]]; then
    echo "::error title=Sprite preflight failed::Fix the reported asset before running the gameplay suites"
    exit "$first_error"
  fi
done
for seed in 70000 71000 72000; do
  sandbox="$TEST_TMP/v71-start-$seed"; mkdir -p "$sandbox/data" "$sandbox/config" "$sandbox/cache"
  # Keep the original test and exit status, while surfacing the exact failed
  # seed and spotted/damaged summary as a public Actions annotation.
  if APEX_SAFETY_SEED="$seed" XDG_DATA_HOME="$sandbox/data" XDG_CONFIG_HOME="$sandbox/config" \
    XDG_CACHE_HOME="$sandbox/cache" timeout 120 "$GODOT" --headless --path . --script tests/v71_start_safety_test.gd 2>&1 | tee "$sandbox/safety.log"; then
    :
  else
    result=$?
    summary="$(grep -F 'V71 START SAFETY' "$sandbox/safety.log" | tail -n 1 || true)"
    echo "::error title=Start-safety test failed::seed $seed; status $result; $summary"
    record_failure "v71_start_safety_test-$seed" "$result"
  fi
done
if (( first_error != 0 )); then
  for name in "${failed[@]}"; do
    if [[ -f "$TEST_TMP/$name/test.log" ]]; then
      grep -m 3 -E 'FAIL:|SCRIPT ERROR:|Parse Error:|Failed to load script' "$TEST_TMP/$name/test.log" || true
    fi
  done
  echo "::error title=Failed Godot suites::${failed[*]}"
  exit "$first_error"
fi
echo 'Twelve-enemy abilities, missions, ten-character, complete-tile grass, world effects, UI, collision, combat and preserved-gameplay suites completed using isolated synthetic saves.'
