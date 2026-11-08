# SPDX-FileCopyrightText: 2026 catoastro contributors
# SPDX-License-Identifier: GPL-3.0-or-later
"""Independent tests; run only in the orchestrator's isolated environment."""

import hashlib
import json
import os
import random
import struct
import subprocess
import tempfile
import unittest
from pathlib import Path
from typing import TypedDict


class VectorFile(TypedDict):
    size: int
    sha256: str
    hex: str


class SortTests(unittest.TestCase):
    driver: Path
    fixtures: dict[str, dict[str, VectorFile]]

    @classmethod
    def setUpClass(cls) -> None:
        cls.driver = Path(os.environ["SORT_DRIVER"]).resolve(strict=True)
        vectors = Path(__file__).resolve().parents[1] / "recorded-vectors.json"
        cls.fixtures = {
            case["fixture"]: {entry["name"]: entry for entry in case["files"]}
            for case in json.loads(vectors.read_text())["fixtures"]
        }

    def sort(
        self, data: bytes, width: int = 14, mode: str = "magnitude", error: str | None = None
    ) -> bytes:
        with tempfile.TemporaryDirectory() as scratch:
            root = Path(scratch)
            source, output = root / "input", root / "output"
            source.write_bytes(data)
            output.write_bytes(b"old output must be overwritten")
            result = subprocess.run(
                [str(self.driver), mode, str(width), str(source), str(output)],
                capture_output=True,
                text=True,
                timeout=120,
                check=False,
            )
            self.assertEqual(source.read_bytes(), data)
            self.assertEqual({p.name for p in root.iterdir()}, {"input", "output"})
            if error is not None:
                self.assertNotEqual(result.returncode, 0)
                self.assertIn("FAIL " + error, result.stderr)
                return b""
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("PASS sort completed", result.stdout)
            return output.read_bytes()

    def assert_vector(self, fixture: str, filename: str, actual: bytes) -> None:
        expected = self.fixtures[fixture][filename]
        self.assertEqual(len(actual), expected["size"])
        self.assertEqual(hashlib.sha256(actual).hexdigest(), expected["sha256"])
        if expected["size"] <= 2048:
            self.assertEqual(actual, bytes.fromhex(expected["hex"]))

    def records(self) -> list[bytes]:
        data = bytes.fromhex(self.fixtures["F1"]["w5a01.dat"]["hex"])
        return [data[i : i + 14] for i in range(0, len(data), 14)]

    def test_recorded_catalogs(self) -> None:
        a, d, b, c, e, f = self.records()
        for fixture, source in [
            ("F1", b + a + c + d + e + f),
            ("F2", b),
            ("F3", b + a + c + d + e + f),
            ("F4", (b + a + c) * 10000),
        ]:
            with self.subTest(fixture=fixture):
                self.assert_vector(fixture, "w5a01.dat", self.sort(source))

    def test_recorded_index(self) -> None:
        expected = bytes.fromhex(self.fixtures["F1"]["w5a.ixr"]["hex"])
        entries = [expected[i : i + 10] for i in range(0, len(expected), 10)]
        self.assert_vector("F1", "w5a.ixr", self.sort(b"".join(reversed(entries)), 10, "index"))

    def test_collision_prone_temp_names_across_external_runs(self) -> None:
        a, _, b, c, _, _ = self.records()
        # F4 crosses a chunk boundary. Force unused-name calls to coincide
        # unless the caller reserves its first path before requesting another.
        source = (b + a + c) * 10000
        expected = a * 10000 + (b + c) * 10000
        actual = self.sort(source, mode="collision")
        self.assertEqual(actual, expected)
        self.assert_vector("F4", "w5a01.dat", actual)

    def test_signed_unaligned_keys_and_stability_across_runs(self) -> None:
        rng = random.Random(520)
        keys = [rng.choice([-32768, -1, 0, 1, 32767]) for _ in range(80001)]
        # Odd stride makes many key addresses unaligned. Payload identifies each tie.
        records = [struct.pack("<I8xhB", i, key, 0xA5) for i, key in enumerate(keys)]
        expected = b"".join(
            record for _, record in sorted(zip(keys, records, strict=True), key=lambda p: p[0])
        )
        self.assertEqual(self.sort(b"".join(records), 15), expected)

    def test_text_width_case_and_equal_payloads(self) -> None:
        records: list[bytes] = [
            struct.pack("<hi", 1, i) + key
            for i, key in enumerate([b"abcd", b"ABCD", b"aaaa", b"ZZZZ", b"abce"])
        ]

        def text_key(record: bytes) -> bytes:
            return record[6:10].upper()

        ordered: list[bytes] = sorted(records, key=text_key)
        expected = b"".join(ordered)
        self.assertEqual(self.sort(b"".join(records), 10, "index"), expected)

    def test_malformed_record_count(self) -> None:
        self.sort(b"x" * 15, error="File can`t be divided through 14")

    def test_invalid_record_length(self) -> None:
        self.sort(b"x", 0, error="Record length must be positive")

    def test_callback_failure_cleans_scratch(self) -> None:
        self.sort(b"".join(self.records()), mode="raise", error="Intentional callback failure")


if __name__ == "__main__":
    suite = unittest.defaultTestLoader.loadTestsFromTestCase(SortTests)
    result = unittest.TextTestRunner(verbosity=2).run(suite)
    if result.testsRun != 8 or result.skipped or not result.wasSuccessful():
        raise SystemExit("FAILED: expected eight passing, unskipped sorter tests")
    print("PASS sorter behavior suite: 8 tests", flush=True)
