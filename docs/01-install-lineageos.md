# 1 · Install LineageOS 24 on the SM-P600

Starting point: stock Samsung Android 5.1.1 (`P600XXSDRI1`), worn battery (Samsung health value ≈ 34), 3 GB RAM.

## Decision

Unofficial **LineageOS 24.0 (Android 17) beta 3, no Google apps**, from
[tillknuesting/p600-android17-port](https://github.com/tillknuesting/p600-android17-port) (release `v0.3-beta3`, file
`lineage-24.0-20261206-UNOFFICIAL-n1awifi-beta3.zip`, ~859 MB, SHA-256
`13245c0a8e26fae8d96d19bc1b19720f305f280926b1b889f446901a5431baf4`). Alternatives considered: LineageOS 18.1 (fallback, reports of
RAM pressure/battery drain), LineageOS 20/21 (alpha), postmarketOS (testing, old 3.4 kernel — not daily-drivable).

Accepted limits: single-developer beta, **SELinux permissive** (no banking/main accounts), no Widevine (protected streaming limited),
32-bit apps only, Knox flag tripped.

## Prerequisites

* Mac with `adb` (`brew install android-platform-tools`), `libusb` (`brew install libusb`, for `scripts/usbreset.py`).
* [samloader-rs v3.0.0](https://github.com/topjohnwu/samloader-rs/releases) (`samloader-v3.0.0-macos-universal.zip`) — Odin replacement.
* **TWRP 3.5.0** `twrp-3.5.0_9-0-lt03wifiue.img` from <https://dl.twrp.me/lt03wifiue/>. TWRP 3.7.0 is larger than the tablet's 8 MiB
  recovery partition; 3.5.0 fits. Verify against the published `.sha256`.
* The ROM zip. Verify its SHA-256 (above). The install script inside only accepts this model and writes system + boot + a small boot-flag block.
* Battery > 60 %, remove Google and Samsung accounts on the tablet first (activation lock).
* Verify the model first: `adb shell getprop ro.product.model` must print `SM-P600`.
* Back up anything you want: files from `/sdcard`, notes exported as PDF/images (S Note data will not open on LineageOS).

## Steps

1. **Backup (read-only).** From TWRP: `scripts/backup-partitions.sh` copies `EFS PARAM OTA PERSDATA RADIO m9kefs1-3 SYSTEM` and `/data`,
   checking md5 of each against the tablet. *Keep `EFS`.* The output directory is private — never commit it. (In the original run the
   owner declined an app-data backup — "nothing of value" — and the `/data` tar was incomplete; the partition images verified.)
2. **TWRP into both `BOOT` and `RECOVERY`:** `scripts/flash-twrp.sh twrp-3.5.0_9-0-lt03wifiue.img`.
   Why both: after flashing only RECOVERY, the first normal boot restored Samsung's recovery, and catching TWRP with the
   Vol-Up + Home + Power combination at the exact moment the screen goes black repeatedly failed. With TWRP in `BOOT`, every reboot
   goes straight to TWRP. Consequence: the stock OS no longer boots until you flash Samsung firmware again.
3. **Wipe + install:** `scripts/install-rom.sh path/to/lineage-…-n1awifi-beta3.zip` — in TWRP it runs `twrp wipe data/cache/dalvik`,
   splits the zip into 32 MB pieces, pushes each with an md5 check and retries (the USB link drops constantly on macOS; the script
   resets USB with `usbreset.py`), reassembles and md5-checks, runs `twrp install`, waits for `e2fsck passed`, zeroes the first 4 KiB of the `OTA`
   partition (the small boot-flag block the ROM's installer writes) and reboots.
   * Confirm the wipe with the owner before running — it erases the tablet.
4. **First boot:** Start wizard → language/time zone → Wi-Fi. Skip the rest. Enable Developer options → USB debugging (and, for the
   later steps, *Rooted debugging* — the ROM is userdebug-like, `adb root` works).
5. **Baseline & tuning:** [speed-ups](03-speed-ups.md).
6. **Apps (no Google):** F-Droid, Aurora Store, [microG](https://microg.org/) if an app needs Google services, Open Camera, drawing/notes
   apps (Krita, xnotes, Saber were installed and pen-tested). Google's real GApps package is reported not to work on this tablet.
7. **When finished:** turn off Rooted debugging and USB debugging (beta security is weak).

## Checks after install

```
adb shell 'getprop ro.lineage.version; getprop ro.build.version.release; getenforce; df -h /data; grep MemAvailable /proc/meminfo'
```
Result seen: LineageOS 24 / Android 17, SELinux Permissive, ~11 GB free, ~1.8 GB RAM available at idle.
