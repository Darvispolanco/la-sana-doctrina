"""Pruebas unitarias para el análisis de intervalos de cobertura exegética."""
from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
from audit_exegesis_coverage import (build_coverage_inventory, covered,
                                     parse_reference, split_reference)


CHAPTERS = {
    "efesios": {2: set(range(1, 23)), 4: set(range(1, 33))},
    "genesis": {1: set(range(1, 32)), 2: set(range(1, 26)), 3: set(range(1, 25))},
    "judas": {1: set(range(1, 26))},
    "filemon": {1: set(range(1, 26))},
    "2 corintios": {13: set(range(1, 14))},
    "salmos": {45: set(range(1, 18)), 82: set(range(1, 9))},
    "hechos": {19: set(range(1, 41))},
    "jonas": {1: set(range(1, 18)), 2: set(range(1, 11))},
    "job": {
        **{chapter: set(range(1, 15)) for chapter in range(1, 43)},
        38: set(range(1, 42)),
        39: set(range(1, 31)),
    },
    "numeros": {29: set(range(1, 41)), 30: set(range(1, 17))},
}


class ReferenceParsingTests(unittest.TestCase):
    def test_single_chapter_books_interpret_bare_number_as_verse(self) -> None:
        self.assertEqual(parse_reference("judas 3", CHAPTERS),
                         ("judas", (1, 3), (1, 3)))
        self.assertEqual(parse_reference("filemon 7-9", CHAPTERS),
                         ("filemon", (1, 7), (1, 9)))

    def test_singular_psalm_alias_resolves_to_canonical_book(self) -> None:
        self.assertEqual(parse_reference("salmo 82:6", CHAPTERS),
                         ("salmos", (82, 6), (82, 6)))

    def test_chapter_ranges_cover_whole_chapters(self) -> None:
        self.assertEqual(parse_reference("genesis 1-2", CHAPTERS),
                         ("genesis", (1, 1), (2, 25)))
        self.assertEqual(parse_reference("genesis 1", CHAPTERS),
                         ("genesis", (1, 1), (1, 31)))

    def test_verse_ranges_within_and_across_chapters(self) -> None:
        self.assertEqual(parse_reference("genesis 1:31-2:3", CHAPTERS),
                         ("genesis", (1, 31), (2, 3)))
        self.assertEqual(parse_reference("genesis 1:2-5", CHAPTERS),
                         ("genesis", (1, 2), (1, 5)))

    def test_invalid_chapters_verses_and_reversed_ranges_are_rejected(self) -> None:
        for reference in ("genesis 4", "genesis 1:32", "genesis 1:8-1:3",
                          "genesis 3:1-4:2", "judas 26", "judas 5-3"):
            with self.subTest(reference=reference):
                self.assertIsNone(parse_reference(reference, CHAPTERS))

    def test_known_rvr1960_to_rv1909_numbering_differences(self) -> None:
        self.assertEqual(parse_reference("2 corintios 13:14", CHAPTERS),
                         ("2 corintios", (13, 13), (13, 13)))
        self.assertEqual(parse_reference("2 corintios 13:13-14", CHAPTERS),
                         ("2 corintios", (13, 12), (13, 13)))
        self.assertEqual(parse_reference("jonas 1:17", CHAPTERS),
                         ("jonas", (2, 1), (2, 1)))
        self.assertEqual(parse_reference("job 38:39-41", CHAPTERS),
                         ("job", (39, 1), (39, 3)))
        self.assertEqual(parse_reference("numeros 29:40", CHAPTERS),
                         ("numeros", (30, 1), (30, 1)))

    def test_missing_intermediate_chapter_is_rejected(self) -> None:
        self.assertIsNone(parse_reference("efesios 2-4", CHAPTERS))

    def test_rv1909_acts_19_scope_rejects_verse_41(self) -> None:
        self.assertEqual(
            parse_reference("hechos 19:1-40", CHAPTERS),
            ("hechos", (19, 1), (19, 40)),
        )
        self.assertEqual(
            parse_reference("hechos 19:21-40", CHAPTERS),
            ("hechos", (19, 21), (19, 40)),
        )
        self.assertIsNone(parse_reference("hechos 19:1-41", CHAPTERS))
        self.assertIsNone(parse_reference("hechos 19:21-41", CHAPTERS))


class ReferenceExpansionTests(unittest.TestCase):
    def test_comma_separated_verse_ranges_are_split_without_loss(self) -> None:
        self.assertEqual(
            split_reference("Juan", "14:16-17,26,28-29", "",
                            {"juan": "Juan"}, CHAPTERS),
            ["juan 14:16-17", "juan 14:26", "juan 14:28-29"],
        )

    def test_chained_verse_ranges_keep_the_inherited_chapter(self) -> None:
        self.assertEqual(
            split_reference(
                "Juan", "14:16-17", "18-20", {"juan": "Juan"}, CHAPTERS,
            ),
            ["juan 14:16-17", "juan 14:18-20"],
        )

    def test_job_chapter_ranges_after_verse_references_are_not_false_verse_ranges(self) -> None:
        self.assertEqual(
            split_reference(
                "Job", "13:1-23", "29-31", {"job": "Job"}, CHAPTERS,
            ),
            ["job 13:1-23", "job 29-31"],
        )
        self.assertEqual(
            split_reference(
                "Job", "1:1-3", "2:11; 29-31", {"job": "Job"}, CHAPTERS,
            ),
            ["job 1:1-3", "job 2:11", "job 29-31"],
        )

    def test_chained_job_chapter_ranges_do_not_inherit_the_previous_chapter(self) -> None:
        self.assertEqual(
            split_reference(
                "Job", "1:1-5", "2:1-13; 3-31; 32-37; 38-42",
                {"job": "Job"}, CHAPTERS,
            ),
            [
                "job 1:1-5", "job 2:1-13", "job 3-31",
                "job 32-37", "job 38-42",
            ],
        )


class CoverageScopeTests(unittest.TestCase):
    def setUp(self) -> None:
        candidates = [
            parse_reference("efesios 4:1-6", CHAPTERS),
            parse_reference("efesios 2:1-10", CHAPTERS),
            parse_reference("genesis 1:1-2:3", CHAPTERS),
            parse_reference("judas 1-5", CHAPTERS),
        ]
        self.scopes = [scope for scope in candidates if scope is not None]

    def test_scope_covers_complete_reference(self) -> None:
        self.assertTrue(covered("efesios 4:1", self.scopes, CHAPTERS))
        self.assertTrue(covered("genesis 1:31", self.scopes, CHAPTERS))
        self.assertTrue(covered("genesis 2:1-3", self.scopes, CHAPTERS))
        self.assertTrue(covered("judas 3", self.scopes, CHAPTERS))

    def test_scope_does_not_cover_outside_or_partially_overlapping_range(self) -> None:
        self.assertFalse(covered("genesis 2:4", self.scopes, CHAPTERS))
        self.assertFalse(covered("efesios 4:1-7", self.scopes, CHAPTERS))
        self.assertFalse(covered("genesis 1:30-2:4", self.scopes, CHAPTERS))

    def test_adjacent_scopes_combine_only_when_the_union_is_complete(self) -> None:
        adjacent = [
            parse_reference("genesis 1:1-10", CHAPTERS),
            parse_reference("genesis 1:11-20", CHAPTERS),
        ]
        self.assertTrue(covered("genesis 1:1-20", adjacent, CHAPTERS))
        self.assertFalse(covered("genesis 1:1-21", adjacent, CHAPTERS))


class ScopeUnionCoverageTests(unittest.TestCase):
    def test_adjacent_comment_scopes_can_cover_one_full_reference(self) -> None:
        scopes = [
            parse_reference("genesis 1:1-10", CHAPTERS),
            parse_reference("genesis 1:11-31", CHAPTERS),
        ]
        self.assertTrue(covered("genesis 1:1-31", scopes, CHAPTERS))
        self.assertFalse(covered("genesis 1:1-2:3", scopes, CHAPTERS))

    def test_partial_scope_union_does_not_count_as_full_coverage(self) -> None:
        scopes = [parse_reference("genesis 1:1-20", CHAPTERS)]
        self.assertFalse(covered("genesis 1:1-25", scopes, CHAPTERS))


class DetailedInventoryTests(unittest.TestCase):
    def test_inventory_deduplicates_intervals_and_tracks_atomic_coverage(self) -> None:
        locations = {
            "genesis 1:1-2": {"studies.dart"},
            "genesis 1:1 - 2": {"defense.md"},
            "genesis 1:3": {"studies.dart"},
        }
        frequency = {
            "genesis 1:1-2": 2,
            "genesis 1:1 - 2": 3,
            "genesis 1:3": 1,
        }
        scopes = [parse_reference("genesis 1:1-2", CHAPTERS)]
        intervals, verses = build_coverage_inventory(
            locations, frequency, scopes, CHAPTERS,
        )

        self.assertEqual(len(intervals), 2)
        first = next(item for item in intervals if item["start"]["verse"] == 1
                     and item["end"]["verse"] == 2)
        last = next(item for item in intervals if item["start"]["verse"] == 3)
        self.assertEqual(first["occurrences"], 5)
        self.assertEqual(first["source_count"], 2)
        self.assertTrue(first["covered"])
        self.assertFalse(last["covered"])
        self.assertEqual(len(verses), 3)
        self.assertEqual(sum(item["covered"] for item in verses), 2)
        self.assertEqual(sum(not item["covered"] for item in verses), 1)
        self.assertEqual(verses[-1]["reference"], "genesis 1:3")


if __name__ == "__main__":
    unittest.main()
