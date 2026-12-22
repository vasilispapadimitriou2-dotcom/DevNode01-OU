#!/usr/bin/env python3
"""Validate a raw GPT disk image and require exactly one EFI System Partition."""
import os
import struct
import sys
import uuid
import zlib

SECTOR_SIZE = 512
ESP_TYPE = uuid.UUID("c12a7328-f81f-11d2-ba4b-00a0c93ec93b")


def fail(message):
    raise SystemExit(f"GPT validation failed: {message}")


def read_at(image, lba, length):
    image.seek(lba * SECTOR_SIZE)
    data = image.read(length)
    if len(data) != length:
        fail(f"short read at LBA {lba}")
    return data


def parse_header(raw, label):
    if raw[:8] != b"EFI PART":
        fail(f"{label} GPT signature is missing")
    header_size = struct.unpack_from("<I", raw, 12)[0]
    if not 92 <= header_size <= SECTOR_SIZE:
        fail(f"{label} GPT header size is invalid")
    expected_crc = struct.unpack_from("<I", raw, 16)[0]
    copy = bytearray(raw[:header_size])
    struct.pack_into("<I", copy, 16, 0)
    if zlib.crc32(copy) & 0xffffffff != expected_crc:
        fail(f"{label} GPT header CRC mismatch")
    if struct.unpack_from("<I", raw, 20)[0] != 0:
        fail(f"{label} GPT reserved field is non-zero")
    return {
        "current": struct.unpack_from("<Q", raw, 24)[0],
        "backup": struct.unpack_from("<Q", raw, 32)[0],
        "first_usable": struct.unpack_from("<Q", raw, 40)[0],
        "last_usable": struct.unpack_from("<Q", raw, 48)[0],
        "disk_guid": uuid.UUID(bytes_le=raw[56:72]),
        "entries_lba": struct.unpack_from("<Q", raw, 72)[0],
        "entry_count": struct.unpack_from("<I", raw, 80)[0],
        "entry_size": struct.unpack_from("<I", raw, 84)[0],
        "entries_crc": struct.unpack_from("<I", raw, 88)[0],
    }


def read_partition_table(image, header, label):
    count = header["entry_count"]
    entry_size = header["entry_size"]
    if not 1 <= count <= 16384:
        fail(f"{label} GPT entry count is invalid")
    if not 128 <= entry_size <= 4096 or entry_size % 8:
        fail(f"{label} GPT entry size is invalid")
    table_size = count * entry_size
    table_sectors = (table_size + SECTOR_SIZE - 1) // SECTOR_SIZE
    if header["entries_lba"] < 2:
        fail(f"{label} GPT partition table location is invalid")
    table = read_at(image, header["entries_lba"], table_size)
    if zlib.crc32(table) & 0xffffffff != header["entries_crc"]:
        fail(f"{label} GPT partition table CRC mismatch")
    return table, table_sectors


def main(path):
    with open(path, "rb") as image:
        image_size = os.fstat(image.fileno()).st_size
        if image_size < 4096 or image_size % SECTOR_SIZE:
            fail("image size is invalid or not 512-byte-sector aligned")
        sectors = image_size // SECTOR_SIZE

        mbr = read_at(image, 0, SECTOR_SIZE)
        if mbr[510:512] != b"\x55\xaa":
            fail("protective MBR signature is missing")
        protective = [mbr[446 + i * 16:446 + (i + 1) * 16] for i in range(4)]
        if not any(entry[4] == 0xee and struct.unpack_from("<I", entry, 8)[0] == 1
                   for entry in protective):
            fail("protective MBR partition is missing")

        primary = parse_header(read_at(image, 1, SECTOR_SIZE), "primary")
        if primary["current"] != 1 or primary["backup"] != sectors - 1:
            fail("primary/backup GPT LBAs are inconsistent")
        if primary["first_usable"] < 2 or primary["last_usable"] >= sectors - 1:
            fail("primary GPT usable-LBA range is invalid")
        primary_table, table_sectors = read_partition_table(image, primary, "primary")
        if primary["entries_lba"] + table_sectors > primary["first_usable"]:
            fail("primary GPT table overlaps usable partition space")

        backup = parse_header(read_at(image, sectors - 1, SECTOR_SIZE), "backup")
        if backup["current"] != sectors - 1 or backup["backup"] != 1:
            fail("backup GPT references are inconsistent")
        for key in ("first_usable", "last_usable", "disk_guid", "entry_count",
                    "entry_size", "entries_crc"):
            if backup[key] != primary[key]:
                fail(f"primary and backup GPT disagree on {key}")
        backup_table, backup_table_sectors = read_partition_table(image, backup, "backup")
        if backup_table != primary_table:
            fail("primary and backup partition tables differ")
        if backup["entries_lba"] + backup_table_sectors > backup["current"]:
            fail("backup GPT table overlaps backup header")

        entries = []
        for index in range(primary["entry_count"]):
            entry = primary_table[index * primary["entry_size"]:(index + 1) * primary["entry_size"]]
            type_guid = uuid.UUID(bytes_le=entry[:16])
            if type_guid.int == 0:
                continue
            unique_guid = uuid.UUID(bytes_le=entry[16:32])
            first_lba, last_lba = struct.unpack_from("<QQ", entry, 32)
            if unique_guid.int == 0:
                fail(f"partition {index + 1} has an empty unique GUID")
            if first_lba < primary["first_usable"] or last_lba > primary["last_usable"] or last_lba < first_lba:
                fail(f"partition {index + 1} has invalid bounds")
            entries.append((first_lba, last_lba, type_guid, index + 1))

        if not entries:
            fail("GPT contains no partitions")
        ordered = sorted(entries)
        for previous, current in zip(ordered, ordered[1:]):
            if current[0] <= previous[1]:
                fail(f"partitions {previous[3]} and {current[3]} overlap")

        esps = [entry for entry in entries if entry[2] == ESP_TYPE]
        if len(esps) != 1:
            found_types = ", ".join(str(entry[2]) for entry in entries)
            fail(f"expected exactly one EFI System Partition ({ESP_TYPE}), found {len(esps)}; types: {found_types}")

    print("RAW GPT VALIDATION: PASS")
    print("Protective MBR: present")
    print("Primary and backup GPT headers: valid CRC")
    print("Primary and backup partition tables: matching CRC and contents")
    print(f"EFI System Partition: exactly one ({ESP_TYPE})")
    print("Partition bounds and overlap checks: PASS")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        raise SystemExit(f"Usage: {sys.argv[0]} IMAGE.img")
    main(sys.argv[1])
