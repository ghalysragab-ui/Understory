"""Create a Pages ZIP for uploads limited to 16 MiB per encoded request."""
from hashlib import sha256
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED

BUILD = Path(__file__).resolve().parents[1] / "build"
CHUNK = 10 * 1024 * 1024

# Use documented Godot preload/start methods and leave the engine JS, WASM
# and offline export alone. Content names prevent mixing cached releases.
START = """
async function startPages(options) {
	const pack = 'index.pck';
	const data = new Uint8Array(GODOT_CONFIG.fileSizes[pack]);
	const parts = PACK_MANIFEST;
	let loaded = 0;
	async function loadPart([url, offset, size]) {
		const response = await fetch(url);
		if (!response.ok) throw new Error('Failed to load ' + url + '. Please reload.');
		const bytes = new Uint8Array(await response.arrayBuffer());
		if (bytes.length !== size) throw new Error('Incomplete game download. Please reload.');
		data.set(bytes, offset);
		loaded += size;
		options.onProgress(loaded, data.length);
	}
	await Promise.all([engine.init(GODOT_CONFIG.executable), ...parts.map(loadPart)]);
	await engine.preloadFile(data, pack);
	return engine.start({ ...options, args: ['--main-pack', pack, ...GODOT_CONFIG.args] });
}
"""


def package():
    dest = BUILD / "UNDERSTORY-Pages.zip"
    with ZipFile(BUILD / "UNDERSTORY-Web.zip") as src, ZipFile(dest, "w", ZIP_DEFLATED) as out:
        for name in src.namelist():
            if name not in ("index.html", "index.pck"):
                out.writestr(name, src.read(name))
        pack = src.read("index.pck")
        parts = []
        for offset in range(0, len(pack), CHUNK):
            data = pack[offset:offset + CHUNK]
            name = "pack-" + sha256(data).hexdigest()[:16] + ".bin"
            out.writestr(name, data)
            parts.append([name, offset, len(data)])
        html = src.read("index.html").decode()
        marker = "const engine = new Engine(GODOT_CONFIG);"
        if html.count(marker) != 1 or html.count("engine.startGame({") != 1:
            raise ValueError("Review the Godot Web launcher before splitting the pack")
        start = START.replace("PACK_MANIFEST", json.dumps(parts))
        html = html.replace(marker, marker + start).replace("engine.startGame({", "startPages({")
        out.writestr("index.html", html)
    with ZipFile(dest) as archive:
        if archive.testzip() or b"".join(archive.read(p[0]) for p in parts) != pack:
            raise ValueError("Pages pack differs from the tested Web export")
    print(dest, "verified", len(parts), "parts and", len(pack), "bytes")


if __name__ == "__main__":
    package()
