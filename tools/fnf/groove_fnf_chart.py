#!/usr/bin/env python3
# tools/fnf/groove_fnf_chart.py — EL CHART del mod de FNF del Cangrejo Groove (docs/design/fnf-groove-mod.md): groove-chart.json y
# groove-metadata.json de V-Slice. SOLO para el mod (assets/charts/groove.json, el del juego, no cambia: es la fuente).
#   · las notas: las del chart del juego en cada dificultad (easy / normal / full → easy / normal / hard), con sus flechas;
#     cada compás es del cangrejo (carriles 4-7, el rival), del monstruo (0-3, el jugador) o de los dos (dúo: las dos a la vez),
#     según PARTS de groove_fnf_music.py — la misma tabla que reparte las voces, así que lo que suena es lo que se pulsa
#   · notas LARGAS solo en D "la pista" (la sección nueva, de notas largas: el usuario): las del gancho de 2 semicorcheas o más
#   · eventos: la cámara mira a quien canta (FocusCamera); en el dúo, al centro; y el pulso de la cámara crece con la canción
#   ~/.venvs/fm-music/bin/python tools/fnf/groove_fnf_chart.py            → ~/FlappyMonster_pruebas/fnf_groove/chart/
#   INSTALL=1 → ~/Descargas/funkin-vslice/mods/flappymonster/data/songs/groove/ (+ el esqueleto del mod: _polymod_meta.json y la semana)
#   TEST=1    → en el escenario del juego base (school), para probar antes de que exista el nuestro
import collections, json, os, sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import groove_fnf_music as M

SONG = 'groove'
TEST = bool(os.environ.get('TEST'))
OUT = os.path.expanduser('~/Descargas/funkin-vslice/mods/flappymonster/data/songs/groove') if os.environ.get('INSTALL') \
    else os.path.expanduser('~/FlappyMonster_pruebas/fnf_groove/chart')
DIFFS = {'easy': 'easy', 'normal': 'normal', 'hard': 'full'}
SPEED = {'easy': 1.6, 'normal': 1.9, 'hard': 2.3}
RATING = {'easy': 2, 'normal': 4, 'hard': 7}
CRAB, MONSTER = 'fm-groovecrab', 'fm-monster'
# el pulso de la cámara por secciones: (compás desde 1, cada cuántos tiempos, fuerza)
BOP = [(1, 4, 1.0), (25, 2, 1.0), (41, 4, 1.0), (49, 2, 1.2), (53, 1, 1.2), (57, 1, 1.5), (73, 1, 1.3), (89, 4, 1.0)]
MOD = os.path.expanduser('~/Descargas/funkin-vslice/mods/flappymonster')
MS = lambda b, st: round(M.tv(b, st) * 1000, 3)


def hook_len():
    """(compás, semicorchea) → semicorcheas que dura la nota del gancho en D"""
    out = {}
    for b in M.HOOK_BARS:
        for _, st, n, d in M.GM.W.P(b, M.GM.HOOK[(b - M.HOOK_BARS[0]) % 8]): out[(b, st)] = d
    return out


def notes(diff):
    HL = hook_len()
    out, cnt = [], collections.Counter()
    for b, st, lane, n, d, vl in M.chart_notes(diff):
        who = M.PARTS[b]
        sides = {'crab': (4,), 'monster': (0,), 'duo': (0, 4)}[who]
        hold = HL.get((b, st), 0) if b in M.HOOK_BARS else 0
        for off in sides:
            nt = {'t': MS(b, st), 'd': lane + off}
            if hold >= 2: nt['l'] = round(hold * M.S16 * 1000, 3)
            out.append(nt)
            cnt['opponent' if off else 'player'] += 1
            if hold >= 2: cnt['long'] += 1
    return sorted(out, key=lambda x: (x['t'], x['d'])), cnt


# LA CÁMARA, con los eventos del propio FNF (el script del escenario ya no la toca: era lento y la dejaba en negro): al
# cambiar quien canta, FocusCamera (al cangrejo, al monstruo o, en los dúos, a un punto entre los dos — la "middle camera" del
# port de Sonic.exe —) y ZoomCamera (más abierta en los dúos). DUO: el punto medio de groove_fnf_stage.py (cangrejo x 845,
# monstruo x 1490, suelo y 960)
DUO = (1167, 790)
ZOOM = {'crab': 1.3, 'monster': 1.6, 'duo': 1.05}                  # (1,12 / 1,35 / 0,92: el monstruo se veía pequeño)


def events():
    ev, last = [], None
    for b in range(1, 93):
        who = M.PARTS[b]
        if who == last: continue
        last = who
        t = MS(b, 0) if b > 1 else 0
        if who == 'crab': ev.append({'t': t, 'e': 'FocusCamera', 'v': {'char': 1}})
        elif who == 'monster': ev.append({'t': t, 'e': 'FocusCamera', 'v': {'char': 0}})
        elif not TEST: ev.append({'t': t, 'e': 'FocusCamera', 'v': {'char': -1, 'x': DUO[0], 'y': DUO[1]}})
        if not TEST:
            ev.append({'t': t, 'e': 'ZoomCamera', 'v': {'zoom': ZOOM[who], 'duration': 8, 'mode': 'stage', 'ease': 'expo', 'easeDir': 'Out'}})
    for b, rate, k in BOP:
        ev.append({'t': MS(b, 0), 'e': 'SetCameraBop', 'v': {'rate': rate, 'intensity': k}})
    return sorted(ev, key=lambda e: e['t'])


def title():
    """el título de la semana en el Story Mode (como storymenu/titles/week6.png, ~360x90): GROOVE CRAB en la letra del juego
    (PressStart2P, a su tamaño de 8 px), blanca con contorno oscuro, a ×4"""
    from PIL import Image, ImageDraw, ImageFont
    font = ImageFont.truetype(os.path.join(M.ROOT, 'assets/fonts/PressStart2P.ttf'), 8)
    text = 'GROOVE CRAB'
    w = int(font.getlength(text)) + 4
    im = Image.new('RGBA', (w, 12), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
        d.text((2 + dx, 2 + dy), text, font=font, fill=(24, 20, 38, 255))
    d.text((2, 2), text, font=font, fill=(255, 255, 255, 255))
    os.makedirs(os.path.join(MOD, 'images/storymenu/titles'), exist_ok=True)
    im.resize((w * 4, 12 * 4), Image.NEAREST).save(os.path.join(MOD, 'images/storymenu/titles/groove.png'))


def skeleton():
    """lo mínimo para que V-Slice cargue el mod: sus datos y una semana con la canción (Story Mode y Freeplay)"""
    meta = {'title': 'FlappyMonster - Groove', 'description': 'The Groove Crab duel from FlappyMonster.',
            'contributors': [{'name': 'FlappyMonster', 'role': 'Everything'}], 'api_version': '0.8.6', 'mod_version': '0.1.0',
            'license': 'Personal use only'}
    json.dump(meta, open(os.path.join(MOD, '_polymod_meta.json'), 'w'), indent=1)
    os.makedirs(os.path.join(MOD, 'data/levels'), exist_ok=True)
    title()
    # la franja del Story Mode: el cangrejo y el monstruo bailando (sus atlas de personaje: tools/fnf/groove_fnf_chars.py); al
    # elegir la semana, el monstruo canta (singUP). En el fondo amarillo de FNF: el monstruo es casi negro. (isPixel multiplica la
    # escala por 6, como a los personajes pixel)
    dance = lambda pre: [{'name': 'danceLeft', 'prefix': f'{pre}danceLeft instance 1', 'frameRate': 24},
                         {'name': 'danceRight', 'prefix': f'{pre}danceRight instance 1', 'frameRate': 24}]
    props = [
        {'assetPath': 'characters/fm-groovecrab', 'scale': 1.6 / 6, 'isPixel': True, 'offsets': [-20, -120], 'animations': dance('')},
        {'assetPath': 'characters/fm-monster', 'scale': 1.6 / 6, 'isPixel': True, 'offsets': [220, 220],
         'animations': dance('') + [{'name': 'confirm', 'prefix': 'singUP instance 1', 'frameRate': 24}]},
    ]
    level = {'version': '1.0.0', 'name': 'GROOVE CRAB', 'titleAsset': 'storymenu/titles/groove', 'visible': True, 'props': props,
             'background': '#F9CF51', 'songs': [SONG]}
    json.dump(level, open(os.path.join(MOD, 'data/levels/flappymonster.json'), 'w'), indent=1)
    print(f'  esqueleto del mod en {MOD}')


def main():
    os.makedirs(OUT, exist_ok=True)
    chart = {'version': '2.0.0', 'scrollSpeed': SPEED, 'events': events(), 'notes': {}, 'generatedBy': 'tools/fnf/groove_fnf_chart.py'}
    for fnf, game in DIFFS.items():
        chart['notes'][fnf], c = notes(game)
        print(f'  {fnf:6s} ({game}): {len(chart["notes"][fnf])} notas — cangrejo {c["opponent"]}, monstruo {c["player"]}, largas {c["long"]}')
    meta = {
        'version': '2.2.4', 'songName': 'Groove', 'artist': 'FlappyMonster', 'charter': 'FlappyMonster', 'offsets': {},
        'playData': {
            'songVariations': [], 'difficulties': list(DIFFS),
            'characters': {'player': MONSTER, 'girlfriend': '', 'opponent': CRAB,
                           'playerVocals': [MONSTER], 'opponentVocals': [CRAB]},
            'stage': 'school' if TEST else 'groove-stage', 'noteStyle': 'flappymonster', 'ratings': RATING, 'album': '',
        },
        'generatedBy': 'tools/fnf/groove_fnf_chart.py',
        'timeChanges': [{'t': 0, 'b': 0, 'bpm': M.BPM, 'bt': [4, 4, 4, 4]}],
    }
    json.dump(chart, open(os.path.join(OUT, f'{SONG}-chart.json'), 'w'), indent=1)
    json.dump(meta, open(os.path.join(OUT, f'{SONG}-metadata.json'), 'w'), indent=1)
    if os.environ.get('INSTALL'): skeleton()
    os.makedirs(os.path.join(MOD if os.environ.get('INSTALL') else OUT, 'data/groove'), exist_ok=True)
    json.dump([{'crab': 'c', 'monster': 'm', 'duo': 'd'}[M.PARTS[b]] for b in range(1, 93)],
              open(os.path.join(MOD if os.environ.get('INSTALL') else OUT, 'data/groove/parts.json'), 'w'))
    cams = sum(1 for e in chart['events'] if e['e'] == 'FocusCamera')
    print(f'  eventos: {cams} de cámara, {len(BOP)} de pulso; {M.BPM} BPM → {OUT}')


if __name__ == '__main__':
    main()
