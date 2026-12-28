"""Validate the version and platform of an unsigned iPhone IPA."""

import re
import sys
import zipfile
import plistlib

if len(sys.argv) != 3:
    sys.exit("Usage: validate_ipa.py IPA TAG")
ipa, tag = sys.argv[1:]
if not re.fullmatch(r"v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)", tag):
    sys.exit(f"Invalid stable tag: {tag}")
version = tag.removeprefix("v")

with zipfile.ZipFile(ipa) as archive:
    app_paths = {match.group() for name in archive.namelist()
                 if (match := re.match(r"Payload/[^/]+\.app(?=/|$)", name))}
    if len(app_paths) != 1:
        sys.exit("Expected exactly one app in the IPA payload.")
    app_path = app_paths.pop()
    info_path = f"{app_path}/Info.plist"
    info = plistlib.loads(archive.read(info_path))
    if info.get("CFBundleShortVersionString") != version:
        sys.exit(f"App version does not match {tag}.")
    if info.get("CFBundleSupportedPlatforms") != ["iPhoneOS"]:
        sys.exit("IPA is not an iPhoneOS build.")
    for key, value in info.items():
        if key.startswith("NS") and "UsageDescription" in key and (not isinstance(value, str) or not value.strip()):
            sys.exit(f"App contains an empty or invalid {key}.")

print(f"Validated {ipa} for {tag}.")
