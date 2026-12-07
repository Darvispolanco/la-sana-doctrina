#!/usr/bin/env python3
"""Descarga y empaqueta la RV1909 de dominio público como JSON offline."""
from __future__ import annotations

import json
import re
import urllib.request
import zipfile
from pathlib import Path
from tempfile import TemporaryDirectory

SOURCE_URL = "https://ebible.org/Scriptures/spaRV1909_usfm.zip"
OUTPUT = Path("assets/bible/rv1909.json")
BOOKS = [
    ("GEN", "Génesis"), ("EXO", "Éxodo"), ("LEV", "Levítico"), ("NUM", "Números"),
    ("DEU", "Deuteronomio"), ("JOS", "Josué"), ("JDG", "Jueces"), ("RUT", "Rut"),
    ("1SA", "1 Samuel"), ("2SA", "2 Samuel"), ("1KI", "1 Reyes"), ("2KI", "2 Reyes"),
    ("1CH", "1 Crónicas"), ("2CH", "2 Crónicas"), ("EZR", "Esdras"), ("NEH", "Nehemías"),
    ("EST", "Ester"), ("JOB", "Job"), ("PSA", "Salmos"), ("PRO", "Proverbios"),
    ("ECC", "Eclesiastés"), ("SNG", "Cantares"), ("ISA", "Isaías"), ("JER", "Jeremías"),
    ("LAM", "Lamentaciones"), ("EZK", "Ezequiel"), ("DAN", "Daniel"), ("HOS", "Oseas"),
    ("JOL", "Joel"), ("AMO", "Amós"), ("OBA", "Abdías"), ("JON", "Jonás"),
    ("MIC", "Miqueas"), ("NAM", "Nahúm"), ("HAB", "Habacuc"), ("ZEP", "Sofonías"),
    ("HAG", "Hageo"), ("ZEC", "Zacarías"), ("MAL", "Malaquías"),
    ("MAT", "Mateo"), ("MRK", "Marcos"), ("LUK", "Lucas"), ("JHN", "Juan"),
    ("ACT", "Hechos"), ("ROM", "Romanos"), ("1CO", "1 Corintios"), ("2CO", "2 Corintios"),
    ("GAL", "Gálatas"), ("EPH", "Efesios"), ("PHP", "Filipenses"), ("COL", "Colosenses"),
    ("1TH", "1 Tesalonicenses"), ("2TH", "2 Tesalonicenses"), ("1TI", "1 Timoteo"),
    ("2TI", "2 Timoteo"), ("TIT", "Tito"), ("PHM", "Filemón"), ("HEB", "Hebreos"),
    ("JAS", "Santiago"), ("1PE", "1 Pedro"), ("2PE", "2 Pedro"), ("1JN", "1 Juan"),
    ("2JN", "2 Juan"), ("3JN", "3 Juan"), ("JUD", "Judas"), ("REV", "Apocalipsis"),
]
KNOWN = {code: name for code, name in BOOKS}

def clean_usfm(value: str) -> str:
    # USFM Strong's markup: retain the visible word, discard lemma/Strong metadata.
    value = re.sub(r'\\w\s+([^|\\]+)\|[^\\]*\\w\*', r'\1', value)
    value = re.sub(r'(?i)\b[GH]\d{1,5}\b', "", value)
    value = re.sub(r'(?i)\b(?:strong|lemma|x-morph)="[^"]*"', "", value)
    value = re.sub(r"\\f\b.*?\\f\*", " ", value, flags=re.S)
    value = re.sub(r"\\x\b.*?\\x\*", " ", value, flags=re.S)
    value = re.sub(r"\\fig\b.*?\\fig\*", " ", value, flags=re.S)
    value = re.sub(r"\\[+a-zA-Z0-9-]+\*", "", value)
    value = re.sub(r"\\[+a-zA-Z0-9-]+(?:\s+)?", "", value)
    value = value.replace("~", " ").replace("//", " ")
    value = re.sub(r"\s+", " ", value)
    return value.strip()

def main() -> None:
    with TemporaryDirectory() as temp:
        archive = Path(temp) / "rv1909.zip"
        request = urllib.request.Request(SOURCE_URL, headers={"User-Agent": "LaSanaDoctrina/1.0"})
        with urllib.request.urlopen(request, timeout=60) as response, archive.open("wb") as out:
            out.write(response.read())
        books: dict[str, dict] = {}
        with zipfile.ZipFile(archive) as zf:
            for member in zf.namelist():
                if not member.lower().endswith((".usfm", ".sfm")):
                    continue
                raw = zf.read(member).decode("utf-8-sig", errors="replace")
                id_match = re.search(r"\\id\s+([A-Z0-9]{3})", raw)
                if not id_match:
                    continue
                code = id_match.group(1)
                if code not in KNOWN:
                    continue
                chapters: dict[int, dict[int, str]] = {}
                chapter_matches = list(re.finditer(r"\\c\s+(\d+)", raw))
                for ci, chapter_match in enumerate(chapter_matches):
                    chapter_no = int(chapter_match.group(1))
                    end = chapter_matches[ci + 1].start() if ci + 1 < len(chapter_matches) else len(raw)
                    section = raw[chapter_match.end():end]
                    verse_matches = list(re.finditer(r"\\v\s+(\d+)(?:-(\d+))?\s*", section))
                    verses: dict[int, dict[str, object]] = {}
                    for vi, verse_match in enumerate(verse_matches):
                        verse_no = int(verse_match.group(1))
                        verse_end = int(verse_match.group(2) or verse_no)
                        vend = verse_matches[vi + 1].start() if vi + 1 < len(verse_matches) else len(section)
                        text = clean_usfm(section[verse_match.end():vend])
                        if text:
                            verses[verse_no] = {
                                **({"endNumber": verse_end} if verse_end > verse_no else {}),
                                "text": text,
                            }
                    if verses:
                        chapters[chapter_no] = verses
                if chapters:
                    books[code] = {
                        "id": code,
                        "name": KNOWN[code],
                        "chapters": [
                            {"number": ch, "verses": [
                                {"number": vn, **({"endNumber": value["endNumber"]} if "endNumber" in value else {}), "text": value["text"]}
                                for vn, value in sorted(vs.items())
                            ]}
                            for ch, vs in sorted(chapters.items())
                        ],
                    }

    missing = [code for code, _ in BOOKS if code not in books]
    verse_count = sum(len(ch["verses"]) for book in books.values() for ch in book["chapters"])
    chapter_count = sum(len(book["chapters"]) for book in books.values())
    if missing or len(books) != 66 or chapter_count < 1180 or verse_count < 30000:
        raise SystemExit(
            f"RV1909 incompleta: {len(books)} libros, {chapter_count} capítulos, "
            f"{verse_count} versículos. Faltan: {missing}"
        )
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    payload = {
        "translation": "Reina-Valera 1909",
        "abbreviation": "RV1909",
        "license": "Dominio público / CC0 1.0",
        "source": SOURCE_URL,
        "books": [books[code] for code, _ in BOOKS],
    }
    OUTPUT.write_text(json.dumps(payload, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")
    print(f"RV1909 offline preparada: 66 libros, {chapter_count} capítulos, {verse_count} versículos.")

if __name__ == "__main__":
    main()
