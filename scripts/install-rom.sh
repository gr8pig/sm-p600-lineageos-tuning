#!/bin/bash
# Wipes the SM-P600's data and installs the LineageOS zip from TWRP, surviving USB drops.
set -uo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
ROM="${1:?usage: install-rom.sh path/to/lineage-n1awifi.zip}"
WORK="${WORK:-$(mktemp -d)}"; mkdir -p "$WORK/chunks"
split -b 32m "$ROM" "$WORK/chunks/rom."
drops=0

ensure() {
  local i
  [ "$(adb get-state 2>/dev/null)" = recovery ] && return 0
  drops=$((drops+1)); echo "connection lost (#$drops), resetting USB"
  for i in $(seq 1 40); do
    python3 -I "$HERE/usbreset.py" ${TABLET_USB_ID:-18d1 d001} >/dev/null 2>&1; sleep 5
    [ "$(adb get-state 2>/dev/null)" = recovery ] && return 0
    [ $((i % 4)) = 0 ] && adb kill-server >/dev/null 2>&1
  done
  echo "could not reconnect"; exit 1
}
run() { ensure; adb shell "$1"; }

ensure
[ "$(run 'getprop ro.product.device' | tr -d '\r')" = lt03wifiue ] || { echo "unexpected device, stopping"; exit 1; }
echo "battery $(run 'cat /sys/class/power_supply/battery/capacity' | tr -d '\r')%, uptime $(run 'cut -d. -f1 /proc/uptime' | tr -d '\r')s"

echo "== wipe"
run 'twrp wipe data; twrp wipe cache; twrp wipe dalvik'
run 'rm -rf /data/media; mkdir -p /data/media/rom; sync'
run 'ls /data; df /data'

echo "== send ROM"
for f in "$WORK"/chunks/rom.*; do
  n=$(basename "$f"); want=$(md5 -q "$f"); good=0
  for try in 1 2 3 4 5 6; do
    ensure
    adb push "$f" "/data/media/rom/$n" >/dev/null 2>&1
    ensure
    [ "$(adb shell "md5sum /data/media/rom/$n" 2>/dev/null | awk '{print $1}')" = "$want" ] && { good=1; break; }
  done
  [ $good = 1 ] || { echo "piece $n failed"; exit 1; }
done
echo "all pieces verified"

run 'cd /data/media/rom && cat rom.?? > ../rom.zip && rm rom.?? && sync'
want=$(md5 -q "$ROM")
got=$(run 'md5sum /data/media/rom.zip' | awk '{print $1}')
[ "$want" = "$got" ] || { echo "zip on tablet does not match: $got"; exit 1; }
echo "zip on tablet matches"

echo "== install"
run 'twrp install /data/media/rom.zip' | tail -25
for i in $(seq 1 60); do
  log=$(run 'grep -E "e2fsck passed|Installation aborted|ERROR:|Writing chunk 10" /tmp/recovery.log | tail -8')
  echo "$log" | grep -qE "e2fsck passed|Installation aborted" && break
  sleep 5
done
echo "$log"
echo "$log" | grep -q "e2fsck passed" || { echo "install not confirmed"; exit 1; }
echo "$log" | grep -q "Installation aborted" && exit 1
sleep 10
run 'rm -rf /data/media; sync'
run 'dd if=/dev/zero of=/dev/block/platform/dw_mmc.0/by-name/OTA bs=4096 count=1 2>/dev/null; sync'
echo "== reboot into LineageOS (drops: $drops)"
ensure; adb reboot
