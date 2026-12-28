"""Plan the next automatic release."""

import os
import re
import subprocess
from pathlib import Path

STABLE_TAG = re.compile(r"v?(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)")
NO_BUMP = "No conventional commits for your repository that required a bump."


def output(**values):
    with Path(os.environ["GITHUB_OUTPUT"]).open("a", encoding="utf-8") as file:
        for key, value in values.items():
            file.write(f"{key}={value}\n")


def git(*args):
    return subprocess.check_output(["git", *args], text=True).strip()


def plan_release(notes_file):
    head = git("rev-parse", "HEAD")
    tags = git("tag", "--contains", head).splitlines()
    if any(STABLE_TAG.fullmatch(tag) for tag in tags):
        output(released="false")
        return

    previous_tags = git("tag", "--merged", head, "--sort=-version:refname").splitlines()
    previous = next((tag for tag in previous_tags if STABLE_TAG.fullmatch(tag)), None)
    if previous is None:
        tag = "0.1.0"
        changelog = ["cog", "changelog"]
    else:
        result = subprocess.run(["cog", "bump", "--auto", "--dry-run"], capture_output=True, text=True)
        print(result.stdout, end="")
        result.check_returncode()
        tag = next((line for line in result.stdout.splitlines() if STABLE_TAG.fullmatch(line)), None)
        if tag is None:
            if NO_BUMP in result.stdout:
                output(released="false")
                return
            raise SystemExit("Cocogitto did not return a stable release version.")
        changelog = ["cog", "changelog", f"{previous}..{head}"]

    notes_file.write_text(subprocess.check_output(changelog, text=True), encoding="utf-8")
    output(released="true", tag=tag, sha=head)


if __name__ == "__main__":
    import argparse

    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--notes", required=True, type=Path)
    plan_release(parser.parse_args().notes)
