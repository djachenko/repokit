"""Extract AltStore feed metadata from an unsigned iPhone IPA."""

import argparse
import json
import plistlib
import re
import zipfile
from pathlib import Path


def metadata(ipa, entitlements):
    with zipfile.ZipFile(ipa) as archive:
        paths = [name for name in archive.namelist() if re.fullmatch(r"Payload/[^/]+\.app/Info.plist", name)]
        if len(paths) != 1:
            raise ValueError("Expected exactly one app in the IPA")
        info = plistlib.loads(archive.read(paths[0]))
        infos = [info]
        root = paths[0].removesuffix("/Info.plist")
        infos.extend(plistlib.loads(archive.read(name)) for name in archive.namelist()
                     if re.fullmatch(rf"{re.escape(root)}/PlugIns/[^/]+\.appex/Info.plist", name))

    privacy = {}
    for item in infos:
        for key, value in item.items():
            if key.startswith("NS") and "UsageDescription" in key:
                if not isinstance(value, str) or not value.strip() or (key in privacy and privacy[key] != value):
                    raise ValueError(f"Invalid or conflicting privacy description: {key}")
                privacy[key] = value
    return {
        "bundleIdentifier": info["CFBundleIdentifier"],
        "buildVersion": str(info["CFBundleVersion"]),
        "minOSVersion": info["MinimumOSVersion"],
        "appPermissions": {"entitlements": entitlements, "privacy": privacy},
    }


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("ipa", type=Path)
    parser.add_argument("output", type=Path)
    parser.add_argument("--entitlements", type=Path)
    args = parser.parse_args()
    entitlements = json.loads(args.entitlements.read_text(encoding="utf-8")) if args.entitlements and args.entitlements.exists() else []
    if not isinstance(entitlements, list) or not all(isinstance(item, str) and item for item in entitlements):
        parser.error("Entitlements must be a JSON array of nonempty strings")
    args.output.write_text(json.dumps(metadata(args.ipa, entitlements), ensure_ascii=False, indent=2) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
