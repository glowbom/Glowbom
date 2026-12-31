"""Build a single-threaded WebGL player and the editable Godot project."""
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
from zipfile import ZIP_DEFLATED, ZipFile, ZipInfo

ROOT = Path(__file__).resolve().parent
GODOT = os.getenv("GODOT") or shutil.which("godot") or "/Applications/Godot.app/Contents/MacOS/Godot"
SETUPS = ("starter", "example", "cat-runner", "kavala", "drama", "gestures")
DATA = (*(name + ".json" for name in SETUPS), "schema.json", "FORMAT.md")
SCRIPTS = ("pack.js", "world.css", "world.js", "settings.css", "settings.js", "editor.js", "race.css", "race.js",
           "sound.js", "sound.css", "mixer.js")
SOURCE = (
    "city_map.gd", "map_props.gd", "tests/check_map.gd",
    "drama_map.gd", "drama_overlooks.gd", "drama_birds.gd", "drama_cafe.gd",
    "drama_park.gd", "drama_landscape.gd", "springs.gdshader", "mist.gdshader",
    "audio.gd", "animal.gd", "motions.gd", "tests/check_motions.gd",
    "project.godot", "world.tscn", "world.gd", "town.gd", "walker.gd", "career.gd", "encounters.gd",
    "bridge.gd", "marin.gd", "trail.gd", "flora.gd", "tide.gdshader", "terrain.gd", "scenery.gd",
    "waterfront.gd", "streets.gd", "wharf.gd", "embarcadero.gd",
    "rain.gdshader", "bay.gdshader", "surfaces.gdshader", "backdrop.gd", "backdrop.gd.uid", "world.gd.uid", "town.gd.uid", "walker.gd.uid", "export_presets.cfg", "build.py",
    "README.md", "WALKTHROUGH.md", "project-book/README.md", "glowbom.json", "tests/check.gd", "tests/check.gd.uid", "web/credits.gd.uid",
    "web/credits.gd", "web/shell.html", *DATA, *("web/" + file for file in SCRIPTS),
)
RUNTIME = (
    "index.html", "index.js", "index.wasm", "index.pck", "index.png",
    "index.audio.worklet.js", "index.audio.position.worklet.js", "licenses.txt",
)


def engine(root, *args):
    result = subprocess.run([GODOT, "--headless", "--path", str(root), *args],
                            capture_output=True, text=True, timeout=180)
    if result.returncode or "ERROR:" in result.stderr:
        raise SystemExit(result.stdout[-1200:] + result.stderr[-2000:])
    if "--script" in args:
        print(result.stdout.strip())


def build(out):
    if (out / "audio").exists():
        raise SystemExit("Move the old audio folder out of the build directory before exporting World.")
    # Export only reviewed sources, even if a working tree has extra resources.
    with tempfile.TemporaryDirectory(prefix="world-web-") as directory:
        project = Path(directory).resolve()
        dist = project / "dist"
        dist.mkdir()
        (dist / ".gdignore").touch()
        for name in SOURCE:
            path = ROOT / name
            if path.resolve() != path:
                raise ValueError("Unexpected link in World project")
            (project / name).parent.mkdir(exist_ok=True, parents=True)
            shutil.copyfile(path, project / name)
        engine(project, "--import")
        engine(project, "--script", "res://tests/check.gd")
        engine(project, "--script", "res://tests/check_map.gd")
        engine(project, "--script", "res://tests/check_motions.gd")
        engine(project, "--script", "res://web/credits.gd")
        engine(project, "--export-release", "Web", str(dist / "index.html"))
        out.mkdir(parents=True, exist_ok=True)
        (out / ".gdignore").touch()
        for name in RUNTIME:
            shutil.copyfile(dist / name, out / name)
        for name in SCRIPTS:
            shutil.copyfile(project / "web" / name, out / name)
        for name in DATA:
            shutil.copyfile(project / name, out / name)
        for base in SETUPS:
            with ZipFile(out / (base + ".zip"), "w") as pack:
                info = ZipInfo("world.json")
                info.create_system = 0
                info.external_attr = 0
                pack.writestr(info, (project / (base + ".json")).read_bytes())
                info.external_attr = 0  # Match the browser ZIP writer.
        license_file = ROOT / "LICENSE"
        if not license_file.is_file():
            license_file = ROOT.parent.parent / "LICENSE"
        with ZipFile(out / "source.zip", "w", ZIP_DEFLATED) as archive:
            archive.write(license_file, "LICENSE")
            for name in SOURCE:
                archive.write(project / name, name)
        print(f"World is ready in {out}")


if __name__ == "__main__":
    build(ROOT / "dist")
