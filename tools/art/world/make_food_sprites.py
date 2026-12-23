#!/usr/bin/env python3
# tools/art/world/make_food_sprites.py — la COMIDA que cura, una por isla (assets/images/items/food_<isla>.png, 16x16 como
# la manzana del usuario, que es la de la pradera y NO se genera aquí): mapas de píxeles a mano, con el contorno
# azul oscuro de la manzana y la luz arriba a la izquierda.
#   costa      piña              fortaleza  muslo asado        nieve   polo de hielo
#   cueva      bayas luminosas   volcan     guindilla
#   valle      melocotón (la zona 1 de la campaña Flappy, el Valle de los Pilares: src/flappy/Zones.lua `food`)
#   pantano    seta (la zona 2 de la campaña Flappy, el Pantano), con un poco de musgo en el pie
#   desierto   higo chumbo (la zona 3 de la campaña Flappy, el Desierto), con su corona, sus espinas y la base verde
#   taiga      piñones (la zona 4 de la campaña Flappy, la Taiga): dos con su cáscara, uno pelado delante y una ramita
#   oceano     un coco partido, con su carne blanca (la zona 6 de la campaña Flappy, el Océano)
#   tundra     pescado helado (la zona 5 de la campaña Flappy, la Tundra), con la cola dentro de un trozo de hielo
#   python3 tools/art/world/make_food_sprites.py [--apply] [--only <id>]   (sin --apply: solo la vista previa en
#   FlappyMonster_pruebas/comida/; --only: escribe solo esa comida y no toca las demás)
import os, sys
from PIL import Image

ROOT = os.path.join(os.path.dirname(__file__), '..', '..', '..')
OUT = os.path.join(ROOT, 'assets', 'images', 'items')
O = '222034'          # el contorno de la manzana

FOODS = {
    'costa': (dict(o=O, G='99e550', g='37946e', Y='fbe35a', y='e8a82a', d='b8741c'), [
        "................", "................", ".......o.o......", "......oGoGo.....", ".....oGgGgGo....", "......ogGgo.....",
        ".....oooooo.....", "....oYyYyYdo....", "....oyYyYydo....", "....oYyYyYdo....", "....oyYyYddo....", ".....oyYddo.....",
        "......oooo......", "................", "................", "................"]),
    'fortaleza': (dict(o=O, B='eaa860', b='c47a34', d='8a4a20', w='f4ecdc'), [
        "................", "................", "................", "........oooo....", ".......oBbbbo...", "......oBbbbbdo..",
        "......obbbbbdo..", "......obbbbddo..", ".....oowbbddo...", "....owwooooo....", "...owwo.........", "...owo..........",
        "....o...........", "................", "................", "................"]),
    'nieve': (dict(o=O, C='f0fcff', c='8fe0ff', d='4aa6e0', s='dcb878'), [
        "................", "................", "......oooo......", ".....oCccdo.....", ".....oCccdo.....", ".....occcdo.....",
        ".....occcdo.....", ".....occcdo.....", ".....ocdddo.....", "......oooo......", "......osso......", "......osso......",
        ".......oo.......", "................", "................", "................"]),
    'cueva': (dict(o=O, P='d8fff8', p='5fe8dc', d='2a9aa8', G='99e550', g='37946e'), [
        "................", "................", ".......oo.......", "......oGgo......", "...ooo.oo.ooo...", "..oPppoooPppo...",
        "..opppo.opppo...", "..oppdoooppdo...", "...ooooooooo....", ".....oPppo......", ".....opppo......", ".....oppdo......",
        "......ooo.......", "................", "................", "................"]),
    'volcan': (dict(o=O, R='ff8a4a', r='e8382a', d='a01c1c', G='99e550', g='37946e'), [
        "................", "................", "..........oo....", ".........oGo....", "........oogo....", ".......oRro.....",
        "......oRrro.....", ".....oRrrdo.....", "....oRrrdo......", "....orrdo.......", "....ordo........", ".....oo.........",
        "................", "................", "................", "................"]),
    'valle': (dict(o=O, P='ffc8a0', p='f4945c', d='c8583a', G='99e550', g='37946e'), [
        "................", "................", "................", ".......gG.......", ".......g........", "......oooo......",
        ".....oPPppo.....", "....oPpppdpo....", "....oppppdpo....", "....oppppddo....", "....opppppdo....", ".....oppddo.....",
        "......oooo......", "................", "................", "................"]),
    'pantano': (dict(o=O, C='e0a86a', c='b46e3c', d='7a4224', w='f8ecd0', S='f4e8cc', s='c8b08a', G='99e550', g='37946e'), [
        "................", "................", "......oooo......", "....ooCCccoo....", "...oCCwCcccdo...", "..oCcCccccwcdo..",
        "..occcwcccccdo..", "..oddccccccddo..", "...ooddddddoo...", ".....oSSsso.....", ".....oSSsso.....", ".....oSSsso.....",
        "....oGgSsgGo....", ".....oooooo.....", "................", "................"]),
    'desierto': (dict(o=O, P='ff8ab8', p='e03a78', d='9c1c54', w='fff0c8', F='ffe27a', f='f0a83c', G='99e550', g='4a9a4e'), [
        "................", "................", ".....o.oo.o.....", "....oFoFfoFo....", "....ooffffoo....", "...oPPpppwpdo...",
        "...oPpppppddo...", "...oPwppppddo...", "...oppppppddo...", "...opppppwddo...", "...oppwppdddo...", "...ogppppdddo...",
        "....oGggggdo....", "......oooo......", "................", "................"]),
    'taiga': (dict(o=O, B='d89458', b='a45c30', d='6c3620', W='fff8e0', w='f4dca4', s='d0a060', G='99e550', g='37946e'), [
        "................", "................", ".......G.G......", "......g.Gg......", "...oo..gG..oo...", "..oBbo.gG.oBbo..",
        ".oBbbdogGoBbbdo.", ".obbbdoooobbbdo.", ".obbboWwoobbbdo.", ".obboWwwwobbddo.", ".oddoWwwwsoddo..", "..oooWwwwsooo...",
        "....oWwwsso.....", ".....ossso......", "......ooo.......", "................"]),
    'oceano': (dict(o=O, B='a86c40', b='7c4a30', d='563226', h='d09860', W='ffffff', w='e4eef6', s='b8cadc', c='9edcf0'), [
        "................", "................", "......ooooo.....", "....oohBBBboo...", "...ohBBhBBbbbo..", "..ohBBBBBBbbbdo.",
        "..oBBwwwwwwbbdo.", ".oBwwWWWWWWwwdo.", ".owWWccccccWWso.", ".owWccccccccWso.", ".oBwWWccccWWsdo.", "..obwwWWWWsssdo.",
        "...obbbsssdddo..", "....oobbdddoo...", "......ooooo.....", "................"]),
    'tundra': (dict(o=O, B='8fd0e8', b='4a94c4', d='2c6498', W='f4fcff', C='e0f8ff', c='a8e4f8', e='78c4e8', k='222034', p='f09a8c'), [
        "................", "................", "................", "...ooooo........", "..oBBBBboo......", ".oBWkBbbbbo.oooo",
        ".oBkkbbbbdboCCco", ".opBbbBbbbdCWcco", ".oobbBbbbbdCcceo", ".oWWbbbbbdoccceo", "..oWWWbbdo.ocCeo", "...ooooooo.oceeo",
        "............ooo.", "................", "................", "................"]),
}


def img(pal, rows):
    assert len(rows) == 16 and all(len(r) == 16 for r in rows), [len(r) for r in rows]
    im = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, ch in enumerate(row):
            if ch != '.':
                h = pal[ch]
                im.putpixel((x, y), (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), 255))
    return im


if __name__ == '__main__':
    made = {k: img(*v) for k, v in FOODS.items()}
    only = sys.argv[sys.argv.index('--only') + 1] if '--only' in sys.argv else None
    if only:
        made = {only: made[only]}
    prev = os.path.join(os.path.expanduser('~'), 'FlappyMonster_pruebas', 'comida')
    os.makedirs(prev, exist_ok=True)
    sheet = Image.new('RGBA', ((len(made) + 1) * 18 + 2, 20), (70, 100, 140, 255))
    sheet.alpha_composite(Image.open(os.path.join(OUT, 'apple.png')).convert('RGBA'), (2, 2))
    for i, k in enumerate(made):
        sheet.alpha_composite(made[k], (2 + (i + 1) * 18, 2))
    sheet.resize((sheet.width * 10, sheet.height * 10), Image.NEAREST).save(os.path.join(prev, 'vista_previa.png'))
    print('  vista previa:', os.path.join(prev, 'vista_previa.png'))
    if '--apply' in sys.argv:
        for k, im in made.items():
            im.save(os.path.join(OUT, 'food_%s.png' % k))
            print('  assets/images/items/food_%s.png' % k)
