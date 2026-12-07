"""Pruebas unitarias para la cobertura por clave y alcance editorial."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from audit_exegesis_coverage import covered, parse_reference


CHAPTERS = {
    "efesios": {4: set(range(1, 33)), 2: set(range(1, 23))},
    "genesis": {1: set(range(1, 32)), 2: set(range(1, 26))},
}


class CoverageScopeTests(unittest.TestCase):
    def setUp(self) -> None:
        candidates = [
            parse_reference("efesios 4:1-6", CHAPTERS),
            parse_reference("efesios 2:1-10", CHAPTERS),
            parse_reference("genesis 1:1-2:3", CHAPTERS),
        ]
        self.scopes = [scope for scope in candidates if scope is not None]

    def test_editorial_scope_covers_earlier_verses(self) -> None:
        self.assertTrue(covered("efesios 4:1", self.scopes, CHAPTERS))
        self.assertTrue(covered("efesios 2:1", self.scopes, CHAPTERS))

    def test_scope_covers_complete_chapter_and_cross_chapter_range(self) -> None:
        self.assertTrue(covered("genesis 1", self.scopes, CHAPTERS))
        self.assertTrue(covered("genesis 1:2", self.scopes, CHAPTERS))
        self.assertTrue(covered("genesis 1:31", self.scopes, CHAPTERS))
        self.assertTrue(covered("genesis 2:1-3", self.scopes, CHAPTERS))

    def test_scope_does_not_cover_verses_outside_declared_range(self) -> None:
        self.assertFalse(covered("genesis 2:4", self.scopes, CHAPTERS))
        self.assertFalse(covered("efesios 4:7", self.scopes, CHAPTERS))

    def test_invalid_or_reversed_references_are_rejected(self) -> None:
        self.assertIsNone(parse_reference("genesis 3:1", CHAPTERS))
        self.assertIsNone(parse_reference("genesis 1:8-1:3", CHAPTERS))


if __name__ == "__main__":
    unittest.main()
