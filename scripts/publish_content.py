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

# Publicar los segmentos consolidados de exégesis como recursos independientes.
for segment_name, segment_title in [
    ("branch_unique_merged_01.json", "Exégesis complementaria, segmento 1"),
    ("branch_unique_merged_02.json", "Exégesis complementaria, segmento 2"),
    ("supplemental_commentaries.json", "Exégesis complementaria, estudios 54–104"),
]:
    segment_source = ROOT / "assets" / "exegesis" / segment_name
    if not segment_source.is_file():
        raise SystemExit(f"Falta el segmento exegético: {segment_name}")
    segment_raw = segment_source.read_bytes()
    try:
        segment_payload = json.loads(segment_raw)
    except (UnicodeDecodeError, json.JSONDecodeError) as error:
        raise SystemExit(f"El segmento {segment_name} no contiene JSON válido: {error}") from error
    segment_commentaries = (
        segment_payload.get("commentaries")
        if isinstance(segment_payload, dict) else None
    )
    if not isinstance(segment_commentaries, dict) or not segment_commentaries:
        raise SystemExit(f"El segmento {segment_name} no contiene comentarios")
    for reference, commentary in segment_commentaries.items():
        if (
            not str(reference).strip()
            or not isinstance(commentary, dict)
            or not isinstance(commentary.get("sections"), list)
            or len(commentary["sections"]) != 9
            or not isinstance(commentary.get("bibliography"), list)
            or not commentary["bibliography"]
            or not isinstance(commentary.get("biblicalReferences"), list)
            or not commentary["biblicalReferences"]
        ):
            raise SystemExit(f"Comentario exegético inválido en {segment_name}: {reference!r}")
    segment_target = OUTPUT / "exegesis" / segment_name
    segment_target.parent.mkdir(parents=True, exist_ok=True)
    segment_target.write_bytes(segment_raw)
    add_file(
        f"exegesis/{segment_name}",
        segment_raw,
        f"exegesis_{segment_name.removesuffix('.json')}",
        "exegesis",
        segment_title,
        f"{len(segment_commentaries)} comentarios exegéticos validados",
    )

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
