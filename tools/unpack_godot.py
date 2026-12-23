"""Extract the verified Godot archives into .tools/godot (self-contained mode)."""
import pathlib
import shutil
import zipfile

ROOT = pathlib.Path(__file__).resolve().parent.parent / ".tools"
GODOT = ROOT / "godot"
TEMPLATES = GODOT / "editor_data" / "export_templates" / "4.8.stable"


def main() -> None:
    TEMPLATES.mkdir(parents=True, exist_ok=True)
    (GODOT / "._sc_").touch()
    with zipfile.ZipFile(ROOT / "dl" / "Godot_v4.8-stable_windows_arm64.exe.zip") as archive:
        archive.extractall(GODOT)
    with zipfile.ZipFile(ROOT / "dl" / "Godot_v4.8-stable_export_templates.tpz") as archive:
        for name in archive.namelist():
            base = pathlib.PurePosixPath(name).name
            if base == "version.txt" or base == "macos.zip" or base.startswith("windows_"):
                with archive.open(name) as src, open(TEMPLATES / base, "wb") as dst:
                    shutil.copyfileobj(src, dst)


main()
