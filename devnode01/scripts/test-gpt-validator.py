#!/usr/bin/env python3
"""Unit tests for validate-raw-gpt.py using synthetic GPT disk images."""
import struct
import subprocess
import sys
import tempfile
import unittest
import uuid
import zlib
from pathlib import Path

SCRIPT = Path(__file__).with_name("validate-raw-gpt.py")
SECTOR = 512
ESP = uuid.UUID("c12a7328-f81f-11d2-ba4b-00a0c93ec93b")
OTHER = uuid.UUID("0fc63daf-8483-4772-8e79-3d69d8477de4")


def make_gpt(path, partition_type=ESP):
    sectors = 8192
    entry_count = 128
    entry_size = 128
    table_bytes = entry_count * entry_size
    table_sectors = table_bytes // SECTOR
    primary_table_lba = 2
    backup_header_lba = sectors - 1
    backup_table_lba = backup_header_lba - table_sectors
    first_usable = primary_table_lba + table_sectors
    last_usable = backup_table_lba - 1
    table = bytearray(table_bytes)
    table[0:16] = partition_type.bytes_le
    table[16:32] = uuid.uuid4().bytes_le
    struct.pack_into("<QQQ", table, 32, first_usable + 1, last_usable, 0)
    name = "DEVNODE01".encode("utf-16le")
    table[56:56 + len(name)] = name
    table_crc = zlib.crc32(table) & 0xffffffff
    disk_guid = uuid.uuid4()

    def header(current, backup, entries_lba):
        raw = bytearray(SECTOR)
        raw[:8] = b"EFI PART"
        struct.pack_into("<I", raw, 8, 0x00010000)
        struct.pack_into("<I", raw, 12, 92)
        struct.pack_into("<I", raw, 16, 0)
        struct.pack_into("<I", raw, 20, 0)
        struct.pack_into("<QQQQ", raw, 24, current, backup, first_usable, last_usable)
        raw[56:72] = disk_guid.bytes_le
        struct.pack_into("<QIII", raw, 72, entries_lba, entry_count, entry_size, table_crc)
        struct.pack_into("<I", raw, 16, zlib.crc32(raw[:92]) & 0xffffffff)
        return raw

    with open(path, "wb") as image:
        image.truncate(sectors * SECTOR)
        mbr = bytearray(SECTOR)
        entry = bytearray(16)
        entry[4] = 0xee
        struct.pack_into("<II", entry, 8, 1, sectors - 1)
        mbr[446:462] = entry
        mbr[510:512] = b"\x55\xaa"
        image.seek(0)
        image.write(mbr)
        image.seek(SECTOR)
        image.write(header(1, backup_header_lba, primary_table_lba))
        image.seek(primary_table_lba * SECTOR)
        image.write(table)
        image.seek(backup_table_lba * SECTOR)
        image.write(table)
        image.seek(backup_header_lba * SECTOR)
        image.write(header(backup_header_lba, 1, backup_table_lba))


class GPTValidatorTests(unittest.TestCase):
    def run_validator(self, path):
        return subprocess.run([sys.executable, str(SCRIPT), str(path)],
                              text=True, capture_output=True, check=False)

    def test_accepts_valid_efi_system_partition(self):
        with tempfile.TemporaryDirectory() as directory:
            image = Path(directory) / "valid.img"
            make_gpt(image)
            result = self.run_validator(image)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertIn("RAW GPT VALIDATION: PASS", result.stdout)

    def test_rejects_non_esp_partition_type(self):
        with tempfile.TemporaryDirectory() as directory:
            image = Path(directory) / "not-esp.img"
            make_gpt(image, OTHER)
            result = self.run_validator(image)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("expected exactly one EFI System Partition", result.stderr)

    def test_rejects_partition_table_crc_corruption(self):
        with tempfile.TemporaryDirectory() as directory:
            image = Path(directory) / "corrupt.img"
            make_gpt(image)
            with image.open("r+b") as handle:
                handle.seek(2 * SECTOR + 8)
                byte = handle.read(1)
                handle.seek(2 * SECTOR + 8)
                handle.write(bytes([byte[0] ^ 0x01]))
            result = self.run_validator(image)
            self.assertNotEqual(result.returncode, 0)
            self.assertIn("partition table CRC mismatch", result.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
