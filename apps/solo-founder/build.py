"""Build Solo Founder for the web, offline HTML or macOS with Godot 4.7.2."""

import argparse
import base64
import gzip
import json
import os
from pathlib import Path
import shutil
import subprocess
import zipfile


ROOT = Path(__file__).resolve().parent
DIST = ROOT / "dist"
GODOT = os.getenv("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
EDITOR = [GODOT, "--headless", "--path", str(ROOT)]


def packs():
    """Deliver local data-only packs beside the game, outside its Godot bundle."""
    examples = {"custom": "Solo Founder Starter", "examples/classic": "Classic Startups", "examples/tokyo": "Tokyo After Hours",
                "examples/atelier": "First Light", "examples/cat": "Cat Founder", "examples/dragon": "Dragon Founder",
                "examples/greece": "Aegean Studio", "examples/makeover": "Studio Makeover",
                "examples/athens": "Athens Founders", "examples/launch-week": "Launch Week",
                "examples/two-offices": "Two Offices", "examples/motion": "Motion Studio", "examples/interface": "Midnight Studio"}
    for folder, name in examples.items():
        root = ROOT / folder
        target = DIST / (name + ".zip")
        with zipfile.ZipFile(target, "w", compression=zipfile.ZIP_DEFLATED, allowZip64=False) as archive:
            for file in sorted(root.rglob("*")):
                if file.suffix.lower() not in {".json", ".txt", ".png", ".jpg", ".jpeg", ".ttf", ".otf"}:
                    continue
                path = file.relative_to(root).as_posix()
                if path == "START_HERE.txt":
                    path = "START_HERE.md"
                if path == "animations.json" and folder != "custom":
                    motion = json.loads(file.read_text(encoding="utf-8"))
                    library = json.loads((ROOT / "custom" / path).read_text(encoding="utf-8"))
                    library["clips"].update(motion.get("clips", {}))
                    motion["clips"] = library["clips"]
                    archive.writestr(path, json.dumps(motion, indent=2))
                    continue
                archive.writestr(path, file.read_bytes())
            # Ship the referenced templates inside each example so it can be
            # edited independently of the in-game catalog.
            if folder != "custom":
                for guide in sorted((ROOT / "custom").glob("*.txt")):
                    key = "START_HERE.md" if guide.name == "START_HERE.txt" else guide.name
                    if key not in archive.namelist():
                        archive.writestr(key, guide.read_bytes())
                settings = root / "scene.json"
                scene = json.loads(settings.read_text(encoding="utf-8")) if settings.exists() else {}
                names = set(scene.get("models", {}).values())
                names.update(item["model"] for item in scene.get("objects", []))
                team = root / "team.json"
                if team.exists():
                    members = json.loads(team.read_text(encoding="utf-8")).get("members", {})
                    names.update(member.get("model", "") for member in members.values())
                catalog = (ROOT / "custom" / "models").glob("*.json")
                for model in sorted(catalog):
                    key = "models/" + model.name
                    if key in names and key not in archive.namelist():
                        archive.writestr(key, model.read_bytes())
            if "manifest.json" not in archive.namelist():
                raise RuntimeError(f"Missing manifest in {name}")
        if target.stat().st_size > 3 * 1024 * 1024:
            raise RuntimeError(f"Pack exceeds the ZIP limit: {name}")


def export_web():
    subprocess.run([*EDITOR, "--export-release", "Web", str(DIST / "index.html")], check=True)
    for extension in ("html", "js", "pck", "wasm"):
        if not (DIST / f"index.{extension}").stat().st_size:
            raise RuntimeError(f"Empty Godot export file: index.{extension}")


def portable():
    """Keep the standard Godot loader, providing its files from within this page."""
    page = (DIST / "index.html").read_text(encoding="utf-8")
    engine = (DIST / "index.js").read_text(encoding="utf-8")
    assets = {}
    for filename in ("index.wasm", "index.pck"):
        data = gzip.compress((DIST / filename).read_bytes(), compresslevel=6, mtime=0)
        assets[filename] = base64.b64encode(data).decode("ascii")

    # AudioWorklet loads modules by URL, independently of the engine's fetch calls.
    for suffix in (".audio.worklet.js", ".audio.position.worklet.js"):
        source = (DIST / ("index" + suffix)).read_bytes()
        pattern = "`${loadPath}" + suffix + "`"
        if pattern not in engine:
            raise RuntimeError("Unexpected Godot worklet URLs. Use Godot 4.7.2.")
        module = "data:text/javascript;base64," + base64.b64encode(source).decode("ascii")
        engine = engine.replace(pattern, json.dumps(module))

    # Godot probes for PWA updates even when PWA export is off. file:// cannot
    # use service workers, and Chromium rejects that probe on local files.
    engine = engine.replace('if("serviceWorker"in navigator)',
                            'if(location.protocol !== "file:" && "serviceWorker" in navigator)')

    # Scope the offline fetch function to Godot. Stream decompression into the
    # existing progress callback and WebAssembly compiler, even on file://.
    loader = """
    (function (assets) {
      function decode(base64) {
        if (Uint8Array.fromBase64) return Uint8Array.fromBase64(base64)
        const binary = atob(base64)
        const bytes = new Uint8Array(binary.length)
        for (let i = 0; i < bytes.length; i++) bytes[i] = binary.charCodeAt(i)
        return bytes
      }
      async function fetch(file) {
        if (!assets[file]) throw new Error('Missing embedded file ' + file)
        if (!window.DecompressionStream) throw new Error('Use a browser with gzip support.')
        const bytes = decode(assets[file])
        delete assets[file]
        const data = new Blob([bytes]).stream().pipeThrough(new DecompressionStream('gzip'))
        const type = file.endsWith('.wasm') ? 'application/wasm' : 'application/octet-stream'
        return new Response(data, {headers: {'Content-Type': type}})
      }
    """
    script = loader + engine + "\n})(" + json.dumps(assets) + ");"
    tag = '<script src="index.js"></script>'
    if page.count(tag) != 1:
        raise RuntimeError("Expected one Godot engine script in the exported shell.")
    inline = "<script>" + script.replace("</script", r"<\/script") + "</script>"
    (DIST / "Solo Founder.html").write_text(page.replace(tag, inline), encoding="utf-8")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--portable", action="store_true", help="also build dist/Solo Founder.html")
    parser.add_argument("--macos", action="store_true", help="build the macOS app instead of the website or alongside --portable")
    parser.add_argument("--packs-only", action="store_true", help="only build the starter and example ZIPs")
    args = parser.parse_args()
    for folder in (DIST, ROOT / "build"):
        folder.mkdir(exist_ok=True)
        (folder / ".gdignore").touch()
    packs()
    if args.packs_only:
        raise SystemExit(0)
    subprocess.run([*EDITOR, "--import"], check=True)
    if args.macos:
        app = ROOT / "build" / "Solo Founder.app"
        subprocess.run([*EDITOR, "--export-release", "macOS", str(app)], check=True)
    if not args.macos or args.portable:
        export_web()
    if args.portable:
        portable()
