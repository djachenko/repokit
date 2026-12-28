"""Update the app version in one Version.xcconfig or Xcode project."""

import argparse
import re
from pathlib import Path

VERSION = re.compile(r"(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)\.(?:0|[1-9][0-9]*)")


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument("version")
    version = parser.parse_args().version.removeprefix("v")
    if not VERSION.fullmatch(version):
        parser.error("Expected a stable version.")

    configs = list(Path(".").glob("**/Version.xcconfig"))
    configs = [path for path in configs if ".build" not in path.parts and ".git" not in path.parts]
    if len(configs) > 1:
        raise SystemExit("Expected at most one Version.xcconfig.")
    if configs:
        settings = configs
    else:
        projects = list(Path(".").glob("**/*.xcodeproj/project.pbxproj"))
        projects = [path for path in projects if ".build" not in path.parts and ".git" not in path.parts]
        if len(projects) != 1:
            raise SystemExit(f"Expected one project.pbxproj, found {len(projects)}.")
        settings = projects

    path = settings[0]
    text = path.read_text(encoding="utf-8")
    marketing = re.findall(r"(?m)^\s*MARKETING_VERSION\s*=\s*([^;\s]+);?$", text)
    if not marketing:
        marketing = re.findall(r"(?m)^\s*MARKETING_VERSION\s*=\s*([^\s]+)\s*$", text)
    if not marketing or any(not VERSION.fullmatch(value) for value in marketing) or len(set(marketing)) != 1:
        raise SystemExit(f"Expected matching valid MARKETING_VERSION entries in {path}.")
    text, count = re.subn(r"(?m)^(\s*MARKETING_VERSION\s*=\s*)[^;\s]+(;?)\s*$", rf"\g<1>{version}\g<2>", text)
    if count != len(marketing):
        raise SystemExit(f"Could not update all MARKETING_VERSION entries in {path}.")
    builds = re.findall(r"(?m)^\s*CURRENT_PROJECT_VERSION\s*=\s*([0-9]+);?\s*$", text)
    if builds:
        if len(set(builds)) != 1:
            raise SystemExit(f"Expected matching CURRENT_PROJECT_VERSION entries in {path}.")
        next_build = str(int(builds[0]) + 1)
        text = re.sub(r"(?m)^(\s*CURRENT_PROJECT_VERSION\s*=\s*)[0-9]+(;?)\s*$", rf"\g<1>{next_build}\g<2>", text)
    path.write_text(text, encoding="utf-8")
    print(path)


if __name__ == "__main__":
    main()
