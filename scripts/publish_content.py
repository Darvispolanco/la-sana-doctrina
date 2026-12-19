#!/usr/bin/env python3
"""Valida y publica el catálogo incremental de contenido de La Sana Doctrina."""
from __future__ import annotations

import hashlib
import json
import subprocess
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "assets" / "defensa_doctrinal"
OUTPUT = ROOT / "docs" / "content"
DEFENSE_OUTPUT = OUTPUT / "defensa"
INDEX = SOURCE / "indice.json"
MAX_BYTES = 12 * 1024 * 1024

entries = json.loads(INDEX.read_text(encoding="utf-8"))
if len(entries) != 100:
    raise SystemExit(f"Se esperaban 100 documentos de Defensa; encontrados: {len(entries)}")

OUTPUT.mkdir(parents=True, exist_ok=True)
DEFENSE_OUTPUT.mkdir(parents=True, exist_ok=True)
files: dict[str, dict[str, Any]] = {}
seen: set[str] = set()


def add_file(relative: str, data: bytes, item_id: str, category: str,
             title: str, description: str) -> None:
    if not data or len(data) > MAX_BYTES:
        raise SystemExit(f"Tamaño no permitido para {relative}")
    files[relative] = {
        "id": item_id,
        "category": category,
        "title": title,
        "description": description,
        "sha256": hashlib.sha256(data).hexdigest(),
        "size": len(data),
    }


for entry in entries:
    filename = entry.get("file", "")
    doc_id = str(entry.get("id", "")).strip()
    if (not filename or Path(filename).name != filename
            or not filename.endswith(".md") or not doc_id):
        raise SystemExit(f"Nombre o ID de documento no válido: {filename!r}")
    if filename in seen:
        raise SystemExit(f"Documento duplicado en el índice: {filename}")
    seen.add(filename)

    source = SOURCE / filename
    if not source.is_file():
        raise SystemExit(f"Falta el documento declarado en el índice: {filename}")
    data = source.read_bytes()
    target = DEFENSE_OUTPUT / filename
    target.write_bytes(data)
    relative = f"defensa/{filename}"
    add_file(relative, data, doc_id, "defensa",
             entry.get("title") or Path(filename).stem.replace("_", " "),
             "Documento de defensa doctrinal")


def include_json_category(folder: str, category: str, minimum: int) -> int:
    directory = OUTPUT / folder
    if not directory.is_dir():
        raise SystemExit(
            f"No se generó {folder}. Ejecuta scripts/export_content.dart antes de publicar."
        )
    paths = sorted(directory.glob("*.json"))
    if len(paths) < minimum:
        raise SystemExit(f"Se esperaban al menos {minimum} archivos en {folder}; encontrados: {len(paths)}")
    ids: set[str] = set()
    for path in paths:
        if path.is_symlink() or path.parent != directory or path.suffix != ".json":
            raise SystemExit(f"Ruta no permitida en {folder}: {path.name}")
        raw = path.read_bytes()
        try:
            payload = json.loads(raw)
        except (UnicodeDecodeError, json.JSONDecodeError) as error:
            raise SystemExit(f"JSON no válido en {path}: {error}") from error
        if not isinstance(payload, dict):
            raise SystemExit(f"El archivo {path} debe contener un objeto JSON")
        item_id = str(payload.get("id", "")).strip()
        if not item_id or item_id in ids:
            raise SystemExit(f"ID vacío o duplicado en {folder}: {item_id!r}")
        ids.add(item_id)
        title = str(payload.get("title") or payload.get("term") or path.stem)
        description = str(payload.get("description") or payload.get("definition") or "")
        add_file(f"{folder}/{path.name}", raw, item_id, category, title, description)
    return len(paths)


study_count = include_json_category("estudios", "estudios", 150)
quiz_count = include_json_category("evaluaciones", "evaluaciones", 50)

dictionary_dir = OUTPUT / "diccionario"
dictionary_file = dictionary_dir / "terminos.json"
if not dictionary_file.is_file():
    raise SystemExit("No se generó diccionario/terminos.json")
dictionary_raw = dictionary_file.read_bytes()
dictionary_payload = json.loads(dictionary_raw)
terms = dictionary_payload.get("terms") if isinstance(dictionary_payload, dict) else None
if not isinstance(terms, list) or len(terms) < 600:
    raise SystemExit("El diccionario exportado debe contener al menos 600 términos")
term_ids = [term.get("id") for term in terms if isinstance(term, dict)]
if len(term_ids) != len(terms) or len(set(term_ids)) != len(term_ids):
    raise SystemExit("El diccionario contiene términos inválidos o identificadores duplicados")
add_file(
    "diccionario/terminos.json",
    dictionary_raw,
    str(dictionary_payload.get("id", "dictionary_terms")),
    "diccionario",
    "Diccionario teológico",
    f"{len(terms)} términos teológicos",
)


# Las piezas de perfil y portada se convierten a PNG para conservar el
# diseño completo (tipografía, filtros y efectos) en Flutter.
BRAND_SOURCE = ROOT / "assets" / "brand"
PROFILE_OUTPUT = OUTPUT / "perfil"
PROFILE_ASSETS = ROOT / "assets" / "content" / "perfil"
PROFILE_OUTPUT.mkdir(parents=True, exist_ok=True)
PROFILE_ASSETS.mkdir(parents=True, exist_ok=True)
for source_name, target_name, width, height, title, description in [
    (
        "perfil-la-sana-doctrina.svg",
        "perfil-la-sana-doctrina.png",
        1024,
        1024,
        "Imagen de perfil",
        "Emblema de identidad visual de La Sana Doctrina",
    ),
    (
        "la-sana-doctrina-portada.svg",
        "la-sana-doctrina-portada.png",
        1600,
        900,
        "Portada de La Sana Doctrina",
        "Portada editorial de la aplicación",
    ),
]:
    source = BRAND_SOURCE / source_name
    if not source.is_file():
        raise SystemExit(f"Falta el recurso de identidad visual: {source_name}")
    asset_target = PROFILE_ASSETS / target_name
    subprocess.run(
        [
            "rsvg-convert",
            "-w", str(width),
            "-h", str(height),
            str(source),
            "-o", str(asset_target),
        ],
        check=True,
    )
    data = asset_target.read_bytes()
    if not data.startswith(b"\x89PNG\r\n\x1a\n"):
        raise SystemExit(f"No se pudo generar el PNG de identidad visual: {target_name}")
    (PROFILE_OUTPUT / target_name).write_bytes(data)
    add_file(
        f"perfil/{target_name}",
        data,
        f"profile_{target_name.removesuffix('.png')}",
        "perfil",
        title,
        description,
    )


# Publicar la Biblia offline como contenido independiente y actualizable.
BIBLE_SOURCE = ROOT / "assets" / "bible" / "rv1909.json"
if not BIBLE_SOURCE.is_file():
    raise SystemExit("No se generó assets/bible/rv1909.json")
bible_raw = BIBLE_SOURCE.read_bytes()
try:
    bible_payload = json.loads(bible_raw)
except (UnicodeDecodeError, json.JSONDecodeError) as error:
    raise SystemExit(f"La Biblia RV1909 no contiene JSON válido: {error}") from error
bible_books = bible_payload.get("books") if isinstance(bible_payload, dict) else None
if not isinstance(bible_books, list) or len(bible_books) != 66:
    raise SystemExit("La Biblia RV1909 debe contener exactamente 66 libros")
# Publicar el corpus exegético como contenido independiente actualizable.
EXEGESIS_SOURCE = ROOT / "assets" / "exegesis" / "passage_commentaries.json"
if not EXEGESIS_SOURCE.is_file():
    raise SystemExit("Falta el corpus exegético assets/exegesis/passage_commentaries.json")
exegesis_raw = EXEGESIS_SOURCE.read_bytes()
try:
    exegesis_payload = json.loads(exegesis_raw)
except (UnicodeDecodeError, json.JSONDecodeError) as error:
    raise SystemExit(f"El corpus exegético no contiene JSON válido: {error}") from error
commentaries = exegesis_payload.get("commentaries") if isinstance(exegesis_payload, dict) else None
if not isinstance(commentaries, dict) or not commentaries:
    raise SystemExit("El corpus exegético debe contener comentarios identificados por referencia")
for reference, commentary in commentaries.items():
    if not str(reference).strip() or not isinstance(commentary, dict):
        raise SystemExit(f"Entrada exegética inválida: {reference!r}")
    sections = commentary.get("sections")
    if not isinstance(sections, list) or len(sections) < 9:
        raise SystemExit(f"La referencia {reference!r} debe contener al menos nueve secciones exegéticas")
    if not isinstance(commentary.get("bibliography"), list) or not commentary["bibliography"]:
        raise SystemExit(f"La referencia {reference!r} no contiene bibliografía")
exegesis_target = OUTPUT / "exegesis" / "passage_commentaries.json"
exegesis_target.parent.mkdir(parents=True, exist_ok=True)
exegesis_target.write_bytes(exegesis_raw)
add_file("exegesis/passage_commentaries.json", exegesis_raw,
         "exegesis_passage_commentaries", "exegesis",
         "Análisis exegético y contextual",
         f"{len(commentaries)} comentarios bíblicos documentados")

# El corpus principal supera el tamaño práctico de algunas operaciones Git.
# Los lotes nuevos se publican como addenda pequeños y se fusionan al cargarlos.
EXEGESIS_ADDENDUM_SOURCE = ROOT / "assets" / "exegesis" / "study_068_addendum.json"
if EXEGESIS_ADDENDUM_SOURCE.is_file():
    addendum_raw = EXEGESIS_ADDENDUM_SOURCE.read_bytes()
    try:
        addendum_payload = json.loads(addendum_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum exegético no contiene JSON válido: {error}") from error
    addendum = addendum_payload.get("commentaries") if isinstance(addendum_payload, dict) else None
    if not isinstance(addendum, dict) or not addendum:
        raise SystemExit("El addendum exegético debe contener comentarios")
    for reference, commentary in addendum.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum sin bibliografía: {reference!r}")
    addendum_target = OUTPUT / "exegesis" / "study_068_addendum.json"
    addendum_target.parent.mkdir(parents=True, exist_ok=True)
    addendum_target.write_bytes(addendum_raw)
    add_file("exegesis/study_068_addendum.json", addendum_raw,
             "exegesis_study_068_addendum", "exegesis",
             "Comentarios complementarios del Estudio 68",
             f"{len(addendum)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_069_SOURCE = ROOT / "assets" / "exegesis" / "study_069_addendum.json"
if EXEGESIS_STUDY_069_SOURCE.is_file():
    study_069_raw = EXEGESIS_STUDY_069_SOURCE.read_bytes()
    try:
        study_069_payload = json.loads(study_069_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 69 no contiene JSON válido: {error}") from error
    study_069 = study_069_payload.get("commentaries") if isinstance(study_069_payload, dict) else None
    if not isinstance(study_069, dict) or not study_069:
        raise SystemExit("El addendum del Estudio 69 debe contener comentarios")
    for reference, commentary in study_069.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 69 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 69 sin bibliografía: {reference!r}")
    study_069_target = OUTPUT / "exegesis" / "study_069_addendum.json"
    study_069_target.parent.mkdir(parents=True, exist_ok=True)
    study_069_target.write_bytes(study_069_raw)
    add_file("exegesis/study_069_addendum.json", study_069_raw,
             "exegesis_study_069_addendum", "exegesis",
             "Comentarios complementarios del Estudio 69",
             f"{len(study_069)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_070_SOURCE = ROOT / "assets" / "exegesis" / "study_070_addendum.json"
if EXEGESIS_STUDY_070_SOURCE.is_file():
    study_070_raw = EXEGESIS_STUDY_070_SOURCE.read_bytes()
    try:
        study_070_payload = json.loads(study_070_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 70 no contiene JSON válido: {error}") from error
    study_070 = study_070_payload.get("commentaries") if isinstance(study_070_payload, dict) else None
    if not isinstance(study_070, dict) or not study_070:
        raise SystemExit("El addendum del Estudio 70 debe contener comentarios")
    for reference, commentary in study_070.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 70 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 70 sin bibliografía: {reference!r}")
    study_070_target = OUTPUT / "exegesis" / "study_070_addendum.json"
    study_070_target.parent.mkdir(parents=True, exist_ok=True)
    study_070_target.write_bytes(study_070_raw)
    add_file("exegesis/study_070_addendum.json", study_070_raw,
             "exegesis_study_070_addendum", "exegesis",
             "Comentarios complementarios del Estudio 70",
             f"{len(study_070)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_072_SOURCE = ROOT / "assets" / "exegesis" / "study_072_addendum.json"
if EXEGESIS_STUDY_072_SOURCE.is_file():
    study_072_raw = EXEGESIS_STUDY_072_SOURCE.read_bytes()
    try:
        study_072_payload = json.loads(study_072_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 72 no contiene JSON válido: {error}") from error
    study_072 = study_072_payload.get("commentaries") if isinstance(study_072_payload, dict) else None
    if not isinstance(study_072, dict) or not study_072:
        raise SystemExit("El addendum del Estudio 72 debe contener comentarios")
    for reference, commentary in study_072.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 72 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 72 sin bibliografía: {reference!r}")
    study_072_target = OUTPUT / "exegesis" / "study_072_addendum.json"
    study_072_target.parent.mkdir(parents=True, exist_ok=True)
    study_072_target.write_bytes(study_072_raw)
    add_file("exegesis/study_072_addendum.json", study_072_raw,
             "exegesis_study_072_addendum", "exegesis",
             "Comentarios complementarios del Estudio 72",
             f"{len(study_072)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_073_SOURCE = ROOT / "assets" / "exegesis" / "study_073_addendum.json"
if EXEGESIS_STUDY_073_SOURCE.is_file():
    study_073_raw = EXEGESIS_STUDY_073_SOURCE.read_bytes()
    try:
        study_073_payload = json.loads(study_073_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 73 no contiene JSON válido: {error}") from error
    study_073 = study_073_payload.get("commentaries") if isinstance(study_073_payload, dict) else None
    if not isinstance(study_073, dict) or not study_073:
        raise SystemExit("El addendum del Estudio 73 debe contener comentarios")
    for reference, commentary in study_073.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 73 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 73 sin bibliografía: {reference!r}")
    study_073_target = OUTPUT / "exegesis" / "study_073_addendum.json"
    study_073_target.parent.mkdir(parents=True, exist_ok=True)
    study_073_target.write_bytes(study_073_raw)
    add_file("exegesis/study_073_addendum.json", study_073_raw,
             "exegesis_study_073_addendum", "exegesis",
             "Comentarios complementarios del Estudio 73",
             f"{len(study_073)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_074_SOURCE = ROOT / "assets" / "exegesis" / "study_074_addendum.json"
if EXEGESIS_STUDY_074_SOURCE.is_file():
    study_074_raw = EXEGESIS_STUDY_074_SOURCE.read_bytes()
    try:
        study_074_payload = json.loads(study_074_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 74 no contiene JSON válido: {error}") from error
    study_074 = study_074_payload.get("commentaries") if isinstance(study_074_payload, dict) else None
    if not isinstance(study_074, dict) or not study_074:
        raise SystemExit("El addendum del Estudio 74 debe contener comentarios")
    for reference, commentary in study_074.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 74 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 74 sin bibliografía: {reference!r}")
    study_074_target = OUTPUT / "exegesis" / "study_074_addendum.json"
    study_074_target.parent.mkdir(parents=True, exist_ok=True)
    study_074_target.write_bytes(study_074_raw)
    add_file("exegesis/study_074_addendum.json", study_074_raw,
             "exegesis_study_074_addendum", "exegesis",
             "Comentarios complementarios del Estudio 74",
             f"{len(study_074)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_075_SOURCE = ROOT / "assets" / "exegesis" / "study_075_addendum.json"
if EXEGESIS_STUDY_075_SOURCE.is_file():
    study_075_raw = EXEGESIS_STUDY_075_SOURCE.read_bytes()
    try:
        study_075_payload = json.loads(study_075_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 75 no contiene JSON válido: {error}") from error
    study_075 = study_075_payload.get("commentaries") if isinstance(study_075_payload, dict) else None
    if not isinstance(study_075, dict) or not study_075:
        raise SystemExit("El addendum del Estudio 75 debe contener comentarios")
    for reference, commentary in study_075.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 75 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 75 sin bibliografía: {reference!r}")
    study_075_target = OUTPUT / "exegesis" / "study_075_addendum.json"
    study_075_target.parent.mkdir(parents=True, exist_ok=True)
    study_075_target.write_bytes(study_075_raw)
    add_file("exegesis/study_075_addendum.json", study_075_raw,
             "exegesis_study_075_addendum", "exegesis",
             "Comentarios complementarios del Estudio 75",
             f"{len(study_075)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_076_SOURCE = ROOT / "assets" / "exegesis" / "study_076_addendum.json"
if EXEGESIS_STUDY_076_SOURCE.is_file():
    study_076_raw = EXEGESIS_STUDY_076_SOURCE.read_bytes()
    try:
        study_076_payload = json.loads(study_076_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 76 no contiene JSON válido: {error}") from error
    study_076 = study_076_payload.get("commentaries") if isinstance(study_076_payload, dict) else None
    if not isinstance(study_076, dict) or not study_076:
        raise SystemExit("El addendum del Estudio 76 debe contener comentarios")
    for reference, commentary in study_076.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 76 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 76 sin bibliografía: {reference!r}")
    study_076_target = OUTPUT / "exegesis" / "study_076_addendum.json"
    study_076_target.parent.mkdir(parents=True, exist_ok=True)
    study_076_target.write_bytes(study_076_raw)
    add_file("exegesis/study_076_addendum.json", study_076_raw,
             "exegesis_study_076_addendum", "exegesis",
             "Comentarios complementarios del Estudio 76",
             f"{len(study_076)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_077_SOURCE = ROOT / "assets" / "exegesis" / "study_077_addendum.json"
if EXEGESIS_STUDY_077_SOURCE.is_file():
    study_077_raw = EXEGESIS_STUDY_077_SOURCE.read_bytes()
    try:
        study_077_payload = json.loads(study_077_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 77 no contiene JSON válido: {error}") from error
    study_077 = study_077_payload.get("commentaries") if isinstance(study_077_payload, dict) else None
    if not isinstance(study_077, dict) or not study_077:
        raise SystemExit("El addendum del Estudio 77 debe contener comentarios")
    for reference, commentary in study_077.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 77 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 77 sin bibliografía: {reference!r}")
    study_077_target = OUTPUT / "exegesis" / "study_077_addendum.json"
    study_077_target.parent.mkdir(parents=True, exist_ok=True)
    study_077_target.write_bytes(study_077_raw)
    add_file("exegesis/study_077_addendum.json", study_077_raw,
             "exegesis_study_077_addendum", "exegesis",
             "Comentarios complementarios del Estudio 77",
             f"{len(study_077)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_078_SOURCE = ROOT / "assets" / "exegesis" / "study_078_addendum.json"
if EXEGESIS_STUDY_078_SOURCE.is_file():
    study_078_raw = EXEGESIS_STUDY_078_SOURCE.read_bytes()
    try:
        study_078_payload = json.loads(study_078_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 78 no contiene JSON válido: {error}") from error
    study_078 = study_078_payload.get("commentaries") if isinstance(study_078_payload, dict) else None
    if not isinstance(study_078, dict) or not study_078:
        raise SystemExit("El addendum del Estudio 78 debe contener comentarios")
    for reference, commentary in study_078.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 78 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 78 sin bibliografía: {reference!r}")
    study_078_target = OUTPUT / "exegesis" / "study_078_addendum.json"
    study_078_target.parent.mkdir(parents=True, exist_ok=True)
    study_078_target.write_bytes(study_078_raw)
    add_file("exegesis/study_078_addendum.json", study_078_raw,
             "exegesis_study_078_addendum", "exegesis",
             "Comentarios complementarios del Estudio 78",
             f"{len(study_078)} comentarios exegéticos adicionales")

EXEGESIS_QUALITY_REPAIRS_SOURCE = ROOT / "assets" / "exegesis" / "corpus_quality_repairs.json"
if EXEGESIS_QUALITY_REPAIRS_SOURCE.is_file():
    quality_repairs_raw = EXEGESIS_QUALITY_REPAIRS_SOURCE.read_bytes()
    try:
        quality_repairs_payload = json.loads(quality_repairs_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El archivo de reparaciones exegéticas no contiene JSON válido: {error}") from error
    quality_repairs = quality_repairs_payload.get("commentaries") if isinstance(quality_repairs_payload, dict) else None
    if not isinstance(quality_repairs, dict) or not quality_repairs:
        raise SystemExit("El archivo de reparaciones exegéticas debe contener comentarios")
    for reference, commentary in quality_repairs.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Reparación exegética incompleta: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Reparación exegética sin bibliografía: {reference!r}")
    quality_repairs_target = OUTPUT / "exegesis" / "corpus_quality_repairs.json"
    quality_repairs_target.parent.mkdir(parents=True, exist_ok=True)
    quality_repairs_target.write_bytes(quality_repairs_raw)
    add_file("exegesis/corpus_quality_repairs.json", quality_repairs_raw,
             "exegesis_corpus_quality_repairs", "exegesis",
             "Correcciones de calidad del corpus exegético",
             f"{len(quality_repairs)} comentarios exegéticos corregidos")

EXEGESIS_STUDY_079_SOURCE = ROOT / "assets" / "exegesis" / "study_079_addendum.json"
if EXEGESIS_STUDY_079_SOURCE.is_file():
    study_079_raw = EXEGESIS_STUDY_079_SOURCE.read_bytes()
    try:
        study_079_payload = json.loads(study_079_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 79 no contiene JSON válido: {error}") from error
    study_079 = study_079_payload.get("commentaries") if isinstance(study_079_payload, dict) else None
    if not isinstance(study_079, dict) or not study_079:
        raise SystemExit("El addendum del Estudio 79 debe contener comentarios")
    for reference, commentary in study_079.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 79 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 79 sin bibliografía: {reference!r}")
    study_079_target = OUTPUT / "exegesis" / "study_079_addendum.json"
    study_079_target.parent.mkdir(parents=True, exist_ok=True)
    study_079_target.write_bytes(study_079_raw)
    add_file("exegesis/study_079_addendum.json", study_079_raw,
             "exegesis_study_079_addendum", "exegesis",
             "Comentarios complementarios del Estudio 79",
             f"{len(study_079)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_080_SOURCE = ROOT / "assets" / "exegesis" / "study_080_addendum.json"
if EXEGESIS_STUDY_080_SOURCE.is_file():
    study_080_raw = EXEGESIS_STUDY_080_SOURCE.read_bytes()
    try:
        study_080_payload = json.loads(study_080_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 80 no contiene JSON válido: {error}") from error
    study_080 = study_080_payload.get("commentaries") if isinstance(study_080_payload, dict) else None
    if not isinstance(study_080, dict) or not study_080:
        raise SystemExit("El addendum del Estudio 80 debe contener comentarios")
    for reference, commentary in study_080.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 80 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 80 sin bibliografía: {reference!r}")
    study_080_target = OUTPUT / "exegesis" / "study_080_addendum.json"
    study_080_target.parent.mkdir(parents=True, exist_ok=True)
    study_080_target.write_bytes(study_080_raw)
    add_file("exegesis/study_080_addendum.json", study_080_raw,
             "exegesis_study_080_addendum", "exegesis",
             "Comentarios complementarios del Estudio 80",
             f"{len(study_080)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_081_SOURCE = ROOT / "assets" / "exegesis" / "study_081_addendum.json"
if EXEGESIS_STUDY_081_SOURCE.is_file():
    study_081_raw = EXEGESIS_STUDY_081_SOURCE.read_bytes()
    try:
        study_081_payload = json.loads(study_081_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 81 no contiene JSON válido: {error}") from error
    study_081 = study_081_payload.get("commentaries") if isinstance(study_081_payload, dict) else None
    if not isinstance(study_081, dict) or not study_081:
        raise SystemExit("El addendum del Estudio 81 debe contener comentarios")
    for reference, commentary in study_081.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 81 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 81 sin bibliografía: {reference!r}")
    study_081_target = OUTPUT / "exegesis" / "study_081_addendum.json"
    study_081_target.parent.mkdir(parents=True, exist_ok=True)
    study_081_target.write_bytes(study_081_raw)
    add_file("exegesis/study_081_addendum.json", study_081_raw,
             "exegesis_study_081_addendum", "exegesis",
             "Comentarios complementarios del Estudio 81",
             f"{len(study_081)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_082_SOURCE = ROOT / "assets" / "exegesis" / "study_082_addendum.json"
if EXEGESIS_STUDY_082_SOURCE.is_file():
    study_082_raw = EXEGESIS_STUDY_082_SOURCE.read_bytes()
    try:
        study_082_payload = json.loads(study_082_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 82 no contiene JSON válido: {error}") from error
    study_082 = study_082_payload.get("commentaries") if isinstance(study_082_payload, dict) else None
    if not isinstance(study_082, dict) or not study_082:
        raise SystemExit("El addendum del Estudio 82 debe contener comentarios")
    for reference, commentary in study_082.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 82 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 82 sin bibliografía: {reference!r}")
    study_082_target = OUTPUT / "exegesis" / "study_082_addendum.json"
    study_082_target.parent.mkdir(parents=True, exist_ok=True)
    study_082_target.write_bytes(study_082_raw)
    add_file("exegesis/study_082_addendum.json", study_082_raw,
             "exegesis_study_082_addendum", "exegesis",
             "Comentarios complementarios del Estudio 82",
             f"{len(study_082)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_083_SOURCE = ROOT / "assets" / "exegesis" / "study_083_addendum.json"
if EXEGESIS_STUDY_083_SOURCE.is_file():
    study_083_raw = EXEGESIS_STUDY_083_SOURCE.read_bytes()
    try:
        study_083_payload = json.loads(study_083_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 83 no contiene JSON válido: {error}") from error
    study_083 = study_083_payload.get("commentaries") if isinstance(study_083_payload, dict) else None
    if not isinstance(study_083, dict) or not study_083:
        raise SystemExit("El addendum del Estudio 83 debe contener comentarios")
    for reference, commentary in study_083.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 83 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 83 sin bibliografía: {reference!r}")
    study_083_target = OUTPUT / "exegesis" / "study_083_addendum.json"
    study_083_target.parent.mkdir(parents=True, exist_ok=True)
    study_083_target.write_bytes(study_083_raw)
    add_file("exegesis/study_083_addendum.json", study_083_raw,
             "exegesis_study_083_addendum", "exegesis",
             "Comentarios complementarios del Estudio 83",
             f"{len(study_083)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_084_SOURCE = ROOT / "assets" / "exegesis" / "study_084_addendum.json"
if EXEGESIS_STUDY_084_SOURCE.is_file():
    study_084_raw = EXEGESIS_STUDY_084_SOURCE.read_bytes()
    try:
        study_084_payload = json.loads(study_084_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 84 no contiene JSON válido: {error}") from error
    study_084 = study_084_payload.get("commentaries") if isinstance(study_084_payload, dict) else None
    if not isinstance(study_084, dict) or not study_084:
        raise SystemExit("El addendum del Estudio 84 debe contener comentarios")
    for reference, commentary in study_084.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 84 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 84 sin bibliografía: {reference!r}")
    study_084_target = OUTPUT / "exegesis" / "study_084_addendum.json"
    study_084_target.parent.mkdir(parents=True, exist_ok=True)
    study_084_target.write_bytes(study_084_raw)
    add_file("exegesis/study_084_addendum.json", study_084_raw,
             "exegesis_study_084_addendum", "exegesis",
             "Comentarios complementarios del Estudio 84",
             f"{len(study_084)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_085_SOURCE = ROOT / "assets" / "exegesis" / "study_085_addendum.json"
if EXEGESIS_STUDY_085_SOURCE.is_file():
    study_085_raw = EXEGESIS_STUDY_085_SOURCE.read_bytes()
    try:
        study_085_payload = json.loads(study_085_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 85 no contiene JSON válido: {error}") from error
    study_085 = study_085_payload.get("commentaries") if isinstance(study_085_payload, dict) else None
    if not isinstance(study_085, dict) or not study_085:
        raise SystemExit("El addendum del Estudio 85 debe contener comentarios")
    for reference, commentary in study_085.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 85 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 85 sin bibliografía: {reference!r}")
    study_085_target = OUTPUT / "exegesis" / "study_085_addendum.json"
    study_085_target.parent.mkdir(parents=True, exist_ok=True)
    study_085_target.write_bytes(study_085_raw)
    add_file("exegesis/study_085_addendum.json", study_085_raw,
             "exegesis_study_085_addendum", "exegesis",
             "Comentarios complementarios del Estudio 85",
             f"{len(study_085)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_086_SOURCE = ROOT / "assets" / "exegesis" / "study_086_addendum.json"
if EXEGESIS_STUDY_086_SOURCE.is_file():
    study_086_raw = EXEGESIS_STUDY_086_SOURCE.read_bytes()
    try:
        study_086_payload = json.loads(study_086_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 86 no contiene JSON válido: {error}") from error
    study_086 = study_086_payload.get("commentaries") if isinstance(study_086_payload, dict) else None
    if not isinstance(study_086, dict) or not study_086:
        raise SystemExit("El addendum del Estudio 86 debe contener comentarios")
    for reference, commentary in study_086.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 86 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 86 sin bibliografía: {reference!r}")
    study_086_target = OUTPUT / "exegesis" / "study_086_addendum.json"
    study_086_target.parent.mkdir(parents=True, exist_ok=True)
    study_086_target.write_bytes(study_086_raw)
    add_file("exegesis/study_086_addendum.json", study_086_raw,
             "exegesis_study_086_addendum", "exegesis",
             "Comentarios complementarios del Estudio 86",
             f"{len(study_086)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_087_SOURCE = ROOT / "assets" / "exegesis" / "study_087_addendum.json"
if EXEGESIS_STUDY_087_SOURCE.is_file():
    study_087_raw = EXEGESIS_STUDY_087_SOURCE.read_bytes()
    try:
        study_087_payload = json.loads(study_087_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 87 no contiene JSON válido: {error}") from error
    study_087 = study_087_payload.get("commentaries") if isinstance(study_087_payload, dict) else None
    if not isinstance(study_087, dict) or not study_087:
        raise SystemExit("El addendum del Estudio 87 debe contener comentarios")
    for reference, commentary in study_087.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 87 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 87 sin bibliografía: {reference!r}")
    study_087_target = OUTPUT / "exegesis" / "study_087_addendum.json"
    study_087_target.parent.mkdir(parents=True, exist_ok=True)
    study_087_target.write_bytes(study_087_raw)
    add_file("exegesis/study_087_addendum.json", study_087_raw,
             "exegesis_study_087_addendum", "exegesis",
             "Comentarios complementarios del Estudio 87",
             f"{len(study_087)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_088_SOURCE = ROOT / "assets" / "exegesis" / "study_088_addendum.json"
if EXEGESIS_STUDY_088_SOURCE.is_file():
    study_088_raw = EXEGESIS_STUDY_088_SOURCE.read_bytes()
    try:
        study_088_payload = json.loads(study_088_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 88 no contiene JSON válido: {error}") from error
    study_088 = study_088_payload.get("commentaries") if isinstance(study_088_payload, dict) else None
    if not isinstance(study_088, dict) or not study_088:
        raise SystemExit("El addendum del Estudio 88 debe contener comentarios")
    for reference, commentary in study_088.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 88 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 88 sin bibliografía: {reference!r}")
    study_088_target = OUTPUT / "exegesis" / "study_088_addendum.json"
    study_088_target.parent.mkdir(parents=True, exist_ok=True)
    study_088_target.write_bytes(study_088_raw)
    add_file("exegesis/study_088_addendum.json", study_088_raw,
             "exegesis_study_088_addendum", "exegesis",
             "Comentarios complementarios del Estudio 88",
             f"{len(study_088)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_089_SOURCE = ROOT / "assets" / "exegesis" / "study_089_addendum.json"
if EXEGESIS_STUDY_089_SOURCE.is_file():
    study_089_raw = EXEGESIS_STUDY_089_SOURCE.read_bytes()
    try:
        study_089_payload = json.loads(study_089_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 89 no contiene JSON válido: {error}") from error
    study_089 = study_089_payload.get("commentaries") if isinstance(study_089_payload, dict) else None
    if not isinstance(study_089, dict) or not study_089:
        raise SystemExit("El addendum del Estudio 89 debe contener comentarios")
    for reference, commentary in study_089.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 89 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 89 sin bibliografía: {reference!r}")
    study_089_target = OUTPUT / "exegesis" / "study_089_addendum.json"
    study_089_target.parent.mkdir(parents=True, exist_ok=True)
    study_089_target.write_bytes(study_089_raw)
    add_file("exegesis/study_089_addendum.json", study_089_raw,
             "exegesis_study_089_addendum", "exegesis",
             "Comentarios complementarios del Estudio 89",
             f"{len(study_089)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_090_SOURCE = ROOT / "assets" / "exegesis" / "study_090_addendum.json"
if EXEGESIS_STUDY_090_SOURCE.is_file():
    study_090_raw = EXEGESIS_STUDY_090_SOURCE.read_bytes()
    try:
        study_090_payload = json.loads(study_090_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 90 no contiene JSON válido: {error}") from error
    study_090 = study_090_payload.get("commentaries") if isinstance(study_090_payload, dict) else None
    if not isinstance(study_090, dict) or not study_090:
        raise SystemExit("El addendum del Estudio 90 debe contener comentarios")
    for reference, commentary in study_090.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 90 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 90 sin bibliografía: {reference!r}")
    study_090_target = OUTPUT / "exegesis" / "study_090_addendum.json"
    study_090_target.parent.mkdir(parents=True, exist_ok=True)
    study_090_target.write_bytes(study_090_raw)
    add_file("exegesis/study_090_addendum.json", study_090_raw,
             "exegesis_study_090_addendum", "exegesis",
             "Comentarios complementarios del Estudio 90",
             f"{len(study_090)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_091_SOURCE = ROOT / "assets" / "exegesis" / "study_091_addendum.json"
if EXEGESIS_STUDY_091_SOURCE.is_file():
    study_091_raw = EXEGESIS_STUDY_091_SOURCE.read_bytes()
    try:
        study_091_payload = json.loads(study_091_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 91 no contiene JSON válido: {error}") from error
    study_091 = study_091_payload.get("commentaries") if isinstance(study_091_payload, dict) else None
    if not isinstance(study_091, dict) or not study_091:
        raise SystemExit("El addendum del Estudio 91 debe contener comentarios")
    for reference, commentary in study_091.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 91 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 91 sin bibliografía: {reference!r}")
    study_091_target = OUTPUT / "exegesis" / "study_091_addendum.json"
    study_091_target.parent.mkdir(parents=True, exist_ok=True)
    study_091_target.write_bytes(study_091_raw)
    add_file("exegesis/study_091_addendum.json", study_091_raw,
             "exegesis_study_091_addendum", "exegesis",
             "Comentarios complementarios del Estudio 91",
             f"{len(study_091)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_093_SOURCE = ROOT / "assets" / "exegesis" / "study_093_addendum.json"
if EXEGESIS_STUDY_093_SOURCE.is_file():
    study_093_raw = EXEGESIS_STUDY_093_SOURCE.read_bytes()
    try:
        study_093_payload = json.loads(study_093_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 93 no contiene JSON válido: {error}") from error
    study_093 = study_093_payload.get("commentaries") if isinstance(study_093_payload, dict) else None
    if not isinstance(study_093, dict) or not study_093:
        raise SystemExit("El addendum del Estudio 93 debe contener comentarios")
    for reference, commentary in study_093.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 93 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 93 sin bibliografía: {reference!r}")
    study_093_target = OUTPUT / "exegesis" / "study_093_addendum.json"
    study_093_target.parent.mkdir(parents=True, exist_ok=True)
    study_093_target.write_bytes(study_093_raw)
    add_file("exegesis/study_093_addendum.json", study_093_raw,
             "exegesis_study_093_addendum", "exegesis",
             "Comentarios complementarios del Estudio 93",
             f"{len(study_093)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_094_SOURCE = ROOT / "assets" / "exegesis" / "study_094_addendum.json"
if EXEGESIS_STUDY_094_SOURCE.is_file():
    study_094_raw = EXEGESIS_STUDY_094_SOURCE.read_bytes()
    try:
        study_094_payload = json.loads(study_094_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 94 no contiene JSON válido: {error}") from error
    study_094 = study_094_payload.get("commentaries") if isinstance(study_094_payload, dict) else None
    if not isinstance(study_094, dict) or not study_094:
        raise SystemExit("El addendum del Estudio 94 debe contener comentarios")
    for reference, commentary in study_094.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 94 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 94 sin bibliografía: {reference!r}")
    study_094_target = OUTPUT / "exegesis" / "study_094_addendum.json"
    study_094_target.parent.mkdir(parents=True, exist_ok=True)
    study_094_target.write_bytes(study_094_raw)
    add_file("exegesis/study_094_addendum.json", study_094_raw,
             "exegesis_study_094_addendum", "exegesis",
             "Comentarios complementarios del Estudio 94",
             f"{len(study_094)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_095_SOURCE = ROOT / "assets" / "exegesis" / "study_095_addendum.json"
if EXEGESIS_STUDY_095_SOURCE.is_file():
    study_095_raw = EXEGESIS_STUDY_095_SOURCE.read_bytes()
    try:
        study_095_payload = json.loads(study_095_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 95 no contiene JSON válido: {error}") from error
    study_095 = study_095_payload.get("commentaries") if isinstance(study_095_payload, dict) else None
    if not isinstance(study_095, dict) or not study_095:
        raise SystemExit("El addendum del Estudio 95 debe contener comentarios")
    for reference, commentary in study_095.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 95 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 95 sin bibliografía: {reference!r}")
    study_095_target = OUTPUT / "exegesis" / "study_095_addendum.json"
    study_095_target.parent.mkdir(parents=True, exist_ok=True)
    study_095_target.write_bytes(study_095_raw)
    add_file("exegesis/study_095_addendum.json", study_095_raw,
             "exegesis_study_095_addendum", "exegesis",
             "Comentarios complementarios del Estudio 95",
             f"{len(study_095)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_096_SOURCE = ROOT / "assets" / "exegesis" / "study_096_addendum.json"
if EXEGESIS_STUDY_096_SOURCE.is_file():
    study_096_raw = EXEGESIS_STUDY_096_SOURCE.read_bytes()
    try:
        study_096_payload = json.loads(study_096_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 96 no contiene JSON válido: {error}") from error
    study_096 = study_096_payload.get("commentaries") if isinstance(study_096_payload, dict) else None
    if not isinstance(study_096, dict) or not study_096:
        raise SystemExit("El addendum del Estudio 96 debe contener comentarios")
    for reference, commentary in study_096.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 96 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 96 sin bibliografía: {reference!r}")
    study_096_target = OUTPUT / "exegesis" / "study_096_addendum.json"
    study_096_target.parent.mkdir(parents=True, exist_ok=True)
    study_096_target.write_bytes(study_096_raw)
    add_file("exegesis/study_096_addendum.json", study_096_raw,
             "exegesis_study_096_addendum", "exegesis",
             "Comentarios complementarios del Estudio 96",
             f"{len(study_096)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_100_SOURCE = ROOT / "assets" / "exegesis" / "study_100_addendum.json"
if EXEGESIS_STUDY_100_SOURCE.is_file():
    study_100_raw = EXEGESIS_STUDY_100_SOURCE.read_bytes()
    try:
        study_100_payload = json.loads(study_100_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 100 no contiene JSON válido: {error}") from error
    study_100 = study_100_payload.get("commentaries") if isinstance(study_100_payload, dict) else None
    if not isinstance(study_100, dict) or not study_100:
        raise SystemExit("El addendum del Estudio 100 debe contener comentarios")
    for reference, commentary in study_100.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) < 9:
            raise SystemExit(f"Addendum del Estudio 100 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 100 sin bibliografía: {reference!r}")
    study_100_target = OUTPUT / "exegesis" / "study_100_addendum.json"
    study_100_target.parent.mkdir(parents=True, exist_ok=True)
    study_100_target.write_bytes(study_100_raw)
    add_file("exegesis/study_100_addendum.json", study_100_raw,
             "exegesis_study_100_addendum", "exegesis",
             "Comentarios complementarios del Estudio 100",
             f"{len(study_100)} comentarios exegéticos adicionales")


EXEGESIS_STUDY_101_SOURCE = ROOT / "assets" / "exegesis" / "study_101_addendum.json"
if EXEGESIS_STUDY_101_SOURCE.is_file():
    study_101_raw = EXEGESIS_STUDY_101_SOURCE.read_bytes()
    try:
        study_101_payload = json.loads(study_101_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 101 no contiene JSON válido: {error}") from error
    study_101 = study_101_payload.get("commentaries") if isinstance(study_101_payload, dict) else None
    if not isinstance(study_101, dict) or not study_101:
        raise SystemExit("El addendum del Estudio 101 debe contener comentarios")
    for reference, commentary in study_101.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) != 9:
            raise SystemExit(f"Addendum del Estudio 101 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 101 sin bibliografía: {reference!r}")
    study_101_target = OUTPUT / "exegesis" / "study_101_addendum.json"
    study_101_target.parent.mkdir(parents=True, exist_ok=True)
    study_101_target.write_bytes(study_101_raw)
    add_file("exegesis/study_101_addendum.json", study_101_raw,
             "exegesis_study_101_addendum", "exegesis",
             "Comentarios complementarios del Estudio 101",
             f"{len(study_101)} comentarios exegéticos adicionales")

EXEGESIS_STUDY_104_SOURCE = ROOT / "assets" / "exegesis" / "study_104_addendum.json"
if EXEGESIS_STUDY_104_SOURCE.is_file():
    study_104_raw = EXEGESIS_STUDY_104_SOURCE.read_bytes()
    try:
        study_104_payload = json.loads(study_104_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El addendum del Estudio 104 no contiene JSON válido: {error}") from error
    study_104 = study_104_payload.get("commentaries") if isinstance(study_104_payload, dict) else None
    if not isinstance(study_104, dict) or not study_104:
        raise SystemExit("El addendum del Estudio 104 debe contener comentarios")
    for reference, commentary in study_104.items():
        if not isinstance(commentary, dict) or len(commentary.get("sections", [])) != 9:
            raise SystemExit(f"Addendum del Estudio 104 incompleto: {reference!r}")
        if not commentary.get("bibliography"):
            raise SystemExit(f"Addendum del Estudio 104 sin bibliografía: {reference!r}")
    study_104_target = OUTPUT / "exegesis" / "study_104_addendum.json"
    study_104_target.parent.mkdir(parents=True, exist_ok=True)
    study_104_target.write_bytes(study_104_raw)
    add_file("exegesis/study_104_addendum.json", study_104_raw,
             "exegesis_study_104_addendum", "exegesis",
             "Comentarios complementarios del Estudio 104",
             f"{len(study_104)} comentarios exegéticos adicionales")

bible_target = OUTPUT / "biblia" / "rv1909.json"
bible_target.parent.mkdir(parents=True, exist_ok=True)
bible_target.write_bytes(bible_raw)
add_file(
    "biblia/rv1909.json",
    bible_raw,
    "bible_rv1909",
    "biblia",
    "Limpieza de texto bíblico RV1909",
    "Texto bíblico sin códigos Strong ni etiquetas técnicas",
)


# La configuración de donaciones se publica como contenido remoto independiente.
DONATIONS_SOURCE = ROOT / "assets" / "content" / "donations.json"
if not DONATIONS_SOURCE.is_file():
    raise SystemExit("Falta la configuración assets/content/donations.json")
donations_raw = DONATIONS_SOURCE.read_bytes()
try:
    donations_payload = json.loads(donations_raw)
except (UnicodeDecodeError, json.JSONDecodeError) as error:
    raise SystemExit(f"La configuración de donaciones no contiene JSON válido: {error}") from error
required_donation_fields = [
    "schemaVersion", "lafiseEnabled", "lafiseUrl", "remittanceEnabled",
    "whatsappNumber", "whatsappMessage", "remittanceSteps",
]
if (not isinstance(donations_payload, dict)
        or donations_payload.get("schemaVersion") != 1
        or any(field not in donations_payload for field in required_donation_fields)
        or not isinstance(donations_payload.get("remittanceSteps"), list)
        or not donations_payload.get("remittanceSteps")):
    raise SystemExit("La configuración de donaciones tiene una estructura incompleta")
if donations_payload.get("lafiseEnabled") and not str(donations_payload.get("lafiseUrl", "")).startswith("https://"):
    raise SystemExit("El enlace LAFISE debe utilizar HTTPS")
if donations_payload.get("remittanceEnabled") and not str(donations_payload.get("whatsappNumber", "")).isdigit():
    raise SystemExit("El número de WhatsApp debe contener solo dígitos internacionales")
add_file(
    "config/donations.json",
    donations_raw,
    "donations_configuration",
    "configuracion",
    "Configuración de donaciones",
    "Métodos, enlaces e instrucciones de contribución",
)


manifest = {
    "schemaVersion": 2,
    "contentVersion": hashlib.sha256(
        json.dumps(files, sort_keys=True, ensure_ascii=False).encode("utf-8")
    ).hexdigest(),
    "files": files,
}
(OUTPUT / "manifest.json").write_text(
    json.dumps(manifest, ensure_ascii=False, indent=2) + "\n",
    encoding="utf-8",
)
print(
    f"Catálogo validado: {len(entries)} documentos de Defensa, "
    f"{study_count} estudios, {quiz_count} evaluaciones y {len(terms)} términos."
)
