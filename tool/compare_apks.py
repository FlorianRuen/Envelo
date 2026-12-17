#!/usr/bin/env python3
"""Compares two APKs without their signatures. See docs/RELEASING.md,
"Reproducible build".

    tool/compare_apks.py FIRST.apk SECOND.apk
    tool/compare_apks.py FIRST_DIR SECOND_DIR   (every *.apk of FIRST_DIR)

Two APKs match when they are byte for byte the same once the APK Signing
Block is removed (and the central directory offset adjusted): what F-Droid
checks, with apksigcopier, before publishing an APK signed by its developer.
The APKs may be signed with different keys, or not at all. A v1 (JAR)
signature would be part of the compared bytes; Envelo has none (minSdk 26).

When they differ, prints which entries differ and how, then exits with 1.
Standard library only.
"""

import hashlib
import struct
import sys
import zipfile
from pathlib import Path

EOCD = b"PK\x05\x06"
SIGNING_BLOCK_MAGIC = b"APK Sig Block 42"


def unsigned_bytes(data: bytes) -> bytes:
    """The APK without its APK Signing Block, as if never signed."""
    eocd = data.rfind(EOCD, max(0, len(data) - 65_557))
    if eocd < 0:
        raise ValueError("not a zip file (no end of central directory)")
    cd_size, cd_offset = struct.unpack_from("<II", data, eocd + 12)
    start = cd_offset
    if data[cd_offset - 16 : cd_offset] == SIGNING_BLOCK_MAGIC:
        (block_size,) = struct.unpack_from("<Q", data, cd_offset - 24)
        start = cd_offset - block_size - 8
    end = bytearray(data[eocd:])
    struct.pack_into("<I", end, 16, start)
    return data[:start] + data[cd_offset : cd_offset + cd_size] + bytes(end)


def describe(first: Path, second: Path) -> None:
    """Prints what differs between two APKs, entry by entry."""
    with zipfile.ZipFile(first) as a, zipfile.ZipFile(second) as b:
        infos_a = {i.filename: i for i in a.infolist()}
        infos_b = {i.filename: i for i in b.infolist()}
        only_a = sorted(infos_a.keys() - infos_b.keys())
        only_b = sorted(infos_b.keys() - infos_a.keys())
        for name in only_a:
            print(f"  only in the first:  {name}")
        for name in only_b:
            print(f"  only in the second: {name}")
        common = [n for n in infos_a if n in infos_b]
        if [n for n in infos_a if n in infos_b] != [n for n in infos_b if n in infos_a]:
            print("  the entries are in a different order")
        for name in common:
            ia, ib = infos_a[name], infos_b[name]
            content_a, content_b = a.read(name), b.read(name)
            if content_a != content_b:
                print(
                    f"  content differs:    {name} "
                    f"({len(content_a)} bytes, sha256 {hashlib.sha256(content_a).hexdigest()[:16]} "
                    f"vs {len(content_b)} bytes, sha256 {hashlib.sha256(content_b).hexdigest()[:16]})"
                )
                if name.endswith(".so"):
                    print(
                        "                      a native library: compare them with "
                        "`diffoscope`, or `readelf -n` (build ID) and `strings` (embedded paths)"
                    )
                continue
            fields = [
                field
                for field in ("date_time", "compress_type", "external_attr", "extra", "header_offset")
                if getattr(ia, field) != getattr(ib, field)
            ]
            if ia.compress_size != ib.compress_size:
                fields.append("compress_size")
            if fields:
                print(f"  metadata differs:   {name} ({', '.join(fields)})")


def compare(first: Path, second: Path) -> bool:
    same = unsigned_bytes(first.read_bytes()) == unsigned_bytes(second.read_bytes())
    print(f"{'same' if same else 'DIFFERENT'}: {first} and {second}")
    if not same:
        describe(first, second)
    return same


def main(args: list[str]) -> int:
    if len(args) != 2:
        print(__doc__.strip(), file=sys.stderr)
        return 2
    first, second = Path(args[0]), Path(args[1])
    if first.is_dir():
        pairs = [(apk, second / apk.name) for apk in sorted(first.glob("*.apk"))]
        missing = [str(b) for _, b in pairs if not b.exists()]
        if not pairs or missing:
            print(f"Nothing to compare, or missing: {', '.join(missing) or first}", file=sys.stderr)
            return 1
    else:
        pairs = [(first, second)]
    results = [compare(a, b) for a, b in pairs]
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
