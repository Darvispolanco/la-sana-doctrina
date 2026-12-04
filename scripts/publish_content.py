#!/usr/bin/env python3
"""Publica documentos de Defensa como archivos individuales con hashes."""
from __future__ import annotations

import hashlib
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "defensa_doctrinal"
OUTPUT = ROOT / "docs" / "content"
DEFENSE_OUTPUT = OUTPUT / "defensa"
INDEX = SOURCE / "indice.json"

entries = json.loads(INDEX.read_text(encoding="utf-8"))
if len(entries) != 100:
    raise SystemExit(f"Se esperaban 100 documentos de Defensa; encontrados: {len(entries)}")

DEFENSE_OUTPUT.mkdir(parents=True, exist_ok=True)
files: dict[str, dict[str, object]] = {}
seen: set[str] = set()

for entry in entries:
    filename = entry.get("file", "")
    doc_id = entry.get("id", "")
    if not filename or Path(filename).name != filename or not filename.endswith(".md"):
        raise SystemExit(f"Nombre de documento no válido: {filename!r}")
    if filename in seen:
        raise SystemExit(f"Documento duplicado en el índice: {filename}")
    seen.add(filename)

    source = SOURCE / filename
    if not source.is_file():
        raise SystemExit(f"Falta el documento declarado en el índice: {filename}")
    data = source.read_bytes()
    if not data or len(data) > 2 * 1024 * 1024:
        raise SystemExit(f"Tamaño no permitido para {filename}")
    target = DEFENSE_OUTPUT / filename
    target.write_bytes(data)
    relative = f"defensa/{filename}"
    files[relative] = {
        "id": doc_id,
        "sha256": hashlib.sha256(data).hexdigest(),
        "size": len(data),
    }

manifest = {
    "schemaVersion": 1,
    "contentVersion": hashlib.sha256(
        json.dumps(files, sort_keys=True, ensure_ascii=False).encode("utf-8")
    ).hexdigest(),
    "files": files,
}
(OUTPUT / "manifest.json").write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
    encoding="utf-8",
)
print(f"Contenido de Defensa validado y publicado: {len(files)} documentos.")
