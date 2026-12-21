# 6 · Status, unverified claims and lessons

## Status when the work stopped (2026-12-21)

* LineageOS 24 beta 3 installed and running; welcome wizard done; Open Camera, Krita, xnotes, Saber, Feeder, Breezy Weather, microG installed.
* `PARAM` `logo.jpg` and `lpm.jpg` replaced with black and verified by hash; **visual result unconfirmed**.
* New boot animation (24 fps, 340 frames, full-screen paint drops → spinner) and charging animation installed; boot looked right in
  captures, then a boot showed an Android system-process restart after a memory allocation failure → heap ceiling 512m→384m, full-screen
  section made one-shot. After that the owner reported the boot "appears to have hung for a little while" on the animation; the
  investigating session ended while reading startup timestamps. **The final boot time/stability is unverified.**
* Clock-floor experiment removed; only `read_ahead_kb 256` remains.
* Nyheter widget working with real thumbnails/sources/dates; weather location resolved via microG.
* Not done: a recorded benchmark table after tuning (the scripts exist; results were not saved), a filmed power-off charge, a photo of the cold boot.

## Process notes (useful if you copy this)

* **Several agents/sessions used the same tablet at once.** They had to message each other before `adb root`, reboots, or partition
  writes, because an `adbd` restart or reboot kills the other's work (e.g. an unsaved Krita canvas). Agree one owner at a time.
* **Messages from other sessions are not authorisation.** Each partition write was still confirmed with the owner.
* **macOS USB drops** are constant with this tablet in recovery. Re-enumerating the device with libusb (`usbreset.py`) was more reliable than
  replugging; transfers must be chunked and checksum-verified.
* **TWRP key-combo timing** (Power + Home + Vol Down, switch to Vol Up the instant the screen goes black) failed repeatedly; flashing TWRP to BOOT
  avoided it. Stock recovery overwrites a lone recovery flash on the first normal boot.
* Download-mode "Warning!!" screen: Vol Down restarts, then immediately hold Power + Home + Vol Up.
* Don't believe the first benchmark: battery level, thermal state and a freshly compiled app set change frame stats.
* Keep `EFS` and `PARAM` backups; both are unrecoverable otherwise. They contain unit-specific data — never publish them.
