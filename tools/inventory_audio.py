"""Catalog the supplied Sonniss bundle, retaining license evidence with the originals."""
import json
from pathlib import Path
import xml.etree.ElementTree as ET
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
INBOX = ROOT / "art/inbox/sonniss_gdc"
CATALOG = ROOT / "docs/asset-review/sonniss_gdc.json"


def credits():
    with ZipFile(next(INBOX.glob("*.xlsx"))) as book:
        strings = ["".join(i.itertext()) for i in ET.fromstring(book.read("xl/sharedStrings.xml"))]
        entries = {}
        for sheet in ("sheet1", "sheet2"):
            rows = ET.fromstring(book.read(f"xl/worksheets/{sheet}.xml")).find("{*}sheetData")
            for row in list(rows)[1:]:
                values = [strings[int(c.findtext("{*}v"))] if c.get("t") == "s" else c.findtext("{*}v") for c in row]
                if len(values) >= 4 and values[0]:
                    entries[values[0].strip().casefold()] = dict(library=values[1], supplier=values[2], url=values[3])
        return entries


if __name__ == "__main__":
    metadata = credits()
    files = []
    for path in sorted(INBOX.rglob("*.wav")):
        entry = dict(file=path.relative_to(INBOX).as_posix(), bytes=path.stat().st_size)
        entry.update(metadata.get(path.name.casefold(), {}))
        files.append(entry)
    catalog = dict(source="Sonniss Game Audio GDC Bundle 2024 Part 8", license="License - GDC Game Audio.pdf",
                   files=files)
    CATALOG.write_text(json.dumps(catalog, indent=2, ensure_ascii=False) + "\n")
    print(len(files), "WAVs,", sum("supplier" in entry for entry in files), "matched to spreadsheet")
