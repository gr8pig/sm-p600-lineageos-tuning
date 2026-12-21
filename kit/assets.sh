#!/bin/bash
set -eu
cd "$(dirname "$0")"
device="${ADB_SERIAL:-$(adb get-serialno)}"
tablet(){ adb -s "$device" "$@"; }
[ "$(tablet shell getprop ro.product.device)" = n1awifi ]
[ "$(tablet shell id -u)" = 0 ]
from=original
to=.
if [ "${1:-}" = restore ];then from=.; to=original;fi
for path in /product/media/bootanimation.zip /product/etc/res/images/charger/battery_scale.png /system/etc/init/perfboost.rc /vendor/build.prop;do
 name=${path##*/}
 tablet shell "test -f $path" || { echo "skip (not on device): $path"; continue; }
 mode=644
 if [ "$name" = build.prop ];then mode=600;fi
 remote=$(tablet shell sha256sum "$path"|cut -d' ' -f1)
 if [ "$remote" = "$(shasum -a256 "$to/$name"|cut -d' ' -f1)" ];then continue;fi
 [ "$remote" = "$(shasum -a256 "$from/$name"|cut -d' ' -f1)" ] || exit 2
 tablet push "$to/$name" /data/local/tmp/kit.asset
 hash=$(shasum -a256 "$to/$name"|cut -d' ' -f1)
 tablet shell "set -e; trap 'mount -o remount,ro /' EXIT; mount -o remount,rw /; cp /data/local/tmp/kit.asset $path.new; chown 0:0 $path.new; chmod $mode $path.new; restorecon $path.new; test \"\$(sha256sum $path.new | cut -d' ' -f1)\" = $hash; mv -f $path.new $path; restorecon $path; sync; rm /data/local/tmp/kit.asset"
 tablet shell "sha256sum $path; ls -lZ $path; grep 'mmcblk0p20 / ' /proc/mounts"
done
