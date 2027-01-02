#!/usr/bin/env python3
"""Offline Godot 4 preflight for the Understory web build. Python 3.9+."""

import argparse
import os
from pathlib import Path
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile

ROOT = Path(__file__).resolve().parents[1]
GAME = ROOT / "game"
WEB = ROOT / "build" / "web"
BAKER = ROOT / "tools" / "bake_figures.gd"


def template_dir(editor, version):
    """Honor portable editors and the standard per-user Godot data folder."""
    folder = Path(editor).resolve().parent
    if any((folder / name).exists() for name in ("_sc_", "._sc_")):
        data = folder / "editor_data"
    elif sys.platform == "darwin":
        data = Path.home() / "Library/Application Support/Godot"
    elif os.name == "nt":
        data = Path(os.environ.get("APPDATA") or Path.home() / "AppData/Roaming") / "Godot"
    else:
        data = Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "godot"
    return data / "export_templates" / version


def check_editor(editor):
    if not editor:
        return ["Godot unavailable. Put godot on PATH or pass --godot /path/to/editor."]
    version = subprocess.check_output([editor, "--version"], text=True, timeout=15).strip()
    print("Editor:", version)
    match = re.match(r"^(4\.(\d+)(?:\.\d+)?\.[^.\s]+(?:\.mono)?)", version)
    if not match or int(match[2]) < 3:
        return ["Use a Godot 4.3+ editor for single-thread Web exports."]
    folder = template_dir(editor, match[1])
    print("Expected template folder:", folder)
    problems = []
    for mode in ("release", "debug"):
        path = folder / f"web_nothreads_{mode}.zip"
        try:
            with zipfile.ZipFile(path) as archive:
                files = {Path(x.filename).suffix for x in archive.infolist() if x.file_size}
                if not {".js", ".wasm", ".html"} <= files or archive.testzip():
                    raise zipfile.BadZipFile("incomplete or corrupt Web template")
        except (OSError, zipfile.BadZipFile, RuntimeError) as error:
            if mode == "release":
                problems.append(f"Install the matching Godot {match[1]} export templates. {error}")
            else:
                print("Optional debug template unavailable:", path.name)
        else:
            print("Template OK:", path.name)
    return problems


def section(text, name):
    """Read only simple scalar keys in one Godot config section."""
    result = {}
    active = False
    for raw in text.splitlines():
        line = raw.strip()
        if line.startswith("["):
            active = line == f"[{name}]"
        elif active and "=" in line and not line.startswith((";", "#")):
            key, value = line.split("=", 1)
            result[key.strip()] = value.strip().strip('"')
    return result


def check_project():
    project = GAME / "project.godot"
    presets = GAME / "export_presets.cfg"
    if not project.is_file():
        return ["No game/project.godot yet. Expected before the first implementation."]
    cfg = project.read_text(encoding="utf-8-sig")
    issues = []
    if not section(cfg, "application").get("run/main_scene"):
        issues.append("Set the project main scene.")
    rendering = section(cfg, "rendering")
    key = "renderer/rendering_method"
    if rendering.get(key + ".web", rendering.get(key)) != "gl_compatibility":
        issues.append("Set the Web renderer explicitly to gl_compatibility.")
    if not presets.is_file():
        return issues + ["Add a Web export preset named Web in game/export_presets.cfg."]
    cfg = presets.read_text(encoding="utf-8-sig")
    for name in re.findall(r"^\[(preset\.\d+)\]\s*$", cfg, re.MULTILINE):
        preset = section(cfg, name)
        if preset.get("name") != "Web" or preset.get("platform") != "Web":
            continue
        options = section(cfg, name + ".options")
        if options.get("variant/thread_support", "false") != "false":
            issues.append("Disable Thread Support in the Web export preset.")
        if options.get("variant/extensions_support", "false") != "false":
            issues.append("Disable Extension Support for this GDScript-only build.")
        if options.get("custom_template/release"):
            issues.append("Clear the custom release template to use the verified standard one.")
        return issues
    return issues + ["Create a Web platform preset with the exact name Web."]


def continuous_audio(launcher):
    """Let Web Audio wrap continuous beds without waiting for a rendered frame.

    Godot 4.7.2's sample driver recreates a source in the JS 'ended' callback.
    A busy main thread leaves a gap between copies. All our forward loops span
    whole WAVs. Apply the flag both on first play and on resume. Leave the
    installed templates, one-shots and other playback modes untouched.
    """
    for settings in GAME.rglob("*.wav.import"):
        params = section(settings.read_text(), "params")
        if params.get("edit/loop_mode") == "2" and (
            params.get("edit/loop_begin") != "0" or params.get("edit/loop_end") != "-1"
        ):
            raise RuntimeError(f"Check partial Web audio loop in {settings.name}.")
    source = launcher.read_text(encoding="utf-8")
    binding = "this._source.buffer=this.getSample().getAudioBuffer();"
    if source.count(binding) != 2:
        raise RuntimeError("Check Web Audio loop handling in the new Godot template.")
    loop = 'if(this.getSample().loopMode==="forward"){this._source.loop=true;}'
    launcher.write_text(source.replace(binding, binding + loop), encoding="utf-8")


def recording_credits():
    paths = [GAME / "CREDITS.md", ROOT / "docs/bird-audio.md", ROOT / "docs/mammal-audio.md",
             GAME / "ui/OFL.txt"]
    return "\n\n".join(p.read_text(encoding="utf-8") for p in paths)


def run_editor(editor, project, *args):
    run = subprocess.run([editor, "--headless", "--path", str(project), *args],
                         stderr=subprocess.STDOUT, stdout=subprocess.PIPE,
                         text=True, errors="replace", timeout=600)
    print(run.stdout)
    if run.returncode or re.search(r"(?:^|\s)ERROR:", run.stdout):
        raise RuntimeError("Godot reported errors. Review the export log above.")


def stage_game(editor, project):
    """Prepare deterministic geometry in a clean, disposable project."""
    shutil.copytree(GAME, project, ignore=shutil.ignore_patterns(
        ".godot", "export_credentials.cfg", "__pycache__"))
    imported = GAME / ".godot" / "imported"
    if imported.is_dir():
        shutil.copytree(imported, project / ".godot" / "imported")
    folder = project / "fauna" / "baked"
    run_editor(editor, project, "--script", str(BAKER), "--", folder.as_posix())
    if not any(folder.glob("*.res")):
        raise RuntimeError("No animal meshes were baked.")
    # Paths and placements are inputs to the initial ground and map.
    run_editor(editor, project, "--script", str(ROOT / "tools" / "bake_landing.gd"), "--", "--write")
    run_editor(editor, project, "--script", str(ROOT / "tools" / "bake_ground.gd"), "--",
               (project / "forest" / "landing_ground.res").as_posix())
    run_editor(editor, project, "--script", str(ROOT / "tools" / "bake_minimap.gd"), "--", "--write")


def export_web(editor):
    WEB.parent.mkdir(parents=True, exist_ok=True)
    # A clean staging folder prevents stale files from passing the export test.
    with tempfile.TemporaryDirectory(dir=WEB.parent) as tmp:
        project = Path(tmp) / "game"
        stage_game(editor, project)
        stage = Path(tmp) / "web"
        stage.mkdir()
        run_editor(editor, project, "--export-release", "Web", str(stage / "index.html"))
        for ext in ("html", "js", "wasm", "pck"):
            path = stage / ("index." + ext)
            if not path.is_file() or not path.stat().st_size:
                raise RuntimeError(f"Export did not produce a nonempty {path.name}.")
        run_editor(editor, stage, "--main-pack", str(stage / "index.pck"),
                   "--script", str(BAKER), "--", "--verify")
        for name in ("bake_landing", "bake_ground", "bake_minimap"):
            run_editor(editor, stage, "--main-pack", str(stage / "index.pck"),
                       "--script", str(ROOT / "tools" / (name + ".gd")), "--", "--verify")
        continuous_audio(stage / "index.js")
        (stage / "index.credits.txt").write_text(recording_credits(), encoding="utf-8")
        page = stage / "index.html"
        credits = '<link rel="license" href="index.credits.txt" title="Game credits and licenses">'
        page.write_text(page.read_text(encoding="utf-8").replace(
            "</head>", credits + "\n\t</head>"), encoding="utf-8")
        shutil.copytree(stage, WEB, dirs_exist_ok=True)
    print("Web export created in build/web. Browser rendering and audio remain untested.")
    print("Preview from repo root: python3 -m http.server 8080 --bind 127.0.0.1 --directory build/web")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--godot", default=os.environ.get("GODOT_BIN"),
                        help="Godot executable name or path, defaults to GODOT_BIN, godot or godot4.")
    parser.add_argument("--strict", action="store_true", help="Fail CI if any prerequisite is missing.")
    parser.add_argument("--export", action="store_true",
                        help="Require all checks and run the Web release export to build/web.")
    args = parser.parse_args()
    editor = shutil.which(args.godot) if args.godot else shutil.which("godot") or shutil.which("godot4")
    errors = []
    for test in (lambda: check_editor(editor), check_project):
        try:
            errors.extend(test())
        except (OSError, UnicodeError, subprocess.SubprocessError) as error:
            errors.append(str(error))
    if errors:
        for error in errors:
            print("Pending:", error)
        print("Preflight incomplete. No export attempted.")
        return int(args.strict or args.export)
    print("Preflight passed. This checks prerequisites only.")
    if args.export:
        try:
            export_web(editor)
        except (OSError, RuntimeError, subprocess.SubprocessError) as error:
            print("Export failed:", error, file=sys.stderr)
            return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
