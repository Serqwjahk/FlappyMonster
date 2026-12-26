"""PNG sin PIL para los generadores que COMPONEN con sprites del juego: una imagen es una lista de filas de (r, g, b, a).
Lee los formatos que hay en assets/images (8 bits: RGBA, RGB, gris, gris + alfa y paleta, sin entrelazar)."""
import struct, zlib


def read(path):
    d = open(path, 'rb').read()
    assert d[:8] == b'\x89PNG\r\n\x1a\n', path
    i, idat, plte, trns = 8, b'', b'', b''
    while i < len(d):
        n, t = struct.unpack('>I4s', d[i:i + 8])
        b = d[i + 8:i + 8 + n]
        if t == b'IHDR': w, h, bits, kind, _, _, lace = struct.unpack('>IIBBBBB', b)
        elif t == b'PLTE': plte = b
        elif t == b'tRNS': trns = b
        elif t == b'IDAT': idat += b
        i += 12 + n
    assert lace == 0 and (bits == 8 or kind == 3), (path, bits, kind)
    ch = {0: 1, 2: 3, 3: 1, 4: 2, 6: 4}[kind]
    stride = (w * ch * bits + 7) // 8
    bpp = max(1, ch * bits // 8)
    raw, prev, out = zlib.decompress(idat), bytearray(stride), []
    for y in range(h):
        f = raw[y * (stride + 1)]
        r = bytearray(raw[y * (stride + 1) + 1:(y + 1) * (stride + 1)])
        for x in range(stride):
            a = r[x - bpp] if x >= bpp else 0
            u = prev[x]
            c = prev[x - bpp] if x >= bpp else 0
            if f == 1: r[x] = (r[x] + a) & 255
            elif f == 2: r[x] = (r[x] + u) & 255
            elif f == 3: r[x] = (r[x] + (a + u) // 2) & 255
            elif f == 4:
                p = a + u - c
                pa, pb, pc = abs(p - a), abs(p - u), abs(p - c)
                r[x] = (r[x] + (a if pa <= pb and pa <= pc else u if pb <= pc else c)) & 255
        prev = r
        row = []
        for x in range(w):
            if kind == 6: row.append(tuple(r[x * 4:x * 4 + 4]))
            elif kind == 2:
                c = tuple(r[x * 3:x * 3 + 3])
                row.append(c + (0 if trns and c == struct.unpack('>HHH', trns) else 255,))
            elif kind == 0: row.append((r[x],) * 3 + (255,))
            elif kind == 4: row.append((r[x * 2],) * 3 + (r[x * 2 + 1],))
            else:
                k = (r[x * bits // 8] >> (8 - bits - (x * bits) % 8)) & ((1 << bits) - 1)
                row.append(tuple(plte[k * 3:k * 3 + 3]) + (trns[k] if k < len(trns) else 255,))
        out.append(row)
    return out


def write(path, img):
    h, w = len(img), len(img[0])
    raw = b''.join(b'\x00' + b''.join(bytes(p) for p in r) for r in img)
    chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    with open(path, 'wb') as f:
        f.write(b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', w, h, 8, 6, 0, 0, 0))
                + chunk(b'IDAT', zlib.compress(raw, 9)) + chunk(b'IEND', b''))
