"""Pruebas de lectura de literales Dart para la auditoría editorial."""
import re
import unittest

from scripts.audit_content_quality import DART_STRING, dart_string_value


class DartStringParserTests(unittest.TestCase):
    def parse(self, source: str) -> str:
        match = re.search(DART_STRING, source, re.S)
        self.assertIsNotNone(match)
        return dart_string_value(match)

    def test_single_quoted(self):
        self.assertEqual(self.parse("'texto simple'"), "texto simple")

    def test_double_quoted(self):
        self.assertEqual(self.parse('"texto doble"'), "texto doble")

    def test_triple_single_quoted(self):
        self.assertEqual(self.parse("'''primera\nsegunda'''"), "primera\nsegunda")

    def test_triple_double_quoted(self):
        self.assertEqual(self.parse('"""primera\nsegunda"""'), "primera\nsegunda")

    def test_escaped_quote(self):
        self.assertEqual(self.parse("'uno\\'dos'"), "uno\\'dos")


if __name__ == "__main__":
    unittest.main()
