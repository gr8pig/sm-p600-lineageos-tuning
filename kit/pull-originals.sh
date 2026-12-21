#!/bin/bash
# Pull the tablet's current files into ./original/ (needed by assets.sh for hash-checked apply/restore) and
# derive the modified vendor build.prop (large-app heap ceiling 512m -> 384m).
set -euo pipefail
cd "$(dirname "$0")"; mkdir -p original
tablet(){ adb ${ADB_SERIAL:+-s "$ADB_SERIAL"} "$@"; }
[ "$(tablet shell getprop ro.product.device | tr -d '\r')" = n1awifi ]
tablet root >/dev/null; sleep 3; tablet wait-for-device
for p in /product/media/bootanimation.zip /product/etc/res/images/charger/battery_scale.png /vendor/build.prop; do
  tablet exec-out "cat $p" > "original/${p##*/}"
done
# perfboost.rc only exists if the clock-floor experiment (tuning/experiment-perfboost.*) was installed;
# assets.sh skips it when it is absent.
if tablet shell 'test -f /system/etc/init/perfboost.rc'; then
  tablet exec-out 'cat /system/etc/init/perfboost.rc' > original/perfboost.rc
  tablet exec-out 'cat /system/etc/perfboost.sh' > original/perfboost.sh
fi
sed 's/^dalvik.vm.heapsize=512m/dalvik.vm.heapsize=384m/' original/build.prop > build.prop
diff original/build.prop build.prop || true
tablet unroot >/dev/null 2>&1 || true
echo "Originals saved in kit/original/ -- keep them; they are your rollback."
