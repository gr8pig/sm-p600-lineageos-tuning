#!/system/bin/sh
# Raise minimum clock speeds while the screen is on; release them when it is off.
# The thermal and low-battery limits (the maximums) still apply.
# Undo: delete this file and /system/etc/init/perfboost.rc, then restart.
GPU=/sys/devices/platform/mali.0/dvfs_min_lock
CPU=/sys/power/cpufreq_min_limit
MIF=/sys/class/devfreq/exynos5-busfreq-mif/min_freq
while true; do
  if [ "$(cat /sys/class/backlight/panel/brightness)" -gt 0 ] 2>/dev/null; then
    echo 420 > $GPU; echo 800000 > $CPU; echo 800000 > $MIF
  else
    echo 0 > $GPU; echo -1 > $CPU; echo 0 > $MIF
  fi
  sleep 1
done
