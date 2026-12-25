"""Read and write compact, lossless PNG files without external packages.

Images with 256 colors or fewer use a palette. Others drop an unused alpha
channel. Run this file to repack existing art and verify every pixel:

    python tools/pack_png.py art docs

Zopfli compresses a little further and is used when it is installed.
"""
import struct
import sys
import zlib
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path

SIGNATURE = b"\x89PNG\r\n\x1a\n"

def _chunk(kind, body):
    return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body))

def _deflate(raw, thorough):
    options = []
    for strategy in (zlib.Z_DEFAULT_STRATEGY, zlib.Z_FILTERED, zlib.Z_RLE):
        packer = zlib.compressobj(9, zlib.DEFLATED, 15, 9, strategy)
        options.append(packer.compress(raw) + packer.flush())
    if thorough:
        try:
            from zopfli.zlib import compress
            options.append(compress(raw, numiterations=5 if len(raw) > 1 << 20 else 15))
        except ImportError:
            pass
    return min(options, key=len)

def _paeth(a, b, c):
    pa, pb, pc = abs(b - c), abs(a - c), abs(a + b - 2 * c)
    return a if pa <= pb and pa <= pc else b if pb <= pc else c

def _filter(kind, row, above, step):
    left = bytes(step) + row[:-step]
    if kind == 0:
        return row
    if kind == 1:
        return bytes((v - a) & 255 for v, a in zip(row, left))
    if kind == 2:
        return bytes((v - b) & 255 for v, b in zip(row, above))
    if kind == 3:
        return bytes((v - (a + b) // 2) & 255 for v, a, b in zip(row, left, above))
    corner = bytes(step) + above[:-step]
    return bytes((v - _paeth(a, b, c)) & 255 for v, a, b, c in zip(row, left, above, corner))

def _palette_rows(width, height, pixels, colors):
    depth = 1 if len(colors) <= 2 else 2 if len(colors) <= 4 else 4 if len(colors) <= 16 else 8
    index = {color: i for i, color in enumerate(colors)}
    codes = bytes(index[p] for p in pixels)
    per_byte = 8 // depth
    rows = []
    for y in range(height):
        row = codes[y * width:(y + 1) * width]
        if per_byte > 1:
            row += bytes(-width % per_byte)
            packed = bytearray(len(row) // per_byte)
            for i, code in enumerate(row):
                packed[i // per_byte] |= code << (8 - depth * (i % per_byte + 1))
            row = bytes(packed)
        rows.append(row)
    return depth, rows

def encode(width, height, rgba, thorough=False):
    """Return PNG bytes for a flat RGBA buffer."""
    pixels = struct.unpack("<%dI" % (width * height), bytes(rgba))
    counts = Counter(pixels)
    if len(counts) <= 256:
        # Translucent entries go first so the transparency table stays short.
        colors = sorted(counts, key=lambda p: (p >> 24 == 255, -counts[p]))
        depth, rows = _palette_rows(width, height, pixels, colors)
        entries = [struct.pack("<I", p) for p in colors]
        alphas = bytes(e[3] for e in entries).rstrip(b"\xff")
        header = _chunk(b"PLTE", b"".join(e[:3] for e in entries))
        if alphas:
            header += _chunk(b"tRNS", alphas)
        mode, filtered = 3, [b"".join(b"\0" + row for row in rows)]
    else:
        opaque = all(p >> 24 == 255 for p in counts)
        step, mode, depth, header = (3, 2, 8, b"") if opaque else (4, 6, 8, b"")
        data = bytes(rgba)
        if opaque:
            packed = bytearray(width * height * 3)
            for channel in range(3):
                packed[channel::3] = data[channel::4]
            data = bytes(packed)
        stride = width * step
        above, plain, adaptive = bytes(stride), [], []
        for y in range(height):
            row = data[y * stride:(y + 1) * stride]
            choices = [(kind, _filter(kind, row, above, step)) for kind in range(5)]
            kind, best = min(choices, key=lambda c: sum(v if v < 128 else 256 - v for v in c[1]))
            adaptive.append(bytes([kind]) + best)
            plain.append(b"\0" + row)
            above = row
        filtered = [b"".join(plain), b"".join(adaptive)]
    body = min((_deflate(raw, thorough) for raw in filtered), key=len)
    ihdr = struct.pack(">IIBBBBB", width, height, depth, mode, 0, 0, 0)
    return SIGNATURE + _chunk(b"IHDR", ihdr) + header + _chunk(b"IDAT", body) + _chunk(b"IEND", b"")

def decode(data):
    """Return (width, height, RGBA bytearray) for a non-interlaced PNG."""
    if data[:8] != SIGNATURE:
        raise ValueError("Not a PNG file")
    offset, body, palette, alphas = 8, bytearray(), b"", b""
    while offset < len(data):
        size = struct.unpack_from(">I", data, offset)[0]
        kind, chunk = data[offset + 4:offset + 8], data[offset + 8:offset + 8 + size]
        if kind == b"IHDR":
            width, height, depth, mode, _, _, interlaced = struct.unpack(">IIBBBBB", chunk)
        elif kind == b"PLTE":
            palette = chunk
        elif kind == b"tRNS":
            alphas = chunk
        elif kind == b"IDAT":
            body += chunk
        offset += size + 12
    if interlaced or mode not in (2, 3, 6) or (mode != 3 and (depth != 8 or alphas)):
        raise ValueError("Unsupported PNG layout")
    samples = {2: 3, 3: 1, 6: 4}[mode]
    step = max(1, samples * depth // 8)
    stride = (width * samples * depth + 7) // 8
    raw, above, pixels = zlib.decompress(bytes(body)), bytearray(stride), bytearray()
    table = [palette[i * 3:i * 3 + 3] + (alphas[i:i + 1] or b"\xff") for i in range(len(palette) // 3)]
    for y in range(height):
        start = y * (stride + 1)
        kind, row = raw[start], bytearray(raw[start + 1:start + 1 + stride])
        if kind:
            for i in range(stride):
                a = row[i - step] if i >= step else 0
                b = above[i]
                c = above[i - step] if i >= step else 0
                guess = a if kind == 1 else b if kind == 2 else (a + b) // 2 if kind == 3 else _paeth(a, b, c)
                row[i] = (row[i] + guess) & 255
        above = row
        if mode == 3:
            codes = row
            if depth < 8:
                mask = (1 << depth) - 1
                codes = [(byte >> shift) & mask for byte in row for shift in range(8 - depth, -1, -depth)][:width]
            pixels += b"".join([table[code] for code in codes])
        elif mode == 2:
            line = bytearray(b"\xff" * (width * 4))
            for channel in range(3):
                line[channel::4] = row[channel::3]
            pixels += line
        else:
            pixels += row
    return width, height, pixels

def repack(path):
    """Shrink one file in place. Keep the original unless the result is smaller."""
    before = path.read_bytes()
    width, height, pixels = decode(before)
    after = encode(width, height, pixels, thorough=True)
    if decode(after) != (width, height, pixels):
        raise ValueError("Pixels changed in %s" % path)
    if len(after) < len(before):
        path.write_bytes(after)
    return path.name, len(before), min(len(before), len(after))

if __name__ == "__main__":
    root = Path(__file__).resolve().parents[1]
    files = [f for folder in sys.argv[1:] or ["art"] for f in sorted((root / folder).glob("*.png"))]
    old = new = 0
    with ProcessPoolExecutor(6) as pool:
        for name, before, after in pool.map(repack, files):
            print("%-28s %8d -> %8d" % (name, before, after), flush=True)
            old, new = old + before, new + after
    print("Total %d -> %d bytes (%.1f%% smaller)" % (old, new, 100 - 100 * new / max(1, old)))
