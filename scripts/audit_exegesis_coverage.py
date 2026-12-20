#!/usr/bin/env python3
"""Audita cobertura exegética usando intervalos bíblicos validados.

No genera comentarios automáticamente. La cobertura solo se considera completa
cuando un comentario curado cubre íntegramente la referencia citada.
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

Interval = tuple[str, tuple[int, int], tuple[int, int]]


def split_reference(book: str, location: str, chain: str,
                    names: dict[str, str],
                    chapters_by_book: dict[str, dict[int, set[int]]]) -> list[str]:
    """Expande la referencia detectada y sus tramos encadenados."""
    canonical = names.get(bible_refs.norm(book))
    if not canonical:
        return []
    book_key = bible_refs.norm(canonical)
    book_chapters = chapters_by_book.get(book_key, {})
    found: list[str] = []
    current_chapter: int | None = None

    def compact(value: str) -> str:
        return re.sub(r"\s+", "", value)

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
                    if item.strip():
                        found.append(f"{book_key} {current_chapter}:{compact(item)}")
                return
        if inherited_chapter is not None and re.fullmatch(r"\d+(?:\s*-\s*\d+)?", part):
            numbers = re.fullmatch(r"(\d+)(?:\s*-\s*(\d+))?", part)
            first = int(numbers.group(1))
            last = int(numbers.group(2) or first)
            # En cadenas como Job 1:1-5; 2:1-13; 3-31; 32-37; 38-42,
            # los tramos posteriores son rangos de capítulos, no versículos
            # del capítulo heredado. Exigimos que el final exceda el máximo
            # versicular del capítulo actual para evitar confundir Juan 14:18-20.
            chapter_candidate = (
                bool(book_chapters)
                and first > inherited_chapter
                and last > max(book_chapters.get(inherited_chapter, set()), default=0)
                and last <= max(book_chapters)
                and all(chapter in book_chapters
                        for chapter in range(first, last + 1))
            )
            if chapter_candidate:
                current_chapter = last
                found.append(f"{book_key} {compact(part)}")
            else:
                current_chapter = inherited_chapter
                found.append(f"{book_key} {inherited_chapter}:{compact(part)}")
        else:
            found.append(f"{book_key} {compact(part)}")

    add(location)
    for segment in (chain or "").split(";"):
        if segment.strip():
            add(segment, current_chapter)
    return found


def parse_reference(reference: str,
                    chapters_by_book: dict[str, dict[int, set[int]]],
                    apply_versification: bool = True) -> Interval | None:
    """Interpreta capítulos, versículos y rangos; rechaza límites inexistentes.

    En libros de un capítulo, una referencia sin dos puntos (p. ej. Judas 3)
    se interpreta como versículo. En los demás libros, Judas 3 sería capítulo
    solo si el libro tuviera más de un capítulo.
    """
    normalized = bible_refs.norm(reference).replace("–", "-")
    match = re.fullmatch(
        r"(.+?)\s+(\d+)(?:\s*-\s*(\d+))?(?::\s*(\d+)"
        r"(?:\s*-\s*(?:(\d+)\s*:\s*)?(\d+))?)?",
        normalized,
    )
    if not match:
        return None

    book = match.group(1)
    # Las claves del inventario bíblico usan nombres canónicos (p. ej. «salmos»),
    # mientras que comentarios heredados pueden usar alias («salmo»). Normalizamos
    # ambos al mismo identificador antes de validar la referencia.
    canonical_aliases = {
        bible_refs.norm(alias): bible_refs.norm(canonical)
        for alias, canonical in bible_refs.ALIASES.items()
    }
    book = canonical_aliases.get(book, book)
    if book not in chapters_by_book:
        return None
    chapters = chapters_by_book[book]
    first_number = int(match.group(2))
    # El archivo bíblico integrado usa RV1909; el contenido de la app cita RVR1960.
    # Aplicar las equivalencias conocidas antes de validar los límites.
    if book == "jonas" and normalized == "jonas 1:17-2:10":
        return parse_reference("jonas 2:1-10", chapters_by_book, False)

    if apply_versification and match.group(4) is not None:
        canonical_names = {
            "2 corintios": "2 Corintios",
            "jonas": "Jonás",
            "job": "Job",
            "numeros": "Números",
        }
        canonical = canonical_names.get(book)
        if canonical:
            first_verse_text = match.group(4)
            end_chapter_text = match.group(5)
            end_verse_text = match.group(6)
            location = f"{first_number}:{first_verse_text}"
            if end_verse_text is not None:
                location += f"-{end_chapter_text + ':' if end_chapter_text else ''}{end_verse_text}"
            mapped = bible_refs.map_rv1909_location(canonical, location)
            if mapped != location:
                return parse_reference(f"{book} {mapped}", chapters_by_book, False)
    bare_range_end = int(match.group(3)) if match.group(3) else None
    first_verse = int(match.group(4)) if match.group(4) else None
    explicit_end_chapter = int(match.group(5)) if match.group(5) else None
    explicit_end_verse = int(match.group(6)) if match.group(6) else None

    if first_verse is None:
        if len(chapters) == 1:
            chapter = next(iter(chapters))
            start_verse = first_number
            end_verse = bare_range_end if bare_range_end is not None else first_number
            if start_verse not in chapters[chapter] or end_verse not in chapters[chapter]:
                return None
            if end_verse < start_verse:
                return None
            if any(v not in chapters[chapter] for v in range(start_verse, end_verse + 1)):
                return None
            return book, (chapter, start_verse), (chapter, end_verse)

        first_chapter = first_number
        last_chapter = bare_range_end if bare_range_end is not None else first_chapter
        if first_chapter not in chapters or last_chapter not in chapters:
            return None
        if last_chapter < first_chapter:
            return None
        if any(chapter not in chapters for chapter in range(first_chapter, last_chapter + 1)):
            return None
        return (book, (first_chapter, min(chapters[first_chapter])),
                (last_chapter, max(chapters[last_chapter])))

    first_chapter = first_number
    last_chapter = explicit_end_chapter if explicit_end_chapter is not None else first_chapter
    last_verse = explicit_end_verse if explicit_end_verse is not None else first_verse
    if first_chapter not in chapters or last_chapter not in chapters:
        return None
    if last_chapter < first_chapter:
        return None
    if any(chapter not in chapters for chapter in range(first_chapter, last_chapter + 1)):
        return None
    if first_verse not in chapters[first_chapter] or last_verse not in chapters[last_chapter]:
        return None
    if last_chapter == first_chapter:
        if last_verse < first_verse:
            return None
        if any(v not in chapters[first_chapter] for v in range(first_verse, last_verse + 1)):
            return None
    else:
        if first_verse > max(chapters[first_chapter]) or last_verse < min(chapters[last_chapter]):
            return None
    return book, (first_chapter, first_verse), (last_chapter, last_verse)


def interval_scope_coverage(
    interval: Interval,
    corpus_scopes: list[Interval],
    chapters_by_book: dict[str, dict[int, set[int]]],
) -> tuple[int, int, bool]:
    """Cuenta versículos cubiertos por la unión de scopes y detecta cobertura individual."""
    book, start, end = interval
    chapters = chapters_by_book[book]
    total = 0
    covered_count = 0
    for chapter in range(start[0], end[0] + 1):
        low = start[1] if chapter == start[0] else min(chapters[chapter])
        high = end[1] if chapter == end[0] else max(chapters[chapter])
        for verse in chapters[chapter]:
            if low <= verse <= high:
                total += 1
                point = (chapter, verse)
                if any(scope_book == book and scope_start <= point <= scope_end
                       for scope_book, scope_start, scope_end in corpus_scopes):
                    covered_count += 1
    single_scope = any(
        scope_book == book and scope_start <= start and scope_end >= end
        for scope_book, scope_start, scope_end in corpus_scopes
    )
    return covered_count, total, single_scope


def covered(reference: str, corpus_scopes: list[Interval],
            chapters_by_book: dict[str, dict[int, set[int]]]) -> bool:
    requested = parse_reference(reference, chapters_by_book)
    if requested is None:
        return False
    covered_count, total, _ = interval_scope_coverage(
        requested, corpus_scopes, chapters_by_book,
    )
    return total > 0 and covered_count == total



def build_coverage_inventory(
    locations: dict[str, set[str]],
    frequency: dict[str, int],
    corpus_scopes: list[Interval],
    chapters_by_book: dict[str, dict[int, set[int]]],
) -> tuple[list[dict], list[dict]]:
    """Construye inventarios deduplicados de intervalos y versículos atómicos."""
    interval_forms: dict[Interval, list[str]] = defaultdict(list)
    interval_sources: dict[Interval, set[str]] = defaultdict(set)
    interval_occurrences: dict[Interval, int] = defaultdict(int)
    verse_sources: dict[tuple[str, int, int], set[str]] = defaultdict(set)

    for reference, paths in locations.items():
        interval = parse_reference(reference, chapters_by_book)
        if interval is None:
            continue
        interval_forms[interval].append(reference)
        interval_sources[interval].update(paths)
        interval_occurrences[interval] += frequency.get(reference, 0)
        book, start, end = interval
        chapters = chapters_by_book[book]
        for chapter in range(start[0], end[0] + 1):
            low = start[1] if chapter == start[0] else min(chapters[chapter])
            high = end[1] if chapter == end[0] else max(chapters[chapter])
            for verse in chapters[chapter]:
                if low <= verse <= high:
                    verse_sources[(book, chapter, verse)].update(paths)

    def interval_coverage(interval: Interval) -> tuple[int, int, bool]:
        return interval_scope_coverage(interval, corpus_scopes, chapters_by_book)

    def verse_covered(verse: tuple[str, int, int]) -> bool:
        book, chapter, number = verse
        point = (chapter, number)
        return any(scope_book == book and scope_start <= point <= scope_end
                   for scope_book, scope_start, scope_end in corpus_scopes)

    def verse_label(verse: tuple[str, int, int]) -> str:
        book, chapter, number = verse
        return f"{book} {chapter}:{number}"

    interval_inventory = []
    for interval in sorted(interval_forms):
        book, start, end = interval
        covered_count, total_count, single_scope = interval_coverage(interval)
        interval_inventory.append({
            "reference": f"{book} {start[0]}:{start[1]}-{end[0]}:{end[1]}",
            "book": book,
            "start": {"chapter": start[0], "verse": start[1]},
            "end": {"chapter": end[0], "verse": end[1]},
            "covered": total_count > 0 and covered_count == total_count,
            "covered_verses": covered_count,
            "total_verses": total_count,
            "single_scope_covered": single_scope,
            "coverage_ratio": covered_count / total_count if total_count else 0.0,
            "occurrences": interval_occurrences[interval],
            "source_count": len(interval_sources[interval]),
            "sources": sorted(interval_sources[interval]),
            "reference_forms": sorted(interval_forms[interval]),
        })

    atomic_verse_inventory = [
        {
            "reference": verse_label(verse),
            "covered": verse_covered(verse),
            "source_count": len(verse_sources[verse]),
            "sources": sorted(verse_sources[verse]),
        }
        for verse in sorted(verse_sources)
    ]
    return interval_inventory, atomic_verse_inventory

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
    addendum_path = ROOT / "assets" / "exegesis" / "study_068_addendum.json"
    for addendum_name in (
        "study_068_addendum.json",
        "study_069_addendum.json",
        "study_070_addendum.json",
        "study_072_addendum.json",
        "study_073_addendum.json",
        "study_074_addendum.json",
        "study_075_addendum.json",
        "study_076_addendum.json",
        "study_077_addendum.json",
        "study_078_addendum.json",
        "corpus_quality_repairs.json",
        "study_079_addendum.json",
        "study_080_addendum.json",
        "study_081_addendum.json",
        "study_082_addendum.json",
        "study_083_addendum.json",
        "study_084_addendum.json",
        "study_085_addendum.json",
        "study_086_addendum.json",
        "study_087_addendum.json",
        "study_088_addendum.json",
        "study_089_addendum.json",
        "study_090_addendum.json",
        "study_091_addendum.json",
        "study_093_addendum.json",
        "study_094_addendum.json",
        "study_095_addendum.json",
        "study_096_addendum.json",
        "study_100_addendum.json",
        "study_101_addendum.json",
        "study_104_addendum.json",
    ):
        addendum_path = ROOT / "assets" / "exegesis" / addendum_name
        if not addendum_path.is_file():
            continue
        addendum_data = json.loads(addendum_path.read_text(encoding="utf-8"))
        addendum_commentaries = addendum_data.get("commentaries", {})
        if not isinstance(addendum_commentaries, dict):
            raise SystemExit(
                f"El addendum {addendum_name} debe contener un objeto commentaries"
            )
        corpus_data.setdefault("commentaries", {}).update(addendum_commentaries)
    chapters_by_book = {bible_refs.norm(book): chapters for book, chapters in books.items()}

    corpus_scopes: list[Interval] = []
    invalid_corpus_scopes: list[dict[str, str]] = []
    for key, commentary in corpus_data.get("commentaries", {}).items():
        references = [key]
        if parse_reference(key, chapters_by_book) is None:
            invalid_corpus_scopes.append({
                "key": key, "field": "key", "reference": key,
            })
        scope_text = commentary.get("scope") if isinstance(commentary, dict) else None
        if isinstance(scope_text, str):
            scope_match = pattern.search(scope_text)
            if scope_match:
                scope_references = split_reference(
                    scope_match.group("book"), scope_match.group("location"),
                    scope_match.group("chain"), names, chapters_by_book)
                references.extend(scope_references)
                for scope_reference in scope_references:
                    if parse_reference(scope_reference, chapters_by_book) is None:
                        invalid_corpus_scopes.append({
                            "key": key, "field": "scope",
                            "reference": scope_reference,
                        })
        for reference in references:
            parsed = parse_reference(reference, chapters_by_book)
            if parsed is not None and parsed not in corpus_scopes:
                corpus_scopes.append(parsed)
    invalid_corpus_scopes = list({
        (item["key"], item["field"], item["reference"]): item
        for item in invalid_corpus_scopes
    }.values())

    sources: list[tuple[str, str]] = []
    if STUDIES.is_file():
        sources.append((str(STUDIES.relative_to(ROOT)), STUDIES.read_text(encoding="utf-8")))
    index = DEFENSE / "indice.json"
    if index.is_file():
        for entry in json.loads(index.read_text(encoding="utf-8")):
            path = DEFENSE / entry["file"]
            if path.is_file():
                sources.append((str(path.relative_to(ROOT)), path.read_text(encoding="utf-8")))

    # La cobertura debe incluir también las citas usadas en Evaluaciones y
    # Diccionario; limitar el inventario a Estudios y Defensa dejaba fuera
    # referencias que la interfaz permite abrir desde esos dos módulos.
    quiz_data = ROOT / "lib" / "quiz_data.dart"
    if quiz_data.is_file():
        sources.append((str(quiz_data.relative_to(ROOT)),
                        quiz_data.read_text(encoding="utf-8")))
    for path in sorted((ROOT / "lib").glob("dictionary*.dart")):
        sources.append((str(path.relative_to(ROOT)),
                        path.read_text(encoding="utf-8")))

    occurrences = 0
    locations: dict[str, set[str]] = defaultdict(set)
    frequency: dict[str, int] = defaultdict(int)
    invalid_extracted: dict[str, set[str]] = defaultdict(set)
    for source, content in sources:
        for match in pattern.finditer(content):
            occurrences += 1
            extracted = split_reference(match.group("book"), match.group("location"),
                                        match.group("chain"), names, chapters_by_book)
            for reference in extracted:
                if parse_reference(reference, chapters_by_book) is None:
                    invalid_extracted[reference].add(source)
                    continue
                locations[reference].add(source)
                frequency[reference] += 1

    missing = {reference: sorted(paths) for reference, paths in locations.items()
               if not covered(reference, corpus_scopes, chapters_by_book)}
    unique_intervals = {parse_reference(reference, chapters_by_book)
                        for reference in locations}
    interval_coverage = {
        interval: interval_scope_coverage(interval, corpus_scopes, chapters_by_book)
        for interval in unique_intervals if interval is not None
    }
    covered_intervals = {
        interval for interval, (covered_count, total_count, _) in interval_coverage.items()
        if total_count > 0 and covered_count == total_count
    }
    partially_covered_intervals = {
        interval for interval, (covered_count, total_count, _) in interval_coverage.items()
        if 0 < covered_count < total_count
    }
    single_scope_covered_intervals = {
        interval for interval, (_, _, single_scope) in interval_coverage.items()
        if single_scope
    }
    missing_intervals = {interval for interval in unique_intervals
                         if interval is not None and interval not in covered_intervals}
    atomic_verses: set[tuple[str, int, int]] = set()
    for interval in unique_intervals:
        if interval is None:
            continue
        book, start, end = interval
        chapters = chapters_by_book[book]
        for chapter in range(start[0], end[0] + 1):
            low = start[1] if chapter == start[0] else min(chapters[chapter])
            high = end[1] if chapter == end[0] else max(chapters[chapter])
            atomic_verses.update((book, chapter, verse)
                                 for verse in chapters[chapter]
                                 if low <= verse <= high)

    interval_inventory, atomic_verse_inventory = build_coverage_inventory(
        locations, frequency, corpus_scopes, chapters_by_book,
    )
    covered_atomic_verses = sum(item["covered"] for item in atomic_verse_inventory)
    report = {
        "source_files": len(sources),
        "citation_occurrences": occurrences,
        "unique_reference_forms": len(locations),
        "unique_verse_intervals": len(unique_intervals),
        "covered_unique_intervals": len(covered_intervals),
        "missing_unique_intervals": len(missing_intervals),
        "partially_covered_unique_intervals": len(partially_covered_intervals),
        "single_scope_covered_unique_intervals": len(single_scope_covered_intervals),
        "unique_atomic_verses": len(atomic_verses),
        "covered_atomic_verses": covered_atomic_verses,
        "missing_atomic_verses": len(atomic_verse_inventory) - covered_atomic_verses,
        "curated_commentaries": len(corpus_data.get("commentaries", {})),
        "covered_reference_forms": len(locations) - len(missing),
        "missing_reference_forms": len(missing),
        "invalid_extracted_reference_forms": len(invalid_extracted),
        "invalid_corpus_scope_count": len(invalid_corpus_scopes),
        "invalid_corpus_scopes": invalid_corpus_scopes,
        "invalid_extracted": [
            {"reference": ref, "sources": sorted(paths)}
            for ref, paths in sorted(invalid_extracted.items())
        ],
        "missing": [
            {"reference": reference, "occurrences": frequency[reference],
             "source_count": len(paths), "sources": paths}
            for reference, paths in sorted(
                missing.items(), key=lambda item: (-frequency[item[0]], item[0]))
        ],
        "interval_inventory": interval_inventory,
        "atomic_verse_inventory": atomic_verse_inventory,
    }
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        print(f"Archivos examinados: {report['source_files']}")
        print(f"Coincidencias de citas: {occurrences}")
        print(f"Formas de referencia únicas: {report['unique_reference_forms']}")
        print(f"Intervalos bíblicos únicos: {report['unique_verse_intervals']}")
        print(f"Versículos atómicos citados: {report['unique_atomic_verses']}")
        print(f"Comentarios curados: {report['curated_commentaries']}")
        print(f"Formas cubiertas: {report['covered_reference_forms']}")
        print(f"Formas pendientes: {report['missing_reference_forms']}")
        print(f"Formas extraídas inválidas: {report['invalid_extracted_reference_forms']}")
        print(f"Scopes del corpus inválidos: {report['invalid_corpus_scope_count']}")
        for item in report["invalid_corpus_scopes"][:100]:
            print(f"SCOPE INVÁLIDO: {item['key']} [{item['field']}] -> {item['reference']}")
        for item in report["missing"][:100]:
            print(f"PENDIENTE: {item['reference']} ({item['occurrences']} menciones; "
                  f"{item['source_count']} archivos)")
        if report["missing_reference_forms"] > 100:
            print(f"... y {report['missing_reference_forms'] - 100} formas pendientes adicionales.")
        print(f"Intervalos únicos cubiertos: {report['covered_unique_intervals']}")
        print(f"Intervalos únicos pendientes: {report['missing_unique_intervals']}")
        for item in report["invalid_extracted"][:100]:
            print(f"REFERENCIA INVÁLIDA: {item['reference']} "
                  f"({'; '.join(item['sources'])})")
    return 1 if args.fail_on_missing and (missing or invalid_extracted) else 0


if __name__ == "__main__":
    raise SystemExit(main())
