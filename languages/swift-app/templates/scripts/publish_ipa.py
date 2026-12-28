"""Publish a release with its validated IPA and AltStore metadata."""

import argparse
import json
import os
import subprocess
from pathlib import Path

from release import STABLE_TAG


def gh_json(*args):
    return json.loads(subprocess.check_output(["gh", "api", *args], text=True))


def gh_release(*args):
    subprocess.run(["gh", "release", *args], check=True)


def publish(tag, ipa, metadata, sha, notes):
    repo = os.environ["GH_REPO"]
    pages = gh_json("--paginate", "--slurp", f"repos/{repo}/releases?per_page=100")
    release = next((item for page in pages for item in page if item["tag_name"] == tag), None)
    refs = gh_json(f"repos/{repo}/git/matching-refs/tags/{tag}")
    tag_exists = any(item["ref"] == f"refs/tags/{tag}" for item in refs)
    if tag_exists and gh_json(f"repos/{repo}/commits/{tag}")["sha"] != sha:
        raise SystemExit(f"Tag {tag} already points to a different commit.")
    if release is None:
        gh_release("create", tag, str(ipa), str(metadata), "--target", sha, "--title", tag, "--notes-file", str(notes))
    elif release["draft"] and not release["prerelease"] and release["target_commitish"] == sha:
        gh_release("upload", tag, str(ipa), str(metadata), "--clobber")
        gh_release("edit", tag, "--draft=false")
    elif not (tag_exists and not release["draft"] and not release["prerelease"] and
              all(any(asset["name"] == name and asset["state"] == "uploaded" for asset in release["assets"])
                  for name in (ipa.name, metadata.name))):
        raise SystemExit(f"Release {tag} already exists with different contents.")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tag")
    parser.add_argument("ipa", type=Path)
    parser.add_argument("sha")
    parser.add_argument("--notes", required=True, type=Path)
    parser.add_argument("--metadata", required=True, type=Path)
    args = parser.parse_args()
    if not STABLE_TAG.fullmatch(args.tag):
        parser.error("Expected a stable tag.")
    if args.ipa.name != f"{os.environ['IPA_NAME']}.ipa" or not args.ipa.is_file() or not args.ipa.stat().st_size:
        parser.error("Expected a non-empty app IPA.")
    if args.metadata.name != "altstore.json" or not args.metadata.is_file() or not args.metadata.stat().st_size:
        parser.error("Expected a non-empty altstore.json.")
    publish(args.tag, args.ipa, args.metadata, args.sha, args.notes)


if __name__ == "__main__":
    main()
