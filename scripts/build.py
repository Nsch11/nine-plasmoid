#!/usr/bin/env python3
"""Build a NINE widget and a matching source archive, without invoking Plasma."""
# SPDX-License-Identifier: GPL-2.0-or-later
import gettext
import hashlib
import io
import json
from pathlib import Path
import re
import subprocess
import xml.etree.ElementTree as ET
from zipfile import ZipFile, ZipInfo, ZIP_DEFLATED

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "dist"
PLUGIN = "io.github.nsch11.nine"
LOCALES = ("ru", "de")


def read_file(relative):
    path = ROOT / relative
    if path.resolve() != path or not path.is_file():
        raise ValueError(f"Expected regular source file: {relative}")
    return path.read_bytes()


def write_zip(name, files):
    archive = io.BytesIO()
    with ZipFile(archive, "w") as z:
        for path, data in sorted(files.items()):
            info = ZipInfo(path, date_time=(1980, 1, 1, 0, 0, 0))
            info.create_system = 3
            info.external_attr = 0o100644 << 16
            z.writestr(info, data, compress_type=ZIP_DEFLATED, compresslevel=9)
    with ZipFile(archive) as z:
        if z.testzip() or set(z.namelist()) != files.keys():
            raise ValueError(f"Invalid archive: {name}")
    OUT.mkdir(exist_ok=True)
    payload = archive.getvalue()
    (OUT / name).write_bytes(payload)
    return f"{hashlib.sha256(payload).hexdigest()}  {name}\n"


def main():
    meta = json.loads(read_file("metadata.json"))["KPlugin"]
    version = meta["Version"]
    if (meta["Id"], meta["Name"]) != (PLUGIN, "NINE") or not re.fullmatch(r"\d+\.\d+\.\d+", version):
        raise ValueError("Check NINE identity and version")
    if meta.get("Icon") != "/images/nine.svg":
        raise ValueError("Check the bundled NINE icon path")
    files = {path: read_file(path) for path in (
        "metadata.json", "LICENSE", "SOURCES.md", "README.md", "README.ru.md",
        "contents/images/nine.svg",
        "contents/config/config.qml", "contents/config/main.xml", "contents/ui/main.qml",
    )}
    if ET.fromstring(files["contents/images/nine.svg"]).tag != "{http://www.w3.org/2000/svg}svg":
        raise ValueError("Expected an SVG for the NINE icon")
    for pattern in ("*.qml", "*.js", "code/*.js"):
        for path in (ROOT / "contents/ui").glob(pattern):
            if not re.fullmatch(r"[a-zA-Z0-9_]+\.(qml|js)", path.name):
                raise ValueError(f"Unexpected file: {path.name}")
            key = path.relative_to(ROOT).as_posix()
            files[key] = read_file(key)
    if f'NINE {version} · NINE Is Not Eleven' not in files["contents/ui/ConfigGeneral.qml"].decode():
        raise ValueError("Update the version shown in Settings")
    config = ET.fromstring(files["contents/config/main.xml"])
    settings = {e.attrib["name"]: e.findtext("{*}default") for e in config.findall(".//{*}entry")}
    for key in ("showWeather", "enableShellRunner"):
        if settings[key] != "false":
            raise ValueError(f"{key} must be opt-in")
    code = "\n".join(data.decode() for path, data in files.items() if path.endswith((".qml", ".js")))
    missing = set(re.findall(r"\bconfiguration\.(\w+)", code)).difference(settings)
    if missing:
        raise ValueError(f"Unknown settings: {sorted(missing)}")
    labels = {json.loads(match) for match in re.findall(r'\bi18n\(("(?:[^"\\]|\\.)*")', code)}
    compiled = {}
    for lang in LOCALES:
        catalog = f"translate/{lang}.po"
        files[catalog] = read_file(catalog)
        data = subprocess.run(["msgfmt", "--check", "-o", "-", "-"],
                              input=files[catalog], stdout=subprocess.PIPE, check=True).stdout
        tr = gettext.GNUTranslations(io.BytesIO(data))
        if tr.info()["language"] != lang:
            raise ValueError(f"Unexpected language in {catalog}")
        for label in sorted(labels):
            if label not in tr._catalog:
                raise ValueError(f"Missing {lang} translation: {label}")
            if sorted(re.findall(r"%\d+", label)) != sorted(re.findall(r"%\d+", tr.gettext(label))):
                raise ValueError(f"Placeholder mismatch: {lang} {label}")
        compiled[f"contents/locale/{lang}/LC_MESSAGES/plasma_applet_{PLUGIN}.mo"] = data
    for name, data in files.items():
        if re.search(rb"/(?:home|run/media)/[\w.-]+/|api\.github\.com/repos/", data):
            raise ValueError(f"Local or stale reference in {name}")
    widget = f"nine-{version}.plasmoid"
    base = f"nine-plasmoid-{version}"
    sources = dict(files)
    for path in ("scripts/build.py", "tests/tst_AppSortModel.qml", "docs/RELEASE.md", ".gitignore"):
        sources[path] = read_file(path)
    # Keep the gallery in the source archive. The installed widget needs only its icon.
    for language in ("en", "ru"):
        for view in ("home", "grid", "rows"):
            path = f"docs/screenshots/{view}-{language}.png"
            sources[path] = read_file(path)
    gallery = (meta["Website"] + "/raw/refs/heads/main/docs/screenshots/").encode()
    for readme in ("README.md", "README.ru.md"):
        files[readme] = files[readme].replace(b"docs/screenshots/", gallery)
    sums = write_zip(widget, {**files, **compiled})
    sums += write_zip(f"{base}.zip", {f"{base}/{k}": v for k, v in sources.items()})
    (OUT / "SHA256SUMS").write_text(sums, encoding="utf-8")
    print(sums, end="")


if __name__ == "__main__":
    main()
