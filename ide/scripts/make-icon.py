#!/usr/bin/env python3
"""Draw the Swalang Studio app icon (no image libraries required).

Produces ide/src-tauri/icons/icon.png (512x512 RGBA): a rounded slate tile with
a green REPL chevron and a sky-blue cursor block.
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path

SIZE = 512
SS = 2  # supersampling factor
OUT = Path(__file__).resolve().parents[1] / "src-tauri" / "icons" / "icon.png"

BG = (15, 23, 42)        # slate-900
GREEN = (34, 197, 94)    # green-500
BLUE = (56, 189, 248)    # sky-400
TILE_RADIUS = 108


def rounded_rect(x: float, y: float, w: float, h: float, r: float) -> bool:
    cx, cy = w / 2, h / 2
    dx, dy = abs(x - cx), abs(y - cy)
    if dx > cx - r and dy > cy - r:
        return math.hypot(dx - (cx - r), dy - (cy - r)) <= r
    return 0 <= x <= w and 0 <= y <= h


def seg_dist(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
    vx, vy = bx - ax, by - ay
    wx, wy = px - ax, py - ay
    length2 = vx * vx + vy * vy
    t = 0.0 if length2 == 0 else max(0.0, min(1.0, (wx * vx + wy * vy) / length2))
    return math.hypot(px - (ax + t * vx), py - (ay + t * vy))


def pixel(x: float, y: float) -> tuple[int, int, int, int]:
    s = SIZE
    if not rounded_rect(x, y, s, s, TILE_RADIUS):
        return (0, 0, 0, 0)
    stroke = 34.0
    chevron = min(
        seg_dist(x, y, 0.30 * s, 0.30 * s, 0.47 * s, 0.50 * s),
        seg_dist(x, y, 0.47 * s, 0.50 * s, 0.30 * s, 0.70 * s),
    )
    if chevron <= stroke:
        return (*GREEN, 255)
    # cursor block
    if 0.55 * s <= x <= 0.74 * s and 0.63 * s <= y <= 0.71 * s:
        return (*BLUE, 255)
    return (*BG, 255)


def main() -> None:
    rows = []
    for py in range(SIZE):
        row = bytearray()
        for px in range(SIZE):
            r = g = b = a = 0
            for sy in range(SS):
                for sx in range(SS):
                    cr, cg, cb, ca = pixel(px + (sx + 0.5) / SS, py + (sy + 0.5) / SS)
                    r += cr
                    g += cg
                    b += cb
                    a += ca
            n = SS * SS
            row += bytes((r // n, g // n, b // n, a // n))
        rows.append(bytes(row))
    raw = b"".join(b"\x00" + row for row in rows)

    def chunk(tag: bytes, data: bytes) -> bytes:
        body = tag + data
        return struct.pack(">I", len(data)) + body + struct.pack(">I", zlib.crc32(body) & 0xFFFFFFFF)

    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(raw, 9))
        + chunk(b"IEND", b"")
    )
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(png)
    print(f"wrote {OUT} ({len(png)} bytes)")


if __name__ == "__main__":
    main()
