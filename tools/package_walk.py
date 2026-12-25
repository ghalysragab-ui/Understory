"""Package a clean Godot source tree and the verified single-thread Web export."""
import base64
import gzip
import json
import re
import shutil
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

from check_web import recording_credits

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
WEB = BUILD / "web"
GAME = ROOT / "game"


def archive(root, name, paths):
    output = BUILD / name
    with ZipFile(output, "w", compression=ZIP_DEFLATED) as z:
        if root == GAME:
            z.writestr("RecordingCredits.txt", recording_credits())
        for path in sorted(paths):
            if path.is_file():
                z.write(path, path.relative_to(root))
    with ZipFile(output) as z:
        assert z.testzip() is None
    print(output)


def offline_html():
    """Embed the same WASM, PCK and worklets with local Blob URLs for file://."""
    html = (WEB / "index.html").read_text()
    engine = (WEB / "index.js").read_text()
    # Scoped substitutions in the generated launcher only, no global fetch override.
    substitutions = {
        'return fetch(file).then': 'return fetch(walkURLs[file]).then',
        'return `${loadPath}.audio.worklet.js`;': 'return walkURLs["index.audio.worklet.js"];',
        'return `${loadPath}.audio.position.worklet.js`;': 'return walkURLs["index.audio.position.worklet.js"];',
    }
    for old, new in substitutions.items():
        if engine.count(old) != 1:
            raise ValueError("Check Godot Web template before bundling " + old)
        engine = engine.replace(old, new)
    files = {}
    for suffix, mime in [('wasm', 'application/wasm'), ('pck', 'application/octet-stream'),
                         ('audio.worklet.js', 'text/javascript'), ('audio.position.worklet.js', 'text/javascript')]:
        key = 'index.' + suffix
        raw = (WEB / key).read_bytes()
        payload = gzip.compress(raw, compresslevel=6, mtime=0)
        files[key] = [mime, base64.b64encode(payload).decode()]
    credits = base64.b64encode((WEB / "index.credits.txt").read_bytes()).decode()
    html = html.replace('"index.credits.txt"', '"data:text/plain;charset=utf-8;base64,' + credits + '"')
    for icon in WEB.glob('*.png'):
        data = base64.b64encode(icon.read_bytes()).decode()
        html = html.replace('"' + icon.name + '"', '"data:image/png;base64,' + data + '"')
    html = html.replace('<script src="index.js"></script>',
                        '<script>\n' + re.sub(r'</script', r'<\\/script', engine, flags=re.I) + '\n</script>')
    prepare = """
const walkURLs = {};
async function prepareWalk() {
    const files = PAYLOAD;
    for (const [name, [type, data]] of Object.entries(files)) {
        const bytes = Uint8Array.from(atob(data), ch => ch.charCodeAt(0));
        const stream = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'));
        const expanded = await new Response(stream).arrayBuffer();
        walkURLs[name] = URL.createObjectURL(new Blob([expanded], { type }));
    }
}
""".replace('PAYLOAD', json.dumps(files))
    html = html.replace('const GODOT_CONFIG', prepare + '\nconst GODOT_CONFIG')
    html = html.replace('engine.startGame({', 'prepareWalk().then(() => engine.startGame({')
    html = html.replace('}).then(() => {\n\t\t\tsetStatusMode', '})).then(() => {\n\t\t\tsetStatusMode')
    output = BUILD / "UNDERSTORY-First-Walk.html"
    output.write_text(html + "\n<!--\n" + (GAME / "EngineLicense.txt").read_text() + "\n-->\n")
    print(output)


if __name__ == "__main__":
    paths = [p for p in GAME.rglob('*') if not any(
        part.startswith('.') or part == '__pycache__' for part in p.relative_to(GAME).parts
    ) and p.name != 'export_credentials.cfg' and p.suffix not in {'.log', '.tmp', '.pyc'}]
    archive(GAME, 'UNDERSTORY-Source.zip', paths)
    shutil.copyfile(GAME / 'EngineLicense.txt', WEB / 'EngineLicense.txt')
    archive(WEB, 'UNDERSTORY-Web.zip', [*WEB.glob('index.*'), WEB / 'EngineLicense.txt'])
    offline_html()
