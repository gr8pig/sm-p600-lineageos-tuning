#!/bin/bash
# Frame stats for keyboard open/close and app-to-home, per screen size. Coordinates are for 2560x1600.
. "$(dirname "$0")/ensure.sh"
ensure || exit 1
w=$(adb shell wm size | tail -1 | grep -oE "[0-9]+x[0-9]+" | tr x "\n" | sort -n | tail -1)
tx=$(( 450 * w / 2560 )); ty=$(( 145 * w / 2560 ))
stats() { awk -v n="$1" -F': ' '/^Total frames rendered/{f=$2} /^Janky frames:/{if(!j)j=$2} /^50th percentile/{a=$2} /^90th percentile/{b=$2; printf "  %-18s frames %4s | janky %s | p50 %s p90 %s\n", n, f, j, a, b; exit}'; }
sf() { awk -v n="$1" -F'= *' '/^totalFrames/{t=$2} /^missedFrames/{m=$2; printf "  %-18s screen frames %s, missed %s\n", n, t, m; exit}'; }

ensure; adb shell "am force-stop com.android.settings; am force-stop com.android.settings.intelligence; am start -W -a android.settings.SETTINGS >/dev/null; sleep 2; input tap $tx $ty; sleep 3; input keyevent 4; sleep 2
  dumpsys gfxinfo com.android.settings.intelligence reset >/dev/null; dumpsys gfxinfo com.android.inputmethod.latin reset >/dev/null
  input tap $tx $ty; sleep 2
  dumpsys SurfaceFlinger --timestats -clear -enable >/dev/null
  for i in 1 2 3 4 5 6; do input keyevent 4; sleep 1.5; input tap $((tx * 3)) $ty; sleep 1.5; done" >/dev/null
ensure; adb shell dumpsys SurfaceFlinger --timestats -dump | sf "keyboard"
adb shell dumpsys gfxinfo com.android.settings.intelligence | stats "keyboard (app)"
adb shell dumpsys gfxinfo com.android.inputmethod.latin | stats "keyboard (keys)"

ensure; adb shell 'input keyevent 3; sleep 2; dumpsys gfxinfo com.android.launcher3 reset >/dev/null; dumpsys SurfaceFlinger --timestats -clear -enable >/dev/null
  for i in 1 2 3 4 5 6; do am start -W -a android.settings.SETTINGS >/dev/null; sleep 1.5; input keyevent 3; sleep 1.5; done'
ensure; adb shell dumpsys SurfaceFlinger --timestats -dump | sf "go-home"
adb shell dumpsys gfxinfo com.android.launcher3 | stats "go-home (launcher)"
adb shell dumpsys SurfaceFlinger --timestats -disable >/dev/null
