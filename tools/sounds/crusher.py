#!/usr/bin/env python3
# tools/sounds/crusher.py — los SONIDOS del Aplastador y del reinicio de sala (types/mechanisms/crusher.lua, src/ui/RoomWipe.lua;
# docs/design/puzzle-rooms.md). Las piezas (ruido filtrado, envolventes, guardar a ≈ −12 dBFS) son las de tools/sounds/door.py.
#   crusherPush  (mechanics/crusher_push.wav, 0,18 s) se desliza una casilla: roce corto que acaba en un toque
#   crusherStuck (mechanics/crusher_stuck.wav, 0,2 s) no puede moverse: dos golpes sordos seguidos
#   twinStuck    (mechanics/twin_stuck.wav, 0,3 s) el gemelo que no puede hacer lo que haces: tirita, golpecitos ligeros y rápidos
#   crusherAngry (mechanics/crusher_angry.wav, 0,4 s) se enfurece antes de embestir: gruñido que sube
#   crusherSlam  (mechanics/crusher_slam.wav, 0,5 s) se para contra algo: golpe muy pesado con polvo
#   crusherBoom  (mechanics/crusher_boom.wav, 0,8 s) rompe el muro agrietado y explota: estallido grave y trozos que caen
#   launcherFire (mechanics/launcher_fire.wav, 0,5 s) el Bloque lanzador dispara: golpe de piedra, muelle que se estira y soplido hacia arriba
#   cornerTurn   (mechanics/corner_turn.wav, 0,3 s) gira dentro de un Bloque esquina: chapa que encaja y raíl que canta
#   magnetOn     (mechanics/magnet_on.wav, 0,4 s) un imán se enciende: palanca que encaja y zumbido que sube
#   magnetOff    (mechanics/magnet_off.wav, 0,35 s) se apaga: el zumbido se cae y un clac apagado
#   magnetClank  (mechanics/magnet_clank.wav, 0,6 s) el Aplastador llega al imán: hierro contra hierro
#   magnetLoop   (mechanics/magnet_loop.wav, 1,0 s) BUCLE: zumba mientras llama a alguien (parciales de 1 Hz en 1 Hz: da la vuelta sin costura)
#   crusherStrain (mechanics/crusher_strain_loop.wav, 1,0 s) BUCLE: hace fuerza contra alguien que lo aguanta: gruñido que tiembla y piedra que roza
#   crusherDust  (mechanics/crusher_dust.wav, 0,35 s) el polvo de una zona de gravedad se lo lleva: soplo suave que coge carrera y un tintineo
#   airTurn      (mechanics/air_turn.wav, 0,7 s) una zona de gravedad se da la vuelta: el aire se para y sopla al revés
#   roomReset    (mechanics/room_reset.wav, 1,0 s) la sala se reinicia: bloques que se cierran, golpe y se abren
#   python3 tools/sounds/crusher.py [--apply]     (sin --apply: solo a FlappyMonster_pruebas/aplastador/sonidos/)
# Se comprueban con números: NO se han escuchado.
import os, sys
import numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from door import ROOT, n_, t_, noise, band, low, env, sweep, mix, at, fades, save

PRUEBAS = os.path.join(os.environ.get('FM_PRUEBAS', os.path.expanduser('~/FlappyMonster_pruebas')), 'aplastador', 'sonidos')


def push():
    rub = band(noise(0.13), 300, 1500) * np.sin(np.pi * t_(0.13) / 0.13)
    tap = sweep(260, 150, 0.06) * env(n_(0.06), 0.001, 0.02) * 1.2
    return fades(mix(rub, at(tap, 0.11), np.zeros(n_(0.18))), 0.004, 0.02)


def stuck():
    knock = sweep(150, 80, 0.09) * env(n_(0.09), 0.001, 0.03)
    dust = band(noise(0.05), 200, 900) * env(n_(0.05), 0.001, 0.015) * 0.5
    one = mix(knock, dust)
    return fades(mix(one, at(one * 0.7, 0.09), np.zeros(n_(0.2))), 0.001, 0.02)


def twin_stuck():
    parts = [np.zeros(n_(0.3))]
    for i in range(5):                                                    # (dientes que castañetean: medios, que se oigan aunque él esté lejos)
        f = 620 if i % 2 == 0 else 520
        a, b = sweep(f, f * 0.7, 0.04) * env(n_(0.04), 0.0008, 0.012), band(noise(0.03), 900, 3200) * env(n_(0.03), 0.0005, 0.007) * 0.7
        parts.append(at(mix(a, b) * (1 - i * 0.13), 0.005 + i * 0.05))
    return fades(mix(*parts), 0.001, 0.03)


def angry():
    d = 0.4
    t = t_(d)
    f = np.geomspace(85, 190, len(t))
    saw = 2 * ((np.cumsum(f) / 22050) % 1) - 1
    growl = low(saw, 900) * (0.65 + 0.35 * np.sin(2 * np.pi * 30 * t)) * np.clip(t / 0.05, 0, 1)
    return fades(mix(growl, band(noise(d), 400, 1200) * 0.25 * t / d), 0.01, 0.03)


def slam():
    boom = sweep(130, 38, 0.45) * env(n_(0.45), 0.001, 0.12) * 1.5
    crack = band(noise(0.2), 450, 3200) * env(n_(0.2), 0.0005, 0.05) * 2.6          # (lo que oye un altavoz de portátil)
    dust = low(noise(0.4), 500) * env(n_(0.4), 0.02, 0.12) * 0.7
    return fades(mix(boom, crack, at(dust, 0.04), np.zeros(n_(0.5))), 0.001, 0.08)


def boom():
    body = sweep(170, 32, 0.6) * env(n_(0.6), 0.001, 0.16) * 1.2
    blast = low(noise(0.35), 1800) * env(n_(0.35), 0.0008, 0.07) * 1.2
    # (el usuario, 2026-12-25: no la oía. Casi todo eran graves, que un altavoz de portátil no da: el crujido va en los medios)
    crack = band(noise(0.45), 400, 4200) * env(n_(0.45), 0.0008, 0.1) * 3.0
    parts = [np.zeros(n_(0.8)), body, blast, crack]
    for i, (when, f) in enumerate(((0.22, 520), (0.31, 410), (0.39, 610), (0.5, 350), (0.6, 460))):      # (los trozos, al caer)
        parts.append(at(sweep(f, f * 0.6, 0.05) * env(n_(0.05), 0.001, 0.015) * (0.5 - i * 0.07), when))
    return fades(mix(*parts), 0.001, 0.08)


def launcher_fire():
    hit = sweep(190, 60, 0.22) * env(n_(0.22), 0.001, 0.06) * 1.3
    crack = band(noise(0.12), 500, 3600) * env(n_(0.12), 0.0005, 0.03) * 2.2
    t = t_(0.32)
    spring = np.sin(2 * np.pi * np.cumsum(np.geomspace(180, 760, len(t))) / 22050) * (0.6 + 0.4 * np.sin(2 * np.pi * 38 * t)) * env(len(t), 0.004, 0.11)
    rush = band(noise(0.36), 700, 3000) * np.sin(np.pi * t_(0.36) / 0.36) ** 2 * 0.7
    return fades(mix(hit, crack, at(spring * 0.8, 0.02), at(rush, 0.06), np.zeros(n_(0.5))), 0.001, 0.06)


def corner_turn():
    clank = band(noise(0.08), 900, 4200) * env(n_(0.08), 0.0005, 0.018) * 2.0
    body = sweep(320, 190, 0.1) * env(n_(0.1), 0.001, 0.03) * 0.9
    t = t_(0.26)
    ring = (np.sin(2 * np.pi * 1180 * t) + 0.6 * np.sin(2 * np.pi * 1765 * t)) * env(len(t), 0.002, 0.07) * 0.35         # (el hierro)
    scrape = band(noise(0.16), 1200, 3600) * np.sin(np.pi * t_(0.16) / 0.16) * 0.5
    return fades(mix(clank, body, ring, at(scrape, 0.03), np.zeros(n_(0.3))), 0.001, 0.04)


def buzz(f):
    """Zumbido de bobina: el tono y sus parciales, con el temblor de la corriente"""
    ph = 2 * np.pi * np.cumsum(f) / 22050
    return sum(g * np.sin(k * ph) for k, g in ((1, 0.5), (2, 1.0), (3, 0.55), (4, 0.5), (6, 0.3), (8, 0.2)))


def magnet_on():
    d = 0.4
    t = t_(d)
    clack = band(noise(0.05), 1200, 5000) * env(n_(0.05), 0.0005, 0.012) * 2.2
    rise = buzz(np.geomspace(70, 165, len(t))) * np.clip(t / 0.04, 0, 1) * (0.5 + 0.5 * t / d)
    ping = np.sin(2 * np.pi * 1320 * t) * env(len(t), 0.002, 0.08) * 0.5
    return fades(mix(clack, rise * 0.7, at(ping, 0.24)[:len(t)]), 0.001, 0.07)


def magnet_off():
    d = 0.35
    t = t_(d)
    fall = buzz(np.geomspace(150, 45, len(t))) * np.exp(-t / 0.12)
    clack = band(noise(0.05), 700, 2600) * env(n_(0.05), 0.0005, 0.014) * 1.6
    return fades(mix(fall * 0.8, at(clack, 0.1), np.zeros(n_(d))), 0.002, 0.05)


def magnet_clank():
    t = t_(0.55)
    ring = sum(g * np.sin(2 * np.pi * f * t) * np.exp(-t / d) for f, g, d in ((523, 1.0, 0.11), (1187, 0.8, 0.13), (1870, 0.55, 0.09), (2741, 0.35, 0.06)))
    hit = band(noise(0.06), 600, 5000) * env(n_(0.06), 0.0005, 0.012) * 2.4
    body = sweep(210, 90, 0.18) * env(n_(0.18), 0.001, 0.05) * 1.2
    again = band(noise(0.04), 900, 4000) * env(n_(0.04), 0.0005, 0.01) * 0.8                            # (rebota una vez)
    return fades(mix(ring * 0.8, hit, body, at(again, 0.09), np.zeros(n_(0.6))), 0.001, 0.08)


def magnet_loop():
    t = np.arange(22050) / 22050
    hum = sum(g * np.sin(2 * np.pi * f * t + p) for f, g, p in ((120, 0.7, 0), (240, 1.0, 0.7), (360, 0.5, 1.9), (480, 0.45, 0.3), (720, 0.25, 2.2), (960, 0.15, 1.1)))
    return hum * (0.75 + 0.25 * np.sin(2 * np.pi * 9 * t))


def crusher_strain():
    """Todo en múltiplos de 1 Hz sobre 1 s justo (el roce, ruido hecho por espectro): da la vuelta sin costura"""
    n = 22050
    t = np.arange(n) / n
    growl = sum(g * np.sin(2 * np.pi * f * t + p) for f, g, p in ((96, 0.5, 0), (192, 1.0, 0.9), (288, 0.8, 2.1), (384, 0.7, 0.4), (576, 0.45, 1.7), (768, 0.25, 2.9)))
    growl = growl * (0.6 + 0.4 * np.sin(2 * np.pi * 13 * t)) * (0.8 + 0.2 * np.sin(2 * np.pi * 2 * t))
    f = np.fft.rfftfreq(n, 1 / n)
    mag = np.where((f > 350) & (f < 2200), 1.0, 0.0) / np.sqrt(np.maximum(f, 1))
    rub = np.fft.irfft(mag * np.exp(2j * np.pi * np.random.default_rng(76).uniform(0, 1, len(f))), n)
    return growl + rub / rub.std() * growl.std() * 0.6 * (0.6 + 0.4 * np.sin(2 * np.pi * 5 * t + 1))


def crusher_dust():
    d = 0.35
    t = t_(d)
    rush = band(noise(d), 500, 2200) * np.clip(t / 0.2, 0, 1) ** 1.5 * np.exp(-np.maximum(t - 0.2, 0) / 0.05)
    parts = [rush * 1.4, sweep(190, 290, 0.2) * env(n_(0.2), 0.03, 0.07) * 0.5, np.zeros(n_(d))]
    for i, f in enumerate((1568, 2093, 2637)):                            # (motas)
        parts.append(at(np.sin(2 * np.pi * f * t_(0.1)) * env(n_(0.1), 0.001, 0.03) * 0.28, 0.02 + i * 0.07))
    return fades(mix(*parts), 0.01, 0.05)


def air_turn():
    d = 0.7
    t = t_(d)
    parts = [np.zeros(n_(d)), sweep(420, 130, 0.3) * env(n_(0.3), 0.02, 0.1) * 0.6]                    # (se para)
    parts.append(band(noise(0.3), 400, 1500) * np.exp(-t_(0.3) / 0.1) * 0.8)
    parts.append(at(sweep(130, 520, 0.36) * np.sin(np.pi * t_(0.36) / 0.36) * 0.7, 0.28))               # (y arranca hacia el otro lado)
    parts.append(at(band(noise(0.4), 700, 2800) * np.sin(np.pi * t_(0.4) / 0.4) ** 2 * 1.1, 0.28))
    return fades(mix(*parts), 0.004, 0.06)


def room_reset():
    parts = [np.zeros(n_(1.0))]
    for i in range(6):                                                    # (se cierran, cada vez más agudo)
        parts.append(at(sweep(190 + 28 * i, 120 + 20 * i, 0.07) * env(n_(0.07), 0.001, 0.025) * 0.7, 0.03 + i * 0.06))
    parts.append(at(sweep(120, 45, 0.25) * env(n_(0.25), 0.001, 0.07) * 1.3, 0.4))
    for i in range(6):                                                    # (y se abren, al revés)
        parts.append(at(sweep(330 - 28 * i, 220 - 20 * i, 0.07) * env(n_(0.07), 0.001, 0.025) * 0.6, 0.6 + i * 0.06))
    return fades(mix(*parts), 0.001, 0.05)


def main():
    for name, fn in (('crusher_push', push), ('crusher_stuck', stuck), ('twin_stuck', twin_stuck), ('crusher_angry', angry), ('crusher_slam', slam), ('crusher_boom', boom),
                     ('launcher_fire', launcher_fire), ('corner_turn', corner_turn), ('room_reset', room_reset),
                     ('magnet_on', magnet_on), ('magnet_off', magnet_off), ('magnet_clank', magnet_clank), ('magnet_loop', magnet_loop), ('crusher_strain_loop', crusher_strain),
                     ('crusher_dust', crusher_dust), ('air_turn', air_turn)):
        x = fn()
        loop = name.endswith('_loop')
        save(os.path.join(PRUEBAS, name + '.wav'), x.copy(), loop=loop)
        if '--apply' in sys.argv: save(os.path.join(ROOT, 'assets/sounds/mechanics', name + '.wav'), x.copy(), loop=loop)


if __name__ == '__main__': main()
