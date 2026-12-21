#!/bin/bash
# Back up and patch the PARAM partition (bootloader splash images). Needs `adb root` (userdebug LineageOS).
#   ./write-param.sh            -> backup, patch, verify-write, reboot
#   ./write-param.sh restore    -> write backup/param-original.img back
# Partition: /dev/block/mmcblk0p8 is PARAM on the SM-P600 -- the script refuses to continue if the partition
# table does not say so. Writes are checked by SHA-256 and rolled back on mismatch.
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p backup
dev=/dev/block/mmcblk0p8
tablet(){ adb ${ADB_SERIAL:+-s "$ADB_SERIAL"} "$@"; }
tablet root >/dev/null; sleep 3; tablet wait-for-device
trap 'tablet unroot >/dev/null 2>&1 || true' EXIT
[ "$(tablet shell id -u | tr -d '\r')" = 0 ]
[ "$(tablet shell getprop ro.product.device | tr -d '\r')" = n1awifi ]
[ "$(tablet shell "readlink /dev/block/platform/dw_mmc.0/by-name/PARAM" | tr -d '\r')" = "$dev" ] || { echo "PARAM is not $dev here, stopping"; exit 1; }
sha(){ shasum -a 256 "$1" | cut -d' ' -f1; }
write(){  # $1 = local image
  want=$(sha "$1")
  tablet push "$1" /data/local/tmp/p.img >/dev/null
  [ "$(tablet shell sha256sum /data/local/tmp/p.img | cut -d' ' -f1)" = "$want" ] || { echo "transfer mismatch, not writing"; exit 1; }
  tablet shell "dd if=/data/local/tmp/p.img of=$dev bs=1048576 && sync && echo 3 > /proc/sys/vm/drop_caches"
  got=$(tablet shell "sha256sum $dev" | cut -d' ' -f1)
  [ "$got" = "$want" ] || { echo "VERIFY FAILED: wanted $want got $got"; return 1; }
  tablet shell rm /data/local/tmp/p.img; echo "written and verified: $want"
}
if [ "${1:-}" = restore ]; then write backup/param-original.img; exit; fi
[ -f backup/param-original.img ] || tablet exec-out "cat $dev" > backup/param-original.img
python3 -I patch_param.py backup/param-original.img backup/param-black.img
now=$(tablet shell "sha256sum $dev" | cut -d' ' -f1)
[ "$now" = "$(sha backup/param-original.img)" ] || [ "$now" = "$(sha backup/param-black.img)" ] || { echo "PARAM is neither the backup nor the patch, stopping"; exit 1; }
write backup/param-black.img || { echo "rolling back"; write backup/param-original.img; exit 1; }
echo "Reboot to check. Keep backup/param-original.img (and a copy off this machine)."
