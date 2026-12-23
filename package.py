"""Verify the release in an empty AddOns directory before replacing the ZIP."""
from pathlib import Path
from tempfile import TemporaryDirectory
from zipfile import ZipFile, ZIP_DEFLATED
from subprocess import run

root = Path(__file__).resolve().parent
addon = root / "TrailBlazer"
toc = (addon / "TrailBlazer.toc").read_text().splitlines()
version = next(line.split()[-1] for line in toc if line.startswith("## Version:"))
name = f"TrailBlazer-{version}.zip"
with TemporaryDirectory(dir=root) as temp:
    directory = Path(temp)
    dest = directory / "AddOns"
    path = directory / name
    with ZipFile(path, "w", ZIP_DEFLATED) as archive:
        for f in sorted(addon.rglob("*")):
            if f.is_file() and f.suffix in {".lua", ".toc", ".md", ".txt", ".tga", ".ttf"}:
                archive.write(f, f.relative_to(root).as_posix())
    with ZipFile(path) as archive:
        assert archive.testzip() is None
        for asset in ("Interface.tga", "Ornaments.tga", "Carlito-Regular.ttf", "Carlito-Bold.ttf"):
            assert archive.getinfo("TrailBlazer/Media/" + asset).file_size > 0
        archive.extractall(dest)
    assert list(dest.iterdir()) == [dest / "TrailBlazer"]
    run(["luac5.1", "-p", *sorted(dest.rglob("*.lua"))], check=True)
    run(["lua5.1", root / "test.lua"], cwd=dest, check=True)
    path.replace(root / name)
    print(name)
