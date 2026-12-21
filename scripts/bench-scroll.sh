#!/bin/bash
# Scrolls the Settings list 3 times and prints the frame stats for each run.
for run in 1 2 3; do
  adb shell 'am force-stop com.android.settings; am start -W -a android.settings.SETTINGS >/dev/null; sleep 3
    dumpsys gfxinfo com.android.settings reset >/dev/null
    for i in 1 2 3 4 5 6; do input swipe 450 1350 450 500 250; sleep 0.6; input swipe 450 500 450 1350 250; sleep 0.6; done
    dumpsys gfxinfo com.android.settings' |
  awk -F': ' '/^Total frames rendered/{f=$2} /^Janky frames:/{if(!j)j=$2} /^50th percentile/{a=$2} /^90th percentile/{b=$2} /^99th percentile/{c=$2; printf "frames %s | janky %s | p50 %s p90 %s p99 %s\n", f, j, a, b, c; exit}'
done
adb shell 'echo "gpu time_in_state: $(cat /sys/devices/platform/mali.0/time_in_state 2>/dev/null | tr "\n" " ")"'
