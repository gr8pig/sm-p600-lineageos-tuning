# 2 · Boot splash and animations

The SM-P600 shows **three unrelated visuals** between power-on and the home screen. Replacing only the Android boot animation leaves
the Samsung logo in place, which is the first thing people notice. They live in different places:

| Stage | Drawn by | Stored in | Needs |
|---|---|---|---|
| 1. "SAMSUNG GALAXY Note 10.1" logo (and Samsung charging/low-power splash) | Samsung bootloader, before Linux starts | `PARAM` partition (`/dev/block/mmcblk0p8`), a tar of JPEGs | `adb root`, `dd` |
| 2. Boot animation | Android `bootanim` after the kernel starts | `/product/media/bootanimation.zip` | root, remount `/` rw |
| 3. Charging while powered off | `charger` / health HAL | `/product/etc/res/images/charger/` (`battery_scale.png`, `animation.txt`, `percent_font.png`, `battery_fail.png`) | root, remount `/` rw |

Preview of the custom boot/charging look: [`img/boot-and-charging-preview.png`](img/boot-and-charging-preview.png),
[`img/boot-animation-render.mp4`](img/boot-animation-render.mp4) (a render of the installed frames),
[`img/charging-frames.png`](img/charging-frames.png).

---

## 2.1 Remove the Samsung bootloader logo (stage 1)

`PARAM` is a plain **tar archive** containing, among others: `logo.jpg` (the Samsung boot logo, 2560×1600), `lpm.jpg` (charging splash
while off), `warning.jpg`, `secure_error.jpg`, `download.jpg`, `lowpower_lpm.jpg`, plus ~20 `ani_upload_*.jpg` crash screens.
Because the bootloader just reads the JPEG at a fixed offset, the safest edit is **same-length in-place replacement**: a black
JPEG padded with zero bytes to the original size, so no tar header or later file moves.

Steps (automated by `scripts/write-param.sh`):

1. `adb root`. Confirm `readlink /dev/block/platform/dw_mmc.0/by-name/PARAM` is `/dev/block/mmcblk0p8` (it is on the SM-P600 — the
   script refuses otherwise).
2. Back up: `adb exec-out 'cat /dev/block/mmcblk0p8' > backup/param-original.img` (8 MiB). **Keep this file, and a copy elsewhere.**
   A second stock copy was made earlier from TWRP (`backup-partitions.sh`).
3. `python3 -I scripts/patch_param.py backup/param-original.img backup/param-black.img` — rewrites `logo.jpg` and `lpm.jpg` (pass
   other names to also black out e.g. `warning.jpg`). The script asserts only the named files differ and the image size is unchanged.
4. Push, compare SHA-256 on the tablet, `dd` to `mmcblk0p8`, `sync`, read back and compare SHA-256; roll back automatically on mismatch.
5. Reboot. Expected: black → LineageOS boot animation.

Restore: `scripts/write-param.sh restore`.

**Status / caveats**

* Write and read-back verification passed on the real unit and the tablet rebooted normally.
* The author could not *see* the bootloader screen from the Mac. After the write nobody recorded a photo of the next cold boot, so
  "no Samsung text at all" is **unconfirmed**. Some text (e.g. the custom-binary/Knox warnings, or strings compiled into the
  bootloader itself) may not come from `PARAM`, and the bootloader is deliberately not modified.
* The byte-for-byte image flashed in the original session differed slightly from what `patch_param.py` now produces (JPEG encoder
  settings); behaviour should be the same, but that exact script version was not flashed.

## 2.2 Boot animation (stage 2)

Format (Android `bootanimation.zip`, must be **stored, not deflated** — `check.py` asserts this):

```
desc.txt        2560 1600 24      # width height fps
                p 1 0 part0        # play once, no pause after
                p 0 0 part1        # loop until boot finishes
part0/0000.png … + trim.txt        # one cropped PNG per frame
part1/0000.png … + trim.txt
```

`trim.txt` lines are `WxH+X+Y`: each PNG is only the changed bounding box, placed on a black 2560×1600 canvas. This is the main way
to keep memory/IO manageable on a 3 GB device — full-screen RGBA frames would be 16 MB each.

`kit/render.py` generates the whole thing procedurally (NumPy + Pillow, macOS Helvetica for the preview text only):

* 340 frames at 24 fps: `part0` = frames 0–243, `part1` = 244–339.
* Timeline: wordmark typed/erased with a caret (distinct backspaces, slowed so each step is readable) → left-to-right wipe → **full-screen
  paint drops** falling and spreading into pastel splashes (frames ~110–222, played **once** to limit memory) → black ink bloom clears
  the stage → looping gradient ring spinner with paint splats and brush strokes drawn on a small 1160×580 canvas (kept small for the Mali GPU).
* Continuity fixes made along the way: the first frame is pixel-identical to the logo image (`check.py` asserts it); the animation used
  to start at half the logo's resolution, and the paint sequence restarted when the spinner changed speed — both fixed; later tiles of
  `part1` wider than 480 px are halved and scaled back by `trim.txt`.
* `kit/logo.png` is the 2560×1600 wordmark frame. `render.py` uses hard-coded caret positions that match *this* wordmark, so a different
  wordmark needs those numbers (`caret=[…]`, the erase box and tilt) adjusted.

Build and install:

```bash
cd kit
python3 -m pip install pillow numpy
python3 render.py          # writes bootanimation.zip, battery_scale.png, preview.png
python3 check.py           # validates (stored zip, bounds, first frame == logo) and renders Boot.mp4 via ffmpeg
./pull-originals.sh        # saves the tablet's current files to kit/original/ (rollback) — do this BEFORE the first apply
./assets.sh                # hash-checked install of the new files; needs adb root; then reboot
```

`assets.sh` remounts `/` read-write only for the copy, verifies SHA-256 before and after, refuses to replace a file whose current hash
is not the expected original, and never touches bootloader partitions. `./assets.sh restore` puts the originals back.

If the tablet restarts during/after boot with an allocation failure, lower the animation's memory (fewer full-screen frames) rather
than raising the heap — see [speed-ups](03-speed-ups.md#heap).

## 2.3 Charging-while-off animation (stage 3)

The charger reads `animation.txt` (kept unchanged, see `tuning/charger-animation.txt`): `animation: 7 1 charger/battery_scale`, a
`percent_display` entry using `percent_font`, a `fail:` image, and `frame:` lines with display time and battery-level ranges.
`battery_scale.png` is a PNG whose **height = width × N**, mode RGB, with a text chunk `Frames=N`. The pixel rows are
**interleaved**: row *y* of the file holds row *y* of frame 0, then frame 1, …, i.e. the array is reshaped from `(size, N, size, 3)`
(see `charge()` in `render.py`). The new one has 22 frames of 420×420: a gradient ring that fills with battery level plus a bolt,
matching the boot animation's palette. The stock percentage glyphs and failure screen stay.

Caveats: this replaces the stock file in `/product/etc/res/images/charger/`; the stock ROM ships several charger image sets
(`/vendor`, `/product`, `/system`). The `/product` one was the file used; a real power-off charge was not filmed afterwards, so the
exact on-screen result was not independently confirmed (the preview is a render).
