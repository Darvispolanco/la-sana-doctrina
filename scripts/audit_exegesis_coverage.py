#!/usr/bin/env python3
"""Reporta la cobertura del corpus exegético frente a las citas de Estudios y Defensa.

No genera comentarios automáticamente. Identifica pasajes que requieren revisión
editorial y permite que una entrada de alcance más amplio cubra una cita contenida
en el mismo capítulo.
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


def verse_span(reference: str) -> tuple[str, int, int, int] | None:
    match = re.fullmatch(r"(.+?) (\d+):(\d+)(?:-(\d+))?", reference)
    if not match:
        return None
    return (match.group(1), int(match.group(2)), int(match.group(3)),
            int(match.group(4) or match.group(3)))


def covered(reference: str, corpus_keys: set[str]) -> bool:
    normalized = bible_refs.norm(reference)
    if normalized in corpus_keys:
        return True
    requested = verse_span(normalized)
    if requested is None:
        return False
    book, chapter, first, last = requested
    for key in corpus_keys:
        scope = verse_span(key)
        if scope is None:
            continue
        scope_book, scope_chapter, scope_first, scope_last = scope
        if (book, chapter) == (scope_book, scope_chapter) and scope_first <= first and last <= scope_last:
            return True
    return False


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--fail-on-missing", action="store_true",
                        help="devuelve código 1 si quedan citas sin comentario curado")
    parser.add_argument("--json", action="store_true",
                        help="imprime el inventario en JSON")
    args = parser.parse_args()

    _, names = bible_refs.load_bible()
    pattern = bible_refs.build_pattern(names)
    corpus_data = json.loads(CORPUS.read_text(encoding="utf-8"))
    corpus_keys = {bible_refs.norm(key) for key in corpus_data.get("commentaries", {})}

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
        if not covered(reference, corpus_keys)
    }
    report = {
        "source_files": len(sources),
        "citation_occurrences": occurrences,
        "unique_passages": len(locations),
        "curated_commentaries": len(corpus_keys),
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
