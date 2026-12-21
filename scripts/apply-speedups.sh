#!/bin/bash
# Non-root, reversible speed/battery settings that were applied on LineageOS 24 (SM-P600). See docs/03-speed-ups.md.
# Run with the tablet booted and USB debugging on. Safe to re-run.
set -u
a(){ adb ${ADB_SERIAL:+-s "$ADB_SERIAL"} "$@"; }
[ "$(a shell getprop ro.product.device | tr -d '\r')" = n1awifi ] || { echo "not an n1awifi"; exit 1; }
# 1. Animation scale. 0.5x was the first setting used; see docs for why 1x may feel smoother for keyboard/home transitions.
SCALE="${ANIM_SCALE:-0.5}"
for s in window_animation_scale transition_animation_scale animator_duration_scale; do a shell settings put global $s "$SCALE"; done
# 2. Stop background radio scans.
a shell 'settings put global wifi_scan_always_enabled 0; settings put global ble_scan_always_enabled 0'
# 3. Ahead-of-time compile the apps used constantly (takes minutes; uses storage).
for p in com.android.systemui com.android.settings com.android.launcher3 com.android.inputmethod.latin \
         org.lineageos.jelly com.android.documentsui com.android.providers.media.module org.lineageos.glimpse com.android.deskclock; do
  a shell "pm path $p >/dev/null 2>&1 && echo \"$p: \$(cmd package compile -m speed -f $p 2>&1 | grep -E 'Success|Fail|Error' | head -1)\""
done
a shell 'cmd package compile -m speed-profile -a 2>&1 | tail -1; cmd package bg-dexopt-job 2>&1 | tail -1'
# Optional: window blur off (tried; effect on frame stats was not recorded)
#   adb shell settings put global disable_window_blurs 1
echo done
