# 4 · "Nyheter" home-screen widget (Feeder-backed news)

A translucent home-screen widget showing headlines from [Feeder](https://github.com/spacecowboy/Feeder) subscriptions: title, source,
local publication date/time under it, and a small thumbnail on the right. Tapping the heading opens Feeder, a headline opens that
article, the arrow reloads Feeder's local list (Feeder itself controls network sync). It refreshes every 30 minutes.

## How it works

Feeder's public content provider only returns id, title and snippet. To get source, publication time and image URL the widget asks a
small root-installed helper:

1. The widget writes `/data/misc/nyheter/request`.
2. `helper/nyheter.sh` (an init service, `inotifyd` on that file) runs **as Feeder's UID**, opens Feeder's SQLite database **read-only**
   (`PRAGMA query_only=ON`), and writes up to 200 JSON lines + `END` to `/data/misc/nyheter/headlines`. It never reads commands from the trigger file.
3. The widget reads `headlines`, formats `d MMM · HH:mm` (sv-SE), and fetches thumbnails only over HTTPS from the original publishers,
   caching small images; other hosts or failures give text-only rows.

Files: `widget/app/src/main/java/dev/example/feederwidget/{FeedWidgetProvider,FeedWidgetService,Details}.java`, layouts under `res/`,
`widget/helper/nyheter.rc` (service definition) and `nyheter.sh`.

## Build and install

```bash
cd widget
# need ./sdk with Android build-tools 35.0.0 and platforms/android-35 (see build.sh header), JDK 17
./build.sh                         # creates local.jks on first run (gitignored), builds, signs, installs Nyheter.apk
```
No Gradle is needed (`aapt2` → `javac` → `d8` → `zipalign` → `apksigner`). The package id is `dev.example.feederwidget`; change it
consistently if you publish your own build.

Helper (root, reconstructed from the original kit README — **not re-run from this repo**):

```bash
adb root; adb wait-for-device
# find Feeder's and Nyheter's uids:  adb shell dumpsys package com.nononsenseapps.feeder | grep userId
# edit helper/nyheter.rc: `user`/`group` must be FEEDER's uid (10151 on the original install)
adb shell 'mount -o remount,rw /'
adb push helper/nyheter.rc /system/etc/init/nyheter.rc
adb push helper/nyheter.sh /system/bin/nyheter-publish
adb shell 'chmod 755 /system/bin/nyheter-publish; chmod 644 /system/etc/init/nyheter.rc; restorecon /system/bin/nyheter-publish /system/etc/init/nyheter.rc; mkdir -p /data/misc/nyheter; sync; mount -o remount,ro /'
# /data/misc/nyheter must be writable by the widget's uid and readable/writable by Feeder's uid; adjust owner/mode/context as needed
adb reboot
```
The app-ids (Feeder 10151, Nyheter 10153 on the original install) differ on every install; an OS update, reinstall of Feeder or a Feeder
schema change can break the helper. Updating in place keeps app ids. **Remove the helper before uninstalling either app** (see [rollback](05-rollback.md)).

Add the widget: long-press empty home space → Widgets → Nyheter.
