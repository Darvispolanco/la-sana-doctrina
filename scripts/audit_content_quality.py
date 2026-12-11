#!/usr/bin/env python3
"""Auditoría reproducible de estructura y señales editoriales del contenido."""
from __future__ import annotations

import argparse
import json
import re
import unicodedata
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def norm(value: str) -> str:
    value = unicodedata.normalize("NFKD", value.lower())
    value = "".join(ch for ch in value if not unicodedata.combining(ch))
    return re.sub(r"[^a-z0-9]+", " ", value).strip()


def word_count(value: str) -> int:
    return len(re.findall(r"\\S+", value))


# Dart admite cadenas simples/dobles y formas triples de ambas.
DART_STRING = r'''(?:\x27\x27\x27(.*?)\x27\x27\x27|\x22\x22\x22(.*?)\x22\x22\x22|\x27((?:\\\\.|[^\x27\\\\])*)\x27|\x22((?:\\\\.|[^\x22\\\\])*)\x22)'''


def dart_string_value(match: re.Match[str]) -> str:
    return next((group for group in match.groups() if group is not None), "")


def audit_studies() -> dict:
    path = ROOT / "lib/study_data.dart"
    source = path.read_text(encoding="utf-8")
    starts = list(re.finditer(r"Study\(\s*number:\s*'([^']+)'", source))
    title_groups: dict[str, list[dict]] = defaultdict(list)
    short_sections = []
    section_count = 0
    missing_fields = []
    for index, match in enumerate(starts):
        block = source[match.start():starts[index + 1].start() if index + 1 < len(starts) else len(source)]
        study_id = match.group(1)
        title_match = re.search(r"title:\s*'([^']+)'", block)
        study_title = title_match.group(1) if title_match else ""
        if not study_title:
            missing_fields.append(study_id)
        for section_match in re.finditer(r"StudySection\(", block):
            section_count += 1
            end = block.find("StudySection(", section_match.end())
            section = block[section_match.start():end if end >= 0 else len(block)]
            title = re.search(r"title:\s*'([^']+)'", section)
            dart_string = r"(?:'''(.*?)'''|'((?:\\.|[^'\\])*)')"
            content = re.search(r"content:\s*" + dart_string, section, re.S)
            references = re.search(r"references:\s*" + dart_string, section, re.S)
            content_text = (content.group(1) if content and content.group(1) is not None
                            else content.group(2) if content else "")
            references_text = (references.group(1) if references and references.group(1) is not None
                               else references.group(2) if references else "")
            if not title or not content_text.strip() or not references_text.strip():
                missing_fields.append(f"{study_id}: sección incompleta")
                continue
            heading = dart_string_value(title).strip()
            title_groups[norm(re.sub(r"^\d+\.\s*", "", heading))].append(
                {"study": study_id, "study_title": study_title, "section": heading}
            )
            words = word_count(content_text)
            if words < 80:
                short_sections.append({"study": study_id, "title": heading, "words": words})
    repeated = [
        {"normalized_title": key, "occurrences": values}
        for key, values in sorted(title_groups.items())
        if key and len(values) > 1
    ]
    return {
        "study_count": len(starts),
        "section_count": section_count,
        "incomplete_sections": missing_fields,
        "short_sections_under_80_words": short_sections,
        "repeated_section_heading_groups": repeated,
    }


def audit_defense() -> dict:
    index_path = ROOT / "assets/defensa_doctrinal/indice.json"
    entries = json.loads(index_path.read_text(encoding="utf-8"))
    ids = [entry.get("id", "") for entry in entries]
    files = [entry.get("file", "") for entry in entries]
    missing_files = []
    numbering = []
    short_docs = []
    missing_bibliography = []
    historical_without_sources = []
    repeated_headings = []
    for entry in entries:
        doc_path = ROOT / "assets/defensa_doctrinal" / entry["file"]
        if not doc_path.is_file():
            missing_files.append(entry["file"])
            continue
        content = doc_path.read_text(encoding="utf-8")
        headings = re.findall(r"^##\s+(\d+)\.\s+(.+)$", content, re.M)
        numbers = [int(number) for number, _ in headings]
        if numbers != list(range(1, len(numbers) + 1)):
            numbering.append({
                "id": entry["id"], "file": entry["file"],
                "numbers": numbers,
            })
        if not re.search(
            r"^#{1,6}\s+.*(?:referencias|pasajes bíblicos|textos bíblicos|bibliografía|fuentes históricas)",
            content, re.I | re.M,
        ):
            missing_bibliography.append(entry["id"])
        if word_count(content) < 450:
            short_docs.append({"id": entry["id"], "words": word_count(content)})
        titles: dict[str, int] = defaultdict(int)
        for _, heading in headings:
            titles[norm(heading)] += 1
        repeated = [title for title, count in titles.items() if count > 1]
        if repeated:
            repeated_headings.append({"id": entry["id"], "titles": repeated})
        is_historical = bool(re.search(
            r"\b(historia|origen|siglo|reforma|movimiento|fundador|fundación|histórico)\b",
            content, re.I,
        ))
        has_external_source = bool(re.search(
            r"\b(19|20)\d{2}\b|https?://|doi\.org|ISBN|\*[^*]{3,}\*",
            content, re.I,
        ))
        if is_historical and not has_external_source:
            historical_without_sources.append(entry["id"])
    return {
        "document_count": len(entries),
        "duplicate_ids": len(ids) - len(set(ids)),
        "duplicate_files": len(files) - len(set(files)),
        "missing_files": missing_files,
        "heading_numbering_warnings": numbering,
        "missing_references_heading": missing_bibliography,
        "documents_under_450_words": short_docs,
        "repeated_headings_within_document": repeated_headings,
        "historical_documents_without_identifiable_external_source": historical_without_sources,
    }


def audit_dictionary() -> dict:
    data_path = ROOT / "lib/dictionary_data.dart"
    extra_path = ROOT / "lib/dictionary_extra.dart"
    source = data_path.read_text(encoding="utf-8")
    extra = extra_path.read_text(encoding="utf-8")
    base_terms = re.findall(r"DictionaryTerm\(\s*'([^']+)'", source)
    context_block = re.search(
        r"baseDictionaryContexts\s*=\s*\{(.*?)\n\};", extra, re.S
    )
    context_keys = re.findall(r'^\s*"([^"]+)"\s*:', context_block.group(1), re.M) if context_block else []
    normalized_contexts = {norm(value) for value in context_keys}
    missing_contexts = [term for term in base_terms if norm(term) not in normalized_contexts]
    return {
        "base_terms": len(base_terms),
        "base_contexts": len(context_keys),
        "base_terms_without_context": missing_contexts,
        "base_terms_duplicate_names": len(base_terms) - len({norm(x) for x in base_terms}),
    }


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--json", action="store_true")
    parser.add_argument("--strict", action="store_true")
    args = parser.parse_args()
    report = {
        "studies": audit_studies(),
        "defense": audit_defense(),
        "dictionary": audit_dictionary(),
        "evaluations": {
            "validation": "La validación de objetos QuizPack/QuizQuestion se ejecuta en test/quiz_integrity_test.dart.",
            "manual_review_required": [
                "veracidad de correctIndex frente al pasaje citado",
                "correspondencia entre explicación y respuesta",
                "calidad y plausibilidad de distractores",
                "ausencia de repetición conceptual entre cuestionarios",
            ],
        },
        "editorial_limitations": [
            "Los encabezados repetidos y los apartados breves son señales para revisión, no prueba automática de duplicación o error doctrinal.",
            "La presencia de un año o URL no certifica la calidad de una fuente; cada referencia debe verificarse editorialmente.",
            "La exactitud exegética, histórica y doctrinal requiere revisión humana con el texto bíblico y fuentes identificables.",
        ],
    }
    if args.json:
        print(json.dumps(report, ensure_ascii=False, indent=2))
    else:
        studies = report["studies"]
        defense = report["defense"]
        dictionary = report["dictionary"]
        print(f"Estudios: {studies['study_count']} | secciones: {studies['section_count']}")
        print(f"  Encabezados repetidos entre estudios: {len(studies['repeated_section_heading_groups'])}")
        print(f"  Secciones bajo 80 palabras: {len(studies['short_sections_under_80_words'])}")
        print(f"Defensa: {defense['document_count']} documentos")
        print(f"  Numeración irregular: {len(defense['heading_numbering_warnings'])}")
        print(f"  Sin encabezado de referencias: {len(defense['missing_references_heading'])}")
        print(f"  Documentos históricos sin fuente externa identificable: {len(defense['historical_documents_without_identifiable_external_source'])}")
        print(f"  Estudios con campos incompletos: {len(studies['incomplete_sections'])}")
        print(f"  Archivos de Defensa ausentes: {len(defense['missing_files'])}")
        print(f"  IDs duplicados: {defense['duplicate_ids']} | archivos duplicados: {defense['duplicate_files']}")
        print(f"  Términos base sin contexto: {len(dictionary['base_terms_without_context'])} | términos duplicados: {dictionary['base_terms_duplicate_names']}")
        print(f"Diccionario: {dictionary['base_terms']} términos base / {dictionary['base_contexts']} contextos")
    hard_errors = (
        report["studies"]["study_count"] != 150
        or report["studies"]["incomplete_sections"]
        or report["defense"]["document_count"] != 100
        or report["defense"]["duplicate_ids"] != 0
        or report["defense"]["duplicate_files"] != 0
        or report["defense"]["missing_files"]
        or report["dictionary"]["base_terms_without_context"]
        or report["dictionary"]["base_terms_duplicate_names"] != 0
    )
    return 1 if args.strict and hard_errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
