#!/bin/bash
# Flash TWRP into BOTH the RECOVERY and BOOT partitions with samloader (Odin/Heimdall alternative for macOS).
# Why both: Samsung's stock boot restores stock recovery on the first normal boot, and entering recovery with
# the key combo (Vol Up + Home + Power) at exactly the right instant proved very hard. With TWRP in BOOT as
# well, every restart lands in TWRP; the LineageOS zip later overwrites BOOT with its own kernel.
# Cost: the stock Samsung Android no longer boots (restore means reflashing Samsung firmware).
# TWRP 3.7.0 does NOT fit the 8 MiB recovery partition of this tablet; 3.5.0 does.
#   twrp-3.5.0_9-0-lt03wifiue.img from https://dl.twrp.me/lt03wifiue/  (check the sha256 next to the download)
# This trips the Knox flag permanently. These commands are the ones used on a real SM-P600; this wrapper file
# itself was assembled afterwards and has not been run as a unit.
set -euo pipefail
IMG="${1:?usage: flash-twrp.sh twrp-3.5.0_9-0-lt03wifiue.img}"
SAMLOADER="${SAMLOADER:-samloader}"   # github.com/topjohnwu/samloader-rs  (v3.0.0 macOS universal)
[ "$(adb shell getprop ro.product.model | tr -d '\r')" = SM-P600 ] || { echo "SM-P600 not connected"; exit 1; }
adb reboot download
for i in $(seq 1 45); do "$SAMLOADER" detect >/dev/null 2>&1 && ok=1 && break; sleep 2; done
[ -n "${ok:-}" ] || { echo "download mode not detected"; exit 1; }
"$SAMLOADER" --verbose flash -p BOOT "$IMG" -p RECOVERY "$IMG"
echo "Flashed. The tablet may sit on the Downloading screen: hold Power ~8 s to power off, then power on."
echo "It should boot straight into TWRP. If TWRP asks about system: Keep Read Only (we wipe in install-rom.sh anyway)."
