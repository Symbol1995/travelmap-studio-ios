#!/usr/bin/env python3
"""Static checks for TravelMap Studio release configuration."""
import json, plistlib, struct, sys, os

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
errors = []

def png_info(path):
    data = open(path, "rb").read()
    assert data[:8] == b"\x89PNG\r\n\x1a\n", "not a PNG"
    w, h, depth, ctype = struct.unpack(">IIBB", data[16:26])
    return w, h, depth, ctype

icon = os.path.join(root, "Resources/Assets.xcassets/AppIcon.appiconset/AppIcon.png")
w, h, depth, ctype = png_info(icon)
print("icon", w, h, "depth", depth, "colorType", ctype)
if (w, h) != (1024, 1024): errors.append("icon is not 1024x1024")
if ctype in (4, 6): errors.append("icon has an alpha channel")
if depth != 8: errors.append("icon is not 8-bit")

privacy = plistlib.load(open(os.path.join(root, "Resources/PrivacyInfo.xcprivacy"), "rb"))
if privacy.get("NSPrivacyTracking") is not False: errors.append("NSPrivacyTracking must be false")
if "NSPrivacyTrackingDomains" in privacy: errors.append("NSPrivacyTrackingDomains must be absent")

info = plistlib.load(open(os.path.join(root, "Resources/Info.plist"), "rb"))
if info.get("ITSAppUsesNonExemptEncryption") is not False: errors.append("ITSAppUsesNonExemptEncryption missing")

project = open(os.path.join(root, "project.yml")).read()
if "PRODUCT_BUNDLE_IDENTIFIER: app.travelmap.studio\n" not in project: errors.append("bundle id mismatch")
if 'MARKETING_VERSION: "1.0"' not in project: errors.append("marketing version is not 1.0")

strings = json.load(open(os.path.join(root, "Resources/Localizable.xcstrings")))["strings"]
for key, value in strings.items():
    locs = value.get("localizations", {})
    for lang in ("en", "de", "ar"):
        if lang not in locs:
            errors.append(f"missing {lang} for {key!r}")

for banned in ("GoogleMobileAds", "StoreKit", "AdSupport", "AppTrackingTransparency"):
    for base, _, files in os.walk(root):
        if "/.git" in base: continue
        for f in files:
            if f.endswith(".swift"):
                if banned in open(os.path.join(base, f)).read():
                    errors.append(f"{banned} referenced in {f}")

if errors:
    print("\n".join(errors))
    sys.exit(1)
print("Validation OK:", len(strings), "localized strings")
