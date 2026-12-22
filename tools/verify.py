"""Check the standalone layout, docs, inventory and optional ZIP. Python 3.12."""
import argparse
from hashlib import sha256
from pathlib import Path
import re
from xml.etree import ElementTree
from zipfile import ZipFile, ZIP_DEFLATED, ZipInfo

ROOT = Path(__file__).resolve().parents[1]
ADDON = ROOT / "Talonquill"
INVENTORY = ROOT / "docs/Contents.sha256"
RELEASE = {"3.0.1": "b7fb633bd6374a6fef8e6b7075b8f651c3565c4c10c992e52e14e5eed0a69dc8"}


def require(ok, reason):
    if not ok:
        raise SystemExit(reason)


def payload():
    toc = (ADDON / "Talonquill.toc").read_text(encoding="utf-8-sig").splitlines()
    version = next(line.split()[-1] for line in toc if line.startswith("## Version:"))
    require(re.fullmatch(r"\d+\.\d+\.\d+", version), "Invalid version")
    expected = {"Bindings.xml", "README.md", "Talonquill.toc"}
    for line in toc:
        if line.endswith(".lua"):
            expected.add(line)
    media = (
        "Alarm.ogg Astrolabe.tga Chime.ogg Flight.tga FlightLight.tga Gold.tga "
        "Jade.tga JadeLight.tga Marcellus-Regular.ttf Outfit-Bold.ttf Outfit-Medium.ttf "
        "Quill.tga QuillLight.tga Seals.tga Talonquill.tga Vellum.tga Wings.tga "
        "marcellus-OFL.txt outfit-OFL.txt"
    )
    expected.update("Media/" + name for name in media.split())
    entries = list(ADDON.rglob("*"))
    require(not ADDON.is_symlink() and not any(p.is_symlink() for p in entries), "Linked file")
    actual = {p.relative_to(ADDON).as_posix() for p in entries if p.is_file()}
    require(actual == expected, f"Unexpected or missing payload files: {actual ^ expected}")
    require(len(ElementTree.parse(ADDON / "Bindings.xml").findall("Binding")) == 8, "Bindings")
    return version, {"Talonquill/" + n: (ADDON / n).read_bytes() for n in sorted(actual)}


def links():
    total = 0
    for doc in [*ROOT.glob("*.md"), *ADDON.glob("*.md"), *(ROOT / "docs").rglob("*.md")]:
        for link in re.findall(r'(?:\]\(|(?:href|src)=")([^)"]+)[)"]', doc.read_text(encoding="utf-8")):
            if link.startswith(("https://", "#")):
                continue
            path = (doc.parent / link.split("#")[0]).resolve()
            require(path.is_relative_to(ROOT) and path.exists(), f"Broken link in {doc.name}: {link}")
            total += 1
    print(f"{total} local documentation links checked")


def verify(file, files):
    with ZipFile(file) as z:
        require(len(z.infolist()) == len(files), "Duplicate or missing ZIP entry")
        require(set(z.namelist()) == files.keys(), "Unexpected ZIP paths or filename case")
        for entry in z.infolist():
            require(entry.file_size == len(files[entry.filename]), f"Length mismatch {entry.filename}")
            require(z.read(entry) == files[entry.filename], f"Payload mismatch {entry.filename}")
        require(z.testzip() is None, "CRC mismatch")
    digest = sha256(file.read_bytes()).hexdigest()
    print(f"{file.name}  SHA-256 {digest}")
    return digest


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    modes = parser.add_mutually_exclusive_group()
    modes.add_argument("--zip", type=Path, help="Verify the original release archive")
    modes.add_argument("--build", action="store_true", help="Write and check a new local archive")
    modes.add_argument("--inventory", action="store_true", help="Refresh the source inventory")
    args = parser.parse_args()
    version, files = payload()
    manifest = "".join(f"{sha256(data).hexdigest()}  {name}\n" for name, data in files.items())
    if args.inventory:
        INVENTORY.write_text(manifest, encoding="utf-8", newline="\n")
    require(INVENTORY.read_text(encoding="utf-8") == manifest, "Runtime changed. Review the inventory.")
    print(f"TalonQuill {version} - {len(files)} files checked")
    links()
    if args.zip:
        digest = verify(args.zip, files)
        require(digest == RELEASE.get(version), "No matching published ZIP hash")
    if args.build:
        output = ROOT / "dist" / f"Talonquill-{version}.zip"
        output.parent.mkdir(exist_ok=True)
        with ZipFile(output, "x") as z:
            for name, data in files.items():
                info = ZipInfo(name, date_time=(2020, 1, 1, 0, 0, 0))
                info.create_system = 3
                info.external_attr = 0o100644 << 16
                z.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)
        verify(output, files)


if __name__ == "__main__":
    main()
