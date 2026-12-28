#!/usr/bin/env python3
"""Rename exported XCUITest screenshot attachments and convert them to opaque 8-bit RGB PNGs.

Target size: 1290x2796 (APP_IPHONE_67). Same-aspect captures (e.g. 1320x2868) are
resampled; other sizes are kept only if they are an accepted App Store size.
"""
import json, os, re, sys, glob
from PIL import Image

src, dst = sys.argv[1], sys.argv[2]
os.makedirs(dst, exist_ok=True)
ACCEPTED = {(1290, 2796), (1320, 2868), (1284, 2778), (1242, 2688)}

names = {}
manifest = os.path.join(src, "manifest.json")
if os.path.exists(manifest):
    data = json.load(open(manifest))
    def walk(o):
        if isinstance(o, dict):
            fn = o.get("exportedFileName") or o.get("filename")
            sn = o.get("suggestedHumanReadableName") or o.get("name")
            if fn and sn:
                names[fn] = sn
            for v in o.values():
                walk(v)
        elif isinstance(o, list):
            for v in o:
                walk(v)
    walk(data)

report = []
for path in sorted(glob.glob(os.path.join(src, "*"))):
    fn = os.path.basename(path)
    if fn == "manifest.json" or not os.path.isfile(path):
        continue
    label = names.get(fn, fn)
    m = re.search(r"(en|de|ar)_0\d_[a-z_]+", label) or re.search(r"(en|de|ar)_0\d_[a-z_]+", fn)
    if not m:
        continue
    name = m.group(0).rstrip("_")
    try:
        im = Image.open(path)
    except Exception as e:
        print("skip", fn, e)
        continue
    original = (im.size, im.mode)
    if im.mode != "RGB":
        if im.mode in ("RGBA", "LA", "P"):
            im = im.convert("RGBA")
            bg = Image.new("RGB", im.size, (255, 255, 255))
            bg.paste(im, mask=im.split()[-1])
            im = bg
        else:
            im = im.convert("RGB")
    if im.size not in ACCEPTED or im.size != (1290, 2796):
        w, h = im.size
        if abs((w / h) - (1290 / 2796)) < 0.004:
            im = im.resize((1290, 2796), Image.LANCZOS)
    out = os.path.join(dst, name + ".png")
    im.save(out, "PNG")
    chk = Image.open(out)
    report.append((name, original, chk.size, chk.mode))

for r in sorted(report):
    print(r)
print("screenshots:", len(report))
expected = {f"{l}_0{i}_{n}" for l in ("en", "de", "ar") for i, n in enumerate(["home", "editor", "style_format", "stops", "export"], 1)} | {"en_06_paywall"}
missing = sorted(expected - {r[0] for r in report})
if missing:
    print("missing screenshots:", ", ".join(missing))
    sys.exit(1)
