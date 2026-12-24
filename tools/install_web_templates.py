#!/usr/bin/env python3
"""Install only the two standard Godot 4.8 Web templates in the editor data folder."""
import argparse
import hashlib
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

from check_web import template_dir

VERSION = "4.8.stable"
BASE = "https://github.com/godotengine/godot-builds/releases/download/4.8-stable/"
URL = BASE + "Godot_v4.8-stable_export_templates.tpz"
# From the official release's SHA512-SUMS.txt. Review before upgrading the editor.
EXPECTED = ("1a9f118018565249d83751c9278940b08c1c00bf5c02951a55741a122cefed49"
            "7fe7178832ec3818b3887f7adab03b0e4f07b0526080325292d2a08679f7e307")
NAMES = ["web_nothreads_release.zip", "web_nothreads_debug.zip"]


def install(source, dest):
    checksum = hashlib.sha512()
    with source.open('rb') as f:
        for chunk in iter(lambda: f.read(1024 * 1024), b''):
            checksum.update(chunk)
    if checksum.hexdigest() != EXPECTED:
        raise ValueError("Godot 4.8 archive checksum mismatch. No changes made.")
    with zipfile.ZipFile(source) as package:
        if package.read("templates/version.txt").decode().strip() != VERSION:
            raise ValueError("Unexpected template version.")
        for name in NAMES:
            target = dest / name
            if target.exists():
                print("Kept existing file:", target)
                continue
            with package.open("templates/" + name) as data, target.open("xb") as out:
                shutil.copyfileobj(data, out)
            print("Installed:", target)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    choice = parser.add_mutually_exclusive_group(required=True)
    choice.add_argument("--download", action="store_true", help="Download the official 1.35 GB package once.")
    choice.add_argument("--archive", type=Path, help="Use an existing official 4.8 stable .tpz archive.")
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN"))
    args = parser.parse_args()
    editor = shutil.which(args.godot) if args.godot else shutil.which("godot") or shutil.which("godot4")
    if not editor:
        raise ValueError("Godot not found.")
    version = subprocess.check_output([editor, "--version"], text=True, timeout=15).strip()
    if not re.match(r"^4\.8\.stable\.official(?:\.|$)", version):
        raise ValueError(f"Expected Godot 4.8 stable standard, found {version}. Use matching templates.")
    dest = template_dir(editor, VERSION)
    dest.mkdir(parents=True, exist_ok=True)
    if all((dest / n).is_file() for n in NAMES):
        print("Templates already present. Run tools/check_web.py to verify.")
        return
    if args.archive:
        install(args.archive, dest)
    else:
        with tempfile.TemporaryDirectory(dir=dest) as temp:
            path = Path(temp) / "official.tpz"
            subprocess.run(["curl", "--proto", "=https", "--proto-redir", "=https",
                            "-fsSL", "--max-time", "900", URL, "-o", str(path)], check=True)
            install(path, dest)


if __name__ == "__main__":
    try:
        main()
    except (OSError, KeyError, zipfile.BadZipFile, ValueError, subprocess.SubprocessError) as error:
        sys.exit(str(error))
