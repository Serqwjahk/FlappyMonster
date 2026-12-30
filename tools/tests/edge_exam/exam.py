"""Lee los recortes de edge_exam (DUMP): cada personaje como se ve en pantalla SIN filo, y su silueta."""
import glob, os, struct, sys, zlib
import numpy as np

SAVE = os.path.expanduser(os.environ.get('EXAM_DIR', '~/Library/Application Support/LOVE/fm_test_edge_exam_*'))

def load(pattern='exam_*.bin'):
    out = []
    for f in sorted(glob.glob(os.path.join(SAVE, pattern))):
        d = open(f, 'rb').read(); i = 0
        while i < len(d):
            n, = struct.unpack_from('<H', d, i); i += 2
            meta = d[i:i + n].decode().split('|'); i += n
            w, h, lo, hi = struct.unpack_from('<4H', d, i); i += 8
            z = lo + hi * 65536
            buf = np.frombuffer(zlib.decompress(d[i:i + z]), np.uint8); i += z
            raw = buf[:4 * h * w * 4].reshape(4, h, w, 4)
            x0, y0, lw, lh = (int(v) for v in meta[8:12])
            r = dict(level=meta[0], who=meta[1], x=int(meta[2]), y=int(meta[3]), n=int(meta[4]), lost=float(meta[5]), dark=float(meta[6]), slot=int(meta[7]), mood=meta[12], see=float(meta[13]), whole=meta[14] == '1',
                     tint=tuple(float(v) for v in meta[15:19]), wy=int(meta[19]), alpha=float(meta[20]) if len(meta) > 20 else 0.0,
                     img=raw[0, :, :, :3], ids=raw[1, :, :, 0], actor=raw[2], scene=raw[3, :, :, :3], light=None)
            if lw:
                l = buf[4 * h * w * 4:].reshape(lh, lw, 4)[:, :, :3]
                ys = np.clip((np.arange(h) + y0) // 4 - y0 // 4, 0, lh - 1); xs = np.clip((np.arange(w) + x0) // 4 - x0 // 4, 0, lw - 1)
                r['light'] = l[ys][:, xs]
            out.append(r)
    return out

def lin(c):
    c = c / 255.0
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)
M = np.array([[0.4124, 0.3576, 0.1805], [0.2126, 0.7152, 0.0722], [0.0193, 0.1192, 0.9505]])
W = np.array([0.9505, 1.0, 1.089])
def lab(rgb, flare):
    """CIELAB de lo que llega al ojo: el color de la pantalla más la luz del cuarto que refleja (`flare`): cerca del negro todo se parece"""
    xyz = lin(rgb.astype(float)) @ M.T + flare * W
    t = xyz / (W * (1 + flare))
    f = np.where(t > 0.008856, np.cbrt(t), 7.787 * t + 16 / 116)
    return np.stack([116 * f[..., 1] - 16, 500 * (f[..., 0] - f[..., 1]), 200 * (f[..., 1] - f[..., 2])], -1)

def shift(a, dy, dx, fill):
    o = np.full_like(a, fill); h, w = a.shape[:2]
    o[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)] = a[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
    return o
def outline(r):
    """píxeles de FUERA pegados al personaje (nada de otro personaje) y, para cada uno, hacia dónde queda"""
    own = r['ids'] == r['slot']; other = (r['ids'] > 0) & ~own
    res = []
    for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0)):
        inside = shift(own, -dy, -dx, False)
        ys, xs = np.nonzero(inside & ~own & ~other)
        res.append((ys, xs, dy, dx))
    return own, res

def seen(r):
    """¿se le ve? (tapado por un bloque o una decoración de delante, ningún filo lo arregla: no cuenta)"""
    own = (r['ids'] == r['slot']) & (r['actor'][:, :, 3] > 200)
    if own.sum() < 400: return False
    a = lin(r['actor'][own][:, :3].astype(float)) @ M[1]; b = lin(r['img'][own].astype(float)) @ M[1]
    if a.std() < 1e-3: return True
    return b.std() > 1e-6 and np.corrcoef(a, b)[0, 1] > 0.8
