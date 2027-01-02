"""Build the Pages launcher. The standalone and offline exports stay untouched."""
import gzip
from hashlib import sha256
import json
from pathlib import Path
from zipfile import ZipFile, ZIP_DEFLATED, ZIP_STORED

BUILD = Path(__file__).resolve().parents[1] / "build"
CHUNK = 10 * 1024 * 1024  # Fits a 16 MiB request after base64 expansion.


# Start the large downloads while index.js is still arriving. Only preload
# one representation per resource. Safari before 16.4 uses the raw files.
PRELOAD = """
const pageFiles = PAGE_MANIFEST;
const pageGzip = typeof DecompressionStream === 'function' && typeof TransformStream === 'function';
for (const file of pageFiles) {
    file.url = (pageGzip && file.gzip) || file.raw;
    const link = document.createElement('link');
    link.rel = 'preload';
    link.as = 'fetch';
    link.crossOrigin = 'anonymous';
    link.href = file.url;
    document.head.appendChild(link);
}
"""

# Keep Godot's normal filesystem, worklet URLs and startup. Forward one
# streaming response to the compiler. No global fetch override, Blob URLs,
# extra full-size WASM copy or wait for the PCK before compilation starts.
START = """
let pageRuntime, pageFailure;
async function startPages(options) {
    const pack = 'index.pck';
    const data = new Uint8Array(GODOT_CONFIG.fileSizes[pack]);
    const total = data.length + GODOT_CONFIG.fileSizes['index.wasm'];
    let loaded = 0, reported = 0;
    function progress(count) {
        loaded += count;
        // Gzip output arrives in thousands of small chunks.
        if (loaded === total || loaded - reported >= 262144) {
            options.onProgress(loaded, total);
            reported = loaded;
        }
    }

    async function download(file) {
        const response = await fetch(file.url);
        if (!response.ok) throw new Error('Failed to load ' + file.url + '. Please reload.');
        const incomplete = new Error('Incomplete game download. Please reload.');
        if (!response.body || typeof TransformStream !== 'function') {
            const bytes = await response.arrayBuffer();
            if (bytes.byteLength !== file.size) throw incomplete;
            progress(file.size);
            return new Response(bytes);
        }
        let stream = response.body;
        if (file.url === file.gzip) stream = stream.pipeThrough(new DecompressionStream('gzip'));
        let count = 0;
        return new Response(stream.pipeThrough(new TransformStream({
            transform(bytes, controller) {
                count += bytes.byteLength;
                if (count > file.size) throw incomplete;
                progress(bytes.byteLength);
                controller.enqueue(bytes);
            },
            flush() {
                if (count !== file.size) throw incomplete;
            }
        })));
    }

    async function initEngine(file) {
        pageRuntime = await download(file);
        return new Promise((resolve, reject) => {
            pageFailure = reject;
            engine.init(GODOT_CONFIG.executable).then(resolve, reject);
        });
    }

    async function loadPart(file) {
        const part = await download(file);
        if (!part.body) {
            data.set(new Uint8Array(await part.arrayBuffer()), file.offset);
            return;
        }
        let offset = file.offset;
        const reader = part.body.getReader();
        while (true) {
            const {done, value} = await reader.read();
            if (done) break;
            data.set(value, offset);
            offset += value.byteLength;
        }
    }

    await Promise.all([initEngine(pageFiles[0]), ...pageFiles.slice(1).map(loadPart)]);
    await engine.preloadFile(data, pack);
    return engine.start({ ...options, args: ['--main-pack', pack, ...GODOT_CONFIG.args] });
}
"""


def launcher(source):
    # Narrow substitutions in the generated Pages copy, like offline_html().
    # A cached previous HTML still uses the regular Godot request. Only one
    # instance starts on this page, so cloning a 39 MB response is unnecessary.
    changes = {
        'loadPromise = preloader.loadPromise(`${loadPath}.wasm`, size, true);':
            'loadPromise = typeof pageRuntime === "undefined" ? preloader.loadPromise(`${loadPath}.wasm`, size, true) : Promise.resolve(pageRuntime);',
        'response.clone().body': 'response.body',
        'WebAssembly.instantiateStreaming(Promise.resolve(r), imports).then(done);':
            'WebAssembly.instantiateStreaming(Promise.resolve(r), imports).then(done, typeof pageFailure === "function" ? pageFailure : undefined);',
        'WebAssembly.instantiate(buffer, imports).then(done);':
            'WebAssembly.instantiate(buffer, imports).then(done, typeof pageFailure === "function" ? pageFailure : undefined);',
    }
    for before, after in changes.items():
        if source.count(before) != 1:
            raise ValueError("Review the Godot Web launcher before modifying " + before)
        source = source.replace(before, after)
    return source


def add_asset(out, raw, offset=None):
    def write(data, compression):
        name = "pack-" + sha256(data).hexdigest()[:16] + ".bin"
        if name not in out.namelist():
            out.writestr(name, data, compress_type=compression)
        return name

    zipped = gzip.compress(raw, compresslevel=6, mtime=0)
    file = {"size": len(raw)}
    if offset is None:
        file["raw"] = "index.wasm"
        out.writestr(file["raw"], raw)
    else:
        file.update(raw=write(raw, ZIP_DEFLATED), offset=offset)
    # Most of the PCK is already compressed audio and meshes. Keep one
    # shared file for all clients when recompression saves under 8%.
    if len(zipped) <= CHUNK and len(zipped) < .92 * len(raw):
        file["gzip"] = write(zipped, ZIP_STORED)
    return file


def package(build=None):
    build = build or BUILD
    dest = build / "UNDERSTORY-Pages.zip"
    with ZipFile(build / "UNDERSTORY-Web.zip") as src, ZipFile(dest, "w", ZIP_DEFLATED) as out:
        for name in src.namelist():
            if name not in ("index.html", "index.js", "index.pck", "index.wasm"):
                out.writestr(name, src.read(name))
        wasm = src.read("index.wasm")
        pack = src.read("index.pck")
        files = [add_asset(out, wasm)]
        for offset in range(0, len(pack), CHUNK):
            files.append(add_asset(out, pack[offset:offset + CHUNK], offset))
        js = launcher(src.read("index.js").decode()).encode()
        out.writestr("index.js", js)
        html = src.read("index.html").decode()
        marker = "const engine = new Engine(GODOT_CONFIG);"
        tag = '<script src="index.js"></script>'
        if any(html.count(m) != 1 for m in [tag, marker, "engine.startGame({"]):
            raise ValueError("Review the Godot Web launcher before splitting the pack")
        preload = PRELOAD.replace("PAGE_MANIFEST", json.dumps(files))
        version = sha256(js).hexdigest()[:16]
        script = tag.replace("index.js", f"index.js?v={version}")
        html = html.replace(tag, f"<script>{preload}</script>\n{script}")
        html = html.replace(marker, marker + START).replace("engine.startGame({", "startPages({")
        out.writestr("index.html", html)
    with ZipFile(dest) as archive:
        if archive.testzip():
            raise ValueError("Damaged Pages archive")
        for file in files:
            start = file.get("offset", 0)
            expected = wasm if "offset" not in file else pack[start:start + file["size"]]
            if archive.read(file["raw"]) != expected or ("gzip" in file and gzip.decompress(archive.read(file["gzip"])) != expected):
                raise ValueError("Pages data differs from the tested Web export")
        transferred = sum(archive.getinfo(f.get("gzip", f["raw"])).file_size for f in files)
    print(dest, "verified", len(files) - 1, "parts and", len(pack), "bytes")
    print("WASM and PCK download:", transferred, "bytes with gzip,", len(pack) + len(wasm), "without")


if __name__ == "__main__":
    package()
