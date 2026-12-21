# 5 · Rollback

| Change | Undo |
|---|---|
| PARAM black logos | `scripts/write-param.sh restore` (needs `scripts/backup/param-original.img`) |
| Boot animation, charging animation, perfboost.rc, heap | `cd kit && ./assets.sh restore` (needs `kit/original/` from `pull-originals.sh`), then reboot |
| Clock-floor experiment (if still installed) | `adb root; adb shell 'mount -o remount,rw /; rm /system/etc/perfboost.sh /system/etc/init/perfboost.rc; mount -o remount,ro /'`; reboot. Reset floors without reboot: write `0` to `mali.0/dvfs_min_lock`, `-1` to `/sys/power/cpufreq_min_limit`, `0` to the MIF `min_freq` |
| Nyheter helper | `adb root; adb shell 'set -e; stop nyheter; mount -o remount,rw /; trap "mount -o remount,ro /" EXIT; rm -f /system/etc/init/nyheter.rc /system/bin/nyheter-publish /data/misc/nyheter/request /data/misc/nyheter/headlines; rmdir /data/misc/nyheter; sync'; adb unroot` then remove the widget/app |
| Animation scale | `adb shell settings put global window_animation_scale 1` (and `transition_animation_scale`, `animator_duration_scale`) |
| Battery saver / stay-awake | `settings delete global low_power_trigger_level`; `settings put global stay_on_while_plugged_in 2` |
| Everything incl. LineageOS | Reflash Samsung firmware (Odin/samloader). TWRP was written to `BOOT` as well, so stock Android will not boot until you do. Knox stays tripped. |

None of the kit scripts touches bootloader partitions other than the explicit `PARAM` step. After finishing, turn off *Rooted
debugging* and USB debugging.
