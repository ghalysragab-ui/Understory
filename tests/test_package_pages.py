"""Run with python3 tests/test_package_pages.py. No Godot installation required."""
import gzip
from hashlib import sha256
import json
from pathlib import Path
import random
import sys
import tempfile
import unittest
from unittest.mock import patch
from zipfile import ZipFile

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import package_pages as pages


# Only the narrow pieces of the Godot template inspected by the packager.
SCRIPT = """
loadPromise = preloader.loadPromise(`${loadPath}.wasm`, size, true);
new Response(response.clone().body);
WebAssembly.instantiateStreaming(Promise.resolve(r), imports).then(done);
WebAssembly.instantiate(buffer, imports).then(done);
"""
HTML = """
<script src="index.js"></script>
<script>
const engine = new Engine(GODOT_CONFIG);
engine.startGame({});
</script>
"""


class PagesTests(unittest.TestCase):
    def test_both_paths_match_export(self):
        chunk = 4096
        wasm = b"wasm" * chunk
        pack = b"a" * chunk + random.Random(178).randbytes(chunk) + b"a" * chunk + b"tail"
        with tempfile.TemporaryDirectory() as tmp, patch.object(pages, "CHUNK", chunk):
            root = Path(tmp)
            source = root / "UNDERSTORY-Web.zip"
            with ZipFile(source, "w") as src:
                src.writestr("index.html", HTML)
                src.writestr("index.js", SCRIPT)
                src.writestr("index.wasm", wasm)
                src.writestr("index.pck", pack)
                src.writestr("index.credits.txt", "Credits")
            old = source.read_bytes()
            pages.package(root)
            self.assertEqual(old, source.read_bytes())
            with ZipFile(root / "UNDERSTORY-Pages.zip") as out:
                html = out.read("index.html").decode()
                files = json.loads(html.split("const pageFiles = ", 1)[1].split(";", 1)[0])
                self.assertEqual(out.read("index.credits.txt"), b"Credits")
                self.assertNotIn("index.pck", out.namelist())
                self.assertIn("index.js?v=" + sha256(out.read("index.js")).hexdigest()[:16], html)
                self.assertIn("gzip", files[0])
                self.assertIn("gzip", files[1])
                self.assertNotIn("gzip", files[2])
                self.assertEqual(files[1]["gzip"], files[3]["gzip"])
                self.assertEqual(len(out.namelist()), len(set(out.namelist())))
                for name in out.namelist():
                    if name.startswith("pack-"):
                        data = out.read(name)
                        self.assertLessEqual(len(data), chunk)
                        self.assertEqual(name, "pack-" + sha256(data).hexdigest()[:16] + ".bin")
                for modern in (True, False):
                    restored = bytearray(len(pack))
                    for file in files:
                        data = (gzip.decompress(out.read(file["gzip"])) if modern and "gzip" in file
                                else out.read(file["raw"]))
                        self.assertEqual(len(data), file["size"])
                        if "offset" in file:
                            start = file["offset"]
                            restored[start:start + len(data)] = data
                        else:
                            self.assertEqual(data, wasm)
                    self.assertEqual(restored, pack)

    def test_template_change_is_detected(self):
        for broken in ("", SCRIPT + SCRIPT, SCRIPT.replace("response.clone()", "response")):
            with self.assertRaises(ValueError):
                pages.launcher(broken)


if __name__ == "__main__":
    unittest.main()
