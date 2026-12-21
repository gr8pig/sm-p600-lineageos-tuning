# Galaxy Note 10.1 (2014) SM-P600 — LineageOS 24 install, boot splash, animations and speed-ups

Notes, scripts and source from reviving a laggy **Samsung Galaxy Note 10.1 2014 Edition Wi-Fi (SM-P600, codename `n1awifi`,
Exynos 5420, 3 GB RAM, 2560×1600)** with the unofficial **LineageOS 24 (Android 17) beta**, then removing Samsung branding from
the boot path, replacing the boot and charging animations and tuning it. The work was done on a Mac with `adb`, by several AI
coding sessions handing over to each other (Claude Code → Antigravity → Codex), so the repo also records what was verified and
what was not.

> **Warning.** This wipes the tablet, trips the Knox fuse permanently, and writes to bootloader-adjacent partitions (`PARAM`,
> `BOOT`, `RECOVERY`). A wrong write to the wrong partition can brick a device. Everything here was done on one unit; treat the
> scripts as a reference, read them before running, and keep the backups they make private (the `EFS` partition holds the unit's
> unique radio calibration and cannot be downloaded again).

## Guides

| # | Guide | What it covers |
|---|-------|----------------|
| 1 | [Install LineageOS](docs/01-install-lineageos.md) | TWRP into BOOT+RECOVERY, backup, wipe, chunked ROM push, first boot |
| 2 | [Boot splash & animations](docs/02-boot-splash-and-animation.md) | The three separate boot visuals: Samsung bootloader logo (`PARAM`), Android boot animation, power-off charging animation |
| 3 | [Speed-ups & battery](docs/03-speed-ups.md) | What was measured, what helped, what was tried and removed |
| 4 | [Nyheter home-screen widget](docs/04-nyheter-widget.md) | Feeder-backed news widget and its root helper |
| 5 | [Rollback](docs/05-rollback.md) | Undoing every change |
| 6 | [Status & lessons](docs/06-status-and-lessons.md) | Where the work stopped, unverified claims, USB/TWRP pitfalls |

## Repo layout

```
docs/       the guides above
scripts/    adb/host tooling: flash-twrp, backup-partitions, install-rom, patch_param + write-param, apply-speedups, benchmarks, USB reset
kit/        boot animation + charging animation generator (render.py, check.py) and hash-checked apply/restore (assets.sh)
tuning/     the clock-floor experiment that was tried and later removed; stock charger animation.txt
widget/     "Nyheter" Android widget (Java source, no Gradle needed) + its root helper
```

Not included on purpose: the signing key, the device serial, partition backups, and firmware/ROM/TWRP binaries (links and checksums instead). The generated `bootanimation.zip` is rebuilt by `kit/render.py` from `kit/logo.png`.

## Quick path

1. [Install](docs/01-install-lineageos.md) LineageOS 24 beta 3 via TWRP.
2. `scripts/apply-speedups.sh` — non-root, reversible settings.
3. [Boot splash & animations](docs/02-boot-splash-and-animation.md) — `scripts/write-param.sh` (black bootloader logos), then `kit/` for the boot and charging animation.
4. Optional: [widget](docs/04-nyheter-widget.md).

## Credits

* ROM: [tillknuesting/p600-android17-port](https://github.com/tillknuesting/p600-android17-port) (unofficial LineageOS 24 beta; read its `SMOOTHNESS_REVIEW.md`).
* [TWRP](https://twrp.me/) for `lt03wifiue`, [samloader-rs](https://github.com/topjohnwu/samloader-rs) for flashing from macOS, [microG](https://microg.org/), [Feeder](https://github.com/spacecowboy/Feeder), [Open Camera](https://opencamera.org.uk/).

MIT licensed (scripts and source in this repo only; third-party software keeps its own licenses).
