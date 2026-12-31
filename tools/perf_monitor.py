#!/usr/bin/env python3
"""perf_monitor.py [IP] [--segundos N] [--csv fichero]
Mira en el PC cómo va el juego en una consola de la misma red (src/ui/PerfNet.lua, UDP 7991): una línea cada medio segundo y un
resumen por nivel al acabar (Ctrl+C). Sin IP, pregunta a toda la red local. En la consola: menú de depuración → MONITOR: SÍ."""
import argparse, collections, csv, json, socket, sys, time

CAMPOS = ["hora", "v", "os", "level", "col", "fps", "worst", "late", "upd", "updMax", "dr", "drMax", "lua", "tex", "calls", "clocks", "secure", "updParts", "drParts"]


def veredicto(d):
    if d["fps"] >= 58: return ""
    cpu = d["upd"] + d["dr"]
    return "  << falta CPU" if cpu > 15 else "  << falta GPU (la CPU va sobrada)" if cpu < 11 else "  << al límite"


def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("ip", nargs="?", default="255.255.255.255"); a.add_argument("--puerto", type=int, default=7991)
    a.add_argument("--segundos", type=float, default=0); a.add_argument("--csv")
    a = a.parse_args()
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1); s.settimeout(0.5)
    f = open(a.csv, "w", newline="") if a.csv else None
    w = csv.DictWriter(f, CAMPOS, extrasaction="ignore") if f else None
    if w: w.writeheader()
    niveles = collections.OrderedDict(); t0 = time.time(); hola = 0; visto = None
    try:
        while not a.segundos or time.time() - t0 < a.segundos:
            if time.time() - hola > 2:
                hola = time.time()
                try: s.sendto(b"hola", (a.ip, a.puerto))
                except OSError as e: print("sin red:", e, file=sys.stderr)
                if visto is None and hola - t0 > 5: print("nadie contesta: ¿MONITOR encendido en la consola y en la misma red?", file=sys.stderr); visto = False
            try: b, quien = s.recvfrom(8192)
            except OSError: continue
            try: d = json.loads(b); d["fps"], d["upd"], d["dr"]
            except (ValueError, KeyError, TypeError): continue
            if not visto: visto = True; print(f"conectado a {quien[0]}: v{d.get('v')} {d.get('os')}")
            d["hora"] = time.strftime("%H:%M:%S")
            print(f"{d['hora']} {d.get('level') or '(menú)':24} col {d.get('col') or 0:4}  {d['fps']:5.1f} FPS  peor {d['worst']:5.1f} ms  tarde {d['late']:2}  "
                  f"update {d['upd']:4.1f}  dibujo {d['dr']:4.1f}  {d.get('clocks') or ''}  {d.get('secure') or ''}{veredicto(d)}", flush=True)
            if w: w.writerow(d); f.flush()
            if d.get("level"): niveles.setdefault(d["level"], []).append(d)
    except KeyboardInterrupt: pass
    for n, l in niveles.items():
        m = min(l, key=lambda d: d["fps"]); u = sum(d["upd"] for d in l) / len(l); r = sum(d["dr"] for d in l) / len(l)
        print(f"== {n}: {len(l) / 2:.0f} s, FPS media {sum(d['fps'] for d in l) / len(l):.1f}, peor {m['fps']:.1f} (columna {m.get('col')}), tarde {sum(d['late'] for d in l)}, "
              f"update {u:.1f} ms (peor {max(d['updMax'] for d in l):.1f}), dibujo {r:.1f} ms (peor {max(d['drMax'] for d in l):.1f})")


if __name__ == "__main__": main()
