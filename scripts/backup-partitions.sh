#!/bin/bash
# Run with the tablet in TWRP. Copies critical partitions and /data to the Mac. Read-only on the tablet.
# The backup directory holds personal data and the unit-unique EFS calibration: keep it PRIVATE, never commit it.
set -uo pipefail
B="${BACKUP_DIR:-$HOME/SM-P600-backup-$(date +%F)}"
mkdir -p "$B/partitions" && chmod 700 "$B"

end=$(( $(date +%s) + 2400 ))
until [ "$(adb get-state 2>/dev/null)" = recovery ]; do
  [ "$(date +%s)" -lt $end ] || { echo "timed out waiting for TWRP"; exit 1; }
  sleep 3
done
echo "TWRP connected, battery $(adb shell cat /sys/class/power_supply/battery/capacity | tr -d '\r')%"
[ "$(adb shell getprop ro.product.device | tr -d '\r')" = lt03wifiue ] || echo "note: device reports $(adb shell getprop ro.product.device)"
adb shell 'mount | grep -q " /data " || mount /data'

fail=0
for p in EFS PARAM OTA PERSDATA RADIO m9kefs1 m9kefs2 m9kefs3 SYSTEM; do
  dev=/dev/block/platform/dw_mmc.0/by-name/$p
  adb exec-out "dd if=$dev bs=1048576 2>/dev/null" > "$B/partitions/$p.img"
  want=$(adb shell md5sum $dev | awk '{print $1}')
  got=$(md5 -q "$B/partitions/$p.img")
  if [ -n "$want" ] && [ "$want" = "$got" ]; then echo "$p ok $(stat -f %z "$B/partitions/$p.img") bytes"
  else echo "$p MISMATCH tablet=$want mac=$got"; fail=1; fi
done

adb exec-out 'cd /data && tar -cf - . 2>/tmp/tar.err' > "$B/data.tar"
tar -tvf "$B/data.tar" > "$B/data.list" || { echo "data.tar does not read back"; fail=1; }
echo "data.tar $(stat -f %z "$B/data.tar") bytes"
echo "files: tablet $(adb shell 'find /data -type f | wc -l' | tr -d ' \r') / archive $(grep -c '^-' "$B/data.list") (+ hard links $(grep -c '^h' "$B/data.list"))"
echo "tar messages:"; adb shell 'cat /tmp/tar.err' | head -15
echo "partition failures: $fail"
exit $fail
