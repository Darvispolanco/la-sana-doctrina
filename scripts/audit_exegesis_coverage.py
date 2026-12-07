#!/usr/bin/env python3
"""Reporta la cobertura del corpus exegético frente a las citas de Estudios y Defensa.

No genera comentarios automáticamente. Identifica pasajes que requieren revisión
editorial y permite que el campo scope cubra referencias dentro del rango declarado,
incluidos rangos que atraviesan más de un capítulo.
"""
from __future__ import annotations

import argparse
import json
import re
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "scripts"))
import validate_bible_references as bible_refs  # noqa: E402

STUDIES = ROOT / "lib" / "study_data.dart"
DEFENSE = ROOT / "assets" / "defensa_doctrinal"
CORPUS = ROOT / "assets" / "exegesis" / "passage_commentaries.json"


def split_reference(book: str, location: str, chain: str, names: dict[str, str]) -> list[str]:
    canonical = names.get(bible_refs.norm(book))
    if not canonical:
        return []
    book_key = bible_refs.norm(canonical)
    found: list[str] = []
    current_chapter: int | None = None

    def add(part: str, inherited_chapter: int | None = None) -> None:
        nonlocal current_chapter
        part = part.strip().replace("–", "-")
        if not part:
            return
        if ":" in part:
            chapter_text, detail = part.split(":", 1)
            if chapter_text.isdigit():
                current_chapter = int(chapter_text)
                for item in detail.split(","):
                    item = item.strip()
                    if item:
                        found.append(f"{book_key} {current_chapter}:{re.sub(r'\s+', '', item)}")
                return
        if inherited_chapter is not None and re.fullmatch(r"\d+(?:\s*-\s*\d+)?", part):
            current_chapter = inherited_chapter
            found.append(f"{book_key} {inherited_chapter}:{re.sub(r'\s+', '', part)}")
        else:
            found.append(f"{book_key} {re.sub(r'\s+', '', part)}")

    add(location)
    for segment in (chain or "").split(";"):
        segment = segment.strip()
        if segment:
            add(segment, current_chapter)
    return found


def parse_reference(
    reference: str,
    chapters_by_book: dict[str, dict[int, set[int]]],
) -> tuple[str, tuple[int, int], tuple[int, int]] | None:
    """Convierte una referencia en límites comparables, incluso entre capítulos."""
    normalized = bible_refs.norm(reference).replace("–", "-")
    match = re.fullmatch(
        r"(.+?) (\d+)(?::(\d+)(?:-(?:(\d+):)?(\d+))?)?",
        normalized,
    )
    if not match:
        return None
    book = match.group(1)
    chapter = int(match.group(2))
    if book not in chapters_by_book or chapter not in chapters_by_book[book]:
        return None
    if match.group(3) is None:
        start = (chapter, 1)
        end = (chapter, max(chapters_by_book[book][chapter]))
    else:
        first_verse = int(match.group(3))
        end_chapter = int(match.group(4) or chapter)
        last_verse = int(match.group(5) or first_verse)
        if end_chapter not in chapters_by_book[book]:
            return None
        start = (chapter, first_verse)
        end = (end_chapter, last_verse)
    if start > end:
        return None
    return book, start, end


def covered(
    reference: str,
    corpus_scopes: list[tuple[str, tuple[int, int], tuple[int, int]]],
    chapters_by_book: dict[str, dict[int, set[int]]],
) -> bool:
    requested = parse_reference(reference, chapters_by_book)
    if requested is None:
        return False
    book, start, end = requested
    return any(
        scope_book == book and scope_start <= start and scope_end >= end
        for scope_book, scope_start, scope_end in corpus_scopes
    )

def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--fail-on-missing", action="store_true",
                        help="devuelve código 1 si quedan citas sin comentario curado")
    parser.add_argument("--json", action="store_true",
                        help="imprime el inventario en JSON")
    args = parser.parse_args()

    books, names = bible_refs.load_bible()
    pattern = bible_refs.build_pattern(names)
    corpus_data = json.loads(CORPUS.read_text(encoding="utf-8"))
    chapters_by_book = {
        bible_refs.norm(book): chapters for book, chapters in books.items()
    }
    corpus_scopes: list[tuple[str, tuple[int, int], tuple[int, int]]] = []
    for key, commentary in corpus_data.get("commentaries", {}).items():
        references = [key]
        scope_text = commentary.get("scope") if isinstance(commentary, dict) else None
        if isinstance(scope_text, str):
            scope_match = pattern.search(scope_text)
            if scope_match:
                references.extend(split_reference(
                    scope_match.group("book"),
                    scope_match.group("location"),
                    scope_match.group("chain"),
                    names,
                ))
        for reference in references:
            parsed_scope = parse_reference(reference, chapters_by_book)
            if parsed_scope is not None and parsed_scope not in corpus_scopes:
                corpus_scopes.append(parsed_scope)

    sources: list[tuple[str, str]] = []
    if STUDIES.is_file():
        sources.append((str(STUDIES.relative_to(ROOT)), STUDIES.read_text(encoding="utf-8")))
    index = DEFENSE / "indice.json"
    if index.is_file():
        for entry in json.loads(index.read_text(encoding="utf-8")):
            path = DEFENSE / entry["file"]
            if path.is_file():
                sources.append((str(path.relative_to(ROOT)), path.read_text(encoding="utf-8")))

    occurrences = 0
    locations: dict[str, set[str]] = defaultdict(set)
    frequency: dict[str, int] = defaultdict(int)
    for source, content in sources:
        for match in pattern.finditer(content):
            occurrences += 1
            for reference in split_reference(
                match.group("book"), match.group("location"),
                match.group("chain"), names
            ):
                locations[reference].add(source)
                frequency[reference] += 1

    missing = {
        reference: sorted(paths)
        for reference, paths in locations.items()
        if not covered(reference, corpus_scopes, chapters_by_book)
    }
    report = {
        "source_files": len(sources),
        "citation_occurrences": occurrences,
        "unique_passages": len(locations),
        "curated_commentaries": len(corpus_data.get("commentaries", {})),
        "covered_passages": len(locations) - len(missing),
        "missing_passages": len(missing),
        "missing": [
            {
                "reference": reference,
                "occurrences": frequency[reference],
                "source_count": len(paths),
                "sources": paths[:8],
            }
            for reference, paths in sorted(
                missing.items(), key=lambda item: (-frequency[item[0]], item[0])
            )
        ],
    }
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print(f"Archivos examinados: {report['source_files']}")
        print(f"Coincidencias de citas: {occurrences}")
        print(f"Referencias únicas (formas normalizadas): {report['unique_passages']}")
        print(f"Comentarios curados: {report['curated_commentaries']}")
        print(f"Pasajes cubiertos: {report['covered_passages']}")
        print(f"Pasajes pendientes: {report['missing_passages']}")
        for item in report["missing"][:100]:
            print(
                f"PENDIENTE: {item['reference']} "
                f"({item['occurrences']} menciones; {item['source_count']} archivos)"
            )
        if report["missing_passages"] > 100:
            print(f"... y {report['missing_passages'] - 100} pasajes pendientes adicionales.")
    return 1 if args.fail_on_missing and missing else 0


if __name__ == "__main__":
    raise SystemExit(main())
