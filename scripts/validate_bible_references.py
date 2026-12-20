#!/usr/bin/env python3
"""Audita referencias bíblicas del contenido contra la Biblia RV1909 integrada.

En CI se ejecuta con --strict antes de publicar una actualización Shorebird.
"""
from __future__ import annotations

import argparse
import json
import re
import unicodedata
from pathlib import Path
from typing import Any

ROOT = Path(__file__).resolve().parents[1]
BIBLE_PATH = ROOT / "assets/bible/rv1909.json"
CONTENT_ROOT = ROOT / "docs/content"
DEFENSE_ROOT = ROOT / "assets/defensa_doctrinal"
ALIASES = {
    "gn": "Génesis", "gen": "Génesis", "ex": "Éxodo", "lv": "Levítico",
    "nm": "Números", "num": "Números", "dt": "Deuteronomio", "jos": "Josué",
    "jue": "Jueces", "rt": "Rut", "1 s": "1 Samuel", "2 s": "2 Samuel",
    "1 r": "1 Reyes", "2 r": "2 Reyes", "1 cr": "1 Crónicas", "2 cr": "2 Crónicas",
    "neh": "Nehemías", "est": "Ester", "sal": "Salmos", "pr": "Proverbios",
    "prov": "Proverbios", "ec": "Eclesiastés", "cnt": "Cantares", "is": "Isaías",
    "jer": "Jeremías", "ez": "Ezequiel", "dn": "Daniel", "os": "Oseas", "jl": "Joel",
    "am": "Amós", "abd": "Abdías", "jon": "Jonás", "mi": "Miqueas", "nah": "Nahúm",
    "hab": "Habacuc", "sof": "Sofonías", "hag": "Hageo", "zac": "Zacarías",
    "mal": "Malaquías", "mt": "Mateo", "mr": "Marcos", "lc": "Lucas", "jn": "Juan",
    "hch": "Hechos", "ro": "Romanos", "1 co": "1 Corintios", "2 co": "2 Corintios",
    "ga": "Gálatas", "gá": "Gálatas", "ef": "Efesios", "fil": "Filipenses",
    "flp": "Filipenses", "col": "Colosenses", "1 ts": "1 Tesalonicenses",
    "2 ts": "2 Tesalonicenses", "1 ti": "1 Timoteo", "2 ti": "2 Timoteo",
    "tit": "Tito", "flm": "Filemón", "he": "Hebreos", "stg": "Santiago",
    "1 p": "1 Pedro", "2 p": "2 Pedro", "1 jn": "1 Juan", "2 jn": "2 Juan",
    "3 jn": "3 Juan", "1 juan": "1 Juan", "2 juan": "2 Juan",
    "3 juan": "3 Juan", "jud": "Judas", "ap": "Apocalipsis",
    "salmo": "Salmos", "salmos": "Salmos",
    "cantar de los cantares": "Cantares",
    "gé": "Génesis", "exo": "Éxodo", "lev": "Levítico",
    "deut": "Deuteronomio", "juec": "Jueces",
    "1 sam": "1 Samuel", "2 sam": "2 Samuel",
    "1 rey": "1 Reyes", "2 rey": "2 Reyes",
    "1 cro": "1 Crónicas", "2 cro": "2 Crónicas", "esd": "Esdras",
    "ne": "Nehemías", "ecl": "Eclesiastés", "can": "Cantares",
    "isa": "Isaías", "lam": "Lamentaciones", "eze": "Ezequiel",
    "dan": "Daniel", "ose": "Oseas", "amos": "Amós",
    "mique": "Miqueas", "so": "Sofonías",
    "mat": "Mateo", "mc": "Marcos", "mar": "Marcos", "luc": "Lucas",
    "jua": "Juan", "hech": "Hechos", "rom": "Romanos",
    "1 cor": "1 Corintios", "2 cor": "2 Corintios", "gal": "Gálatas",
    "efe": "Efesios", "fp": "Filipenses",
    "1 tes": "1 Tesalonicenses", "2 tes": "2 Tesalonicenses",
    "1 tim": "1 Timoteo", "2 tim": "2 Timoteo", "file": "Filemón",
    "heb": "Hebreos", "sant": "Santiago", "1 pe": "1 Pedro", "2 pe": "2 Pedro",
    "1 ju": "1 Juan", "2 ju": "2 Juan", "3 ju": "3 Juan", "apoc": "Apocalipsis",
}

def norm(value: str) -> str:
    value = unicodedata.normalize("NFD", value.casefold())
    value = "".join(ch for ch in value if unicodedata.category(ch) != "Mn")
    return re.sub(r"\s+", " ", value).strip()

def load_bible() -> tuple[dict[str, dict[int, set[int]]], dict[str, str]]:
    payload = json.loads(BIBLE_PATH.read_text(encoding="utf-8"))
    books: dict[str, dict[int, set[int]]] = {}
    names: dict[str, str] = {}
    for book in payload["books"]:
        canonical = book["name"]
        chapters = {
            int(chapter["number"]): {
                number
                for verse in chapter["verses"]
                for number in range(
                    int(verse["number"]),
                    int(verse.get("endNumber", verse["number"])) + 1,
                )
            }
            for chapter in book["chapters"]
        }
        books[canonical] = chapters
        names[norm(canonical)] = canonical
    for alias, canonical in ALIASES.items():
        names[norm(alias)] = canonical
    return books, names

def parse_range(value: str) -> tuple[int, int]:
    match = re.fullmatch(r"\s*(\d+)\s*(?:[-–]\s*(\d+))?\s*", value)
    if not match:
        raise ValueError(f"tramo no válido: {value}")
    first = int(match.group(1))
    last = int(match.group(2) or first)
    if last < first or last - first > 150:
        raise ValueError(f"rango invertido o excesivo: {value}")
    return first, last

def check_verses(chapters: dict[int, set[int]], chapter: int,
                 first: int, last: int) -> None:
    if chapter not in chapters:
        raise ValueError(f"no existe el capítulo {chapter}")
    missing = [number for number in range(first, last + 1)
               if number not in chapters[chapter]]
    if missing:
        raise ValueError(f"no existen los versículos {chapter}:{','.join(map(str, missing[:8]))}")

def validate_location(book_name: str, location: str,
                      books: dict[str, dict[int, set[int]]]) -> None:
    chapters = books[book_name]
    location = location.strip().replace("–", "-")
    if ":" not in location:
        first, last = parse_range(location)
        if len(chapters) == 1:
            check_verses(chapters, 1, first, last)
        else:
            missing = [number for number in range(first, last + 1)
                       if number not in chapters]
            if missing:
                raise ValueError(f"no existen los capítulos {','.join(map(str, missing[:8]))}")
        return

    chapter_text, detail = location.split(":", 1)
    chapter = int(chapter_text)
    cross = re.fullmatch(r"\s*(\d+)\s*-\s*(\d+)\s*:\s*(\d+)\s*", detail)
    if cross:
        first_verse, last_chapter, last_verse = map(int, cross.groups())
        if last_chapter < chapter or last_chapter > max(chapters):
            raise ValueError("rango entre capítulos no válido")
        if last_chapter == chapter:
            check_verses(chapters, chapter, first_verse, last_verse)
            return
        if chapter not in chapters or first_verse not in chapters[chapter]:
            raise ValueError(f"no existe el versículo inicial {chapter}:{first_verse}")
        check_verses(chapters, chapter, first_verse, max(chapters[chapter]))
        for current in range(chapter + 1, last_chapter):
            if current not in chapters:
                raise ValueError(f"no existe el capítulo {current}")
            check_verses(chapters, current, min(chapters[current]), max(chapters[current]))
        if last_chapter not in chapters or last_verse not in chapters[last_chapter]:
            raise ValueError(f"no existe el versículo final {last_chapter}:{last_verse}")
        check_verses(chapters, last_chapter, min(chapters[last_chapter]), last_verse)
        return

    for item in detail.split(","):
        first, last = parse_range(item)
        check_verses(chapters, chapter, first, last)

def map_rv1909_location(book_name: str, location: str) -> str:
    """Convierte referencias RVR1960 a la versificación de la RV1909."""
    location = location.strip().replace("–", "-")
    if book_name == "2 Corintios":
        match = re.fullmatch(r"13:(\d+)(?:-(\d+))?", location)
        if match:
            first = int(match.group(1))
            last = int(match.group(2) or first)
            # RVR1960 13:13-14 corresponde a RV1909 13:12-13.
            if first <= 14 and last >= 13:
                mapped_first = first - 1 if first >= 13 else first
                mapped_last = last - 1 if last >= 13 else last
                return (f"13:{mapped_first}" if mapped_first == mapped_last
                        else f"13:{mapped_first}-{mapped_last}")
    if book_name == "Jonás" and location == "1:17":
        return "2:1"
    if book_name == "Jonás":
        match = re.fullmatch(r"2:1(?:-(\d+))?", location)
        if match:
            last = int(match.group(1) or 1)
            return "2:2" if last == 1 else f"2:2-{last}"
    # En RV1909, Job 38:39-41 se numera como Job 39:1-3.
    if book_name == "Job":
        match = re.fullmatch(r"38:(\d+)(?:-(\d+))?", location)
        if match:
            first = int(match.group(1))
            last = int(match.group(2) or first)
            if last >= 39:
                if first >= 39:
                    start = first - 38
                    end = last - 38
                    return f"39:{start}" if start == end else f"39:{start}-{end}"
                return f"38:{first}-39:{last - 38}"
    # En RV1909, Números 29:40 corresponde a Números 30:1.
    if book_name == "Números":
        match = re.fullmatch(r"29:(\d+)(?:-(\d+))?", location)
        if match:
            first = int(match.group(1))
            last = int(match.group(2) or first)
            if last >= 40:
                if first >= 40:
                    return f"30:{first - 39}" if first == last else f"30:{first - 39}-{last - 39}"
                return f"29:{first}-30:{last - 39}"
    return location

def validate_reference(book_label: str, location: str, chain: str,
                       books: dict[str, dict[int, set[int]]],
                       names: dict[str, str]) -> None:
    canonical = names.get(norm(book_label))
    if canonical is None or canonical not in books:
        raise ValueError(f"libro no reconocido: {book_label}")
    chapters = books[canonical]
    location = map_rv1909_location(canonical, location)
    validate_location(canonical, location, books)
    current_chapter = int(location.split(":", 1)[0]) if ":" in location else None
    max_chapter = max(chapters)
    for segment in re.findall(r";\s*([^;]+)", chain or ""):
        segment = segment.strip()
        if not segment:
            raise ValueError("tramo vacío después de punto y coma")
        if not re.match(r"^\d", segment):
            continue
        segment = map_rv1909_location(canonical, segment)
        if ":" in segment:
            validate_location(canonical, segment, books)
            current_chapter = int(segment.split(":", 1)[0])
            continue
        first, last = parse_range(segment)
        chapter_candidate = (
            current_chapter is not None
            and first > current_chapter
            and last <= max_chapter
            and last - first <= 150
        )
        if chapter_candidate:
            try:
                validate_location(canonical, segment, books)
                current_chapter = last
                continue
            except ValueError:
                pass
        if current_chapter is not None:
            verse_candidate = f"{current_chapter}:{segment}"
            try:
                validate_location(canonical, verse_candidate, books)
                continue
            except ValueError:
                if chapter_candidate:
                    validate_location(canonical, segment, books)
                    current_chapter = last
                    continue
                raise
        validate_location(canonical, segment, books)
        current_chapter = last if last <= max_chapter else current_chapter

def collect_strings(value: Any):
    if isinstance(value, str):
        yield value
    elif isinstance(value, dict):
        for child in value.values():
            yield from collect_strings(child)
    elif isinstance(value, list):
        for child in value:
            yield from collect_strings(child)

def build_pattern(names: dict[str, str]) -> re.Pattern[str]:
    labels = sorted(set(names.keys()) | set(names.values()) | set(ALIASES.keys()),
                    key=len, reverse=True)
    book_expression = "|".join(re.escape(label).replace(r"\ ", r"\s+") for label in labels)
    verse_item = r"\d{1,3}(?:\s*[-–]\s*\d{1,3})?"
    location = (
        rf"(?:\d{{1,3}}:\d{{1,3}}(?:\s*[-–]\s*(?:\d{{1,3}}:)?\d{{1,3}})?"
        rf"(?:,\s*{verse_item})*|\d{{1,3}}(?:\s*[-–]\s*\d{{1,3}})?)"
    )
    chained = (
        rf"(?:\s*;\s*(?:\d{{1,3}}:)?\d{{1,3}}"
        rf"(?:\s*[-–]\s*(?:\d{{1,3}}:)?\d{{1,3}})?"
        rf"(?:,\s*{verse_item})*)*"
    )
    return re.compile(
        rf"(?<![A-Za-zÁÉÍÓÚÜÑ])(?<!\d\s)(?P<book>{book_expression})\s+"
        rf"(?P<location>{location})(?P<chain>{chained})(?![A-Za-z0-9])",
        re.IGNORECASE,
    )

def source_texts() -> list[tuple[str, str]]:
    items: list[tuple[str, str]] = []
    study_data_path = ROOT / "lib" / "study_data.dart"
    if study_data_path.is_file():
        items.append((str(study_data_path.relative_to(ROOT)),
                      study_data_path.read_text(encoding="utf-8")))
    for path in sorted(CONTENT_ROOT.rglob("*.json")):
        try:
            payload = json.loads(path.read_text(encoding="utf-8"))
        except (OSError, json.JSONDecodeError) as error:
            print(f"AVISO: no se pudo leer {path.relative_to(ROOT)}: {error}")
            continue
        items.extend((str(path.relative_to(ROOT)), text)
                     for text in collect_strings(payload))
    index_path = DEFENSE_ROOT / "indice.json"
    if index_path.exists():
        entries = json.loads(index_path.read_text(encoding="utf-8"))
        for entry in entries:
            path = DEFENSE_ROOT / entry["file"]
            if path.exists():
                items.append((str(path.relative_to(ROOT)),
                              path.read_text(encoding="utf-8")))
    return items

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--strict", action="store_true",
                        help="termina con error si encuentra citas inválidas")
    args = parser.parse_args()
    books, names = load_bible()
    pattern = build_pattern(names)
    scanned = 0
    invalid: list[str] = []
    for source, text in source_texts():
        for match in pattern.finditer(text):
            scanned += 1
            book = match.group("book")
            location = match.group("location")
            chain = match.group("chain")
            try:
                validate_reference(book, location, chain, books, names)
            except (ValueError, KeyError) as error:
                excerpt = match.group(0).strip()
                invalid.append(f"{source}: «{excerpt}» → {error}")
    print(f"Referencias bíblicas revisadas: {scanned}")
    print(f"Referencias no resueltas: {len(invalid)}")
    for item in invalid[:150]:
        print(f"ERROR: {item}")
    if len(invalid) > 150:
        print(f"... y {len(invalid) - 150} errores adicionales.")
    if args.strict and invalid:
        return 1
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
