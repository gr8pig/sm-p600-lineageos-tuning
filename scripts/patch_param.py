"""Replace the Samsung boot logos inside the SM-P600 PARAM partition image with plain black.

PARAM (mmcblk0p8) is a plain tar archive of JPEGs: logo.jpg (the "SAMSUNG GALAXY Note" boot logo drawn by
the bootloader), lpm.jpg (charging-while-off splash), warning.jpg, secure_error.jpg, download.jpg,
lowpower_lpm.jpg. We overwrite the JPEG bytes IN PLACE with a black JPEG padded with zeros to the original
length, so no tar header or later file moves.

usage: python3 -I patch_param.py param-original.img param-black.img [name.jpg ...]   (default: logo.jpg lpm.jpg)
Needs Pillow.
"""
import io, sys, tarfile, hashlib
from PIL import Image
src, dst = sys.argv[1], sys.argv[2]
names = sys.argv[3:] or ["logo.jpg", "lpm.jpg"]
img = bytearray(open(src, "rb").read())
with tarfile.open(src) as t:
    for name in names:
        m = t.getmember(name)
        buf = io.BytesIO()
        Image.new("RGB", (2560, 1600), (0, 0, 0)).save(buf, "JPEG", quality=90, subsampling=0 if name == "logo.jpg" else 2)
        jpg = buf.getvalue()
        assert len(jpg) <= m.size, (name, len(jpg), m.size)
        img[m.offset_data:m.offset_data + m.size] = jpg + bytes(m.size - len(jpg))
open(dst, "wb").write(img)
with tarfile.open(src) as a, tarfile.open(dst) as b:
    changed = [x.name for x in a.getmembers() if a.extractfile(x).read() != b.extractfile(x.name).read()]
    print("files changed:", changed, "| total", len(a.getmembers()), "->", len(b.getmembers()))
    assert sorted(changed) == sorted(names)
assert len(img) == len(open(src, "rb").read())
print("size", len(img), "sha256", hashlib.sha256(img).hexdigest())
