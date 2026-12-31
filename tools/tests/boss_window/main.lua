-- tools/tests/boss_window — el INDICADOR de los jefes (docs/bosses/system.md § Can it be hurt now?): lo que se le enseña al jugador
-- es la verdad. Con cada jefe del juego, en su nivel, ya peleando:
--   dice        Boss:canHurt() dice lo mismo que pasa al darle: si es true, el golpe quita vida; si es false, no. En su
--               ventana, fuera de ella, recién golpeado (`inv`), dormido y en su entrada
--   ventana     Boss:hasWindow(): los que casi siempre aguantan los golpes (llevan la flecha) y los que no (solo la barra)
--   flechas     Boss:weakMarks(): una sobre él cuando se le puede dar y ninguna cuando no; el Sopladunas, también sobre sus copias
--               (si no, lo delataría); el Rey Gummy partido, sobre cada trozo que se puede golpear
--   sitio       las marcas (la flecha y lo que hay que usar) van FUERA de lo que señalan y enteras en pantalla, esté donde esté: en
--               una rejilla de cajas, y con cada jefe pegado arriba, en medio y abajo de la vista; en el límite no saltan de lado
--   encima      se dibujan en una pasada después de TODAS las entidades (SceneLayers.drawMarks), no con su jefe
--   rebota      saltar sobre un jefe que ahora no recibe daño lo avisa (`boss_block`), sin repetirlo en cada paso
--
--   tools/tests/run.sh boss_window   (CASE=<jefe>: solo ese)
io.stdout:setvbuf('no')
love.filesystem.setSymlinksEnabled(true)
require 'settings'
Sound = setmetatable({ play = function() end, playAt = function() end }, { __index = function() return function() end end })
Input = require('src/network/Protocol').newInputStub()
local json = require 'libs/json'
local Level = require 'src/world/level/Level'
local Entities = require 'src/world/entities/Entities'
local Interactions = require 'src/world/entities/base/Interactions'
local Difficulty = require 'src/core/Difficulty'
local BossZones = require 'src/world/systems/BossZones'
local PlayerAdventure = require 'src/player/PlayerAdventure'
local Entity = require 'src/world/entities/base/Entity'
local DT = 1 / 60

-- open = estados en los que se le puede dar; shut = en los que no. `prep(boss)` deja lo que ese estado necesita
local BOSSES = {
    { 'megacrabby', 'guarida_cangrejo_rey', open = { 'stuck' }, shut = { 'fight' } },
    { 'megacrabby_ice', 'glaciar_cangrejo', open = { 'stuck' }, shut = { 'fight' } },
    { 'megagloomy', 'gruta_lugubre', open = { 'dazzled' }, shut = { 'prowl' } },
    { 'giantpuffer', 'cala_resaca', open = { 'gasp' }, shut = { 'fight' } },
    { 'gianthopper', 'gruta_del_farol', open = { 'scared' }, shut = { 'fight' } },
    { 'giantscorpion', 'nido_del_escorpion', open = { 'stuck' }, shut = { 'fight' } },
    { 'groovecrab', 'isla_del_groove', open = { 'stunned' }, shut = { 'fight' } },
    { 'giantbeetle', 'templo_escarabajo', open = { 'flipped' }, shut = { 'fight' } },
    { 'carnqueen', 'jardin_de_la_reina', open = { 'stun' }, shut = { 'fight' } },
    { 'tifon', 'tejados_del_tifon', open = { 'stun' }, shut = { 'fight' } },
    { 'orrery', 'santuario_del_compas', open = { 'open' }, shut = { 'fight' } },
    { 'metrogolem', nil, open = { 'dazed' }, shut = { 'fight' } },
    { 'snowboss', 'lago_helado', open = { 'dizzy', 'frozen' }, shut = { 'fight' } },
    { 'miniboss1', 'fortaleza_malvada', open = { 'stuck' }, shut = { 'fight' } },
    { 'megagummy', 'reino_gummy', open = { 'dazed' }, shut = { 'fight' } },
    { 'netcopter', 'valle_redcoptero', always = true, open = { 'hover' } },
    { 'mirror', 'ruta_del_espejo', always = true, open = { 'fight' } },
    { 'swampsucker', 'pantano_chupacienagas', open = { 'choke' }, shut = { 'hover' }, prep = function(b) b.gas = 0 end },
    { 'sandblaster', 'desierto_sopladunas', open = { 'cool' }, shut = { 'hover', 'blow' }, prep = function(b) b.deadTimer = 1; b.copies = {} end },
    { 'pinechopper', 'taiga_talapinos', open = { 'jam' }, shut = { 'stand', 'saw' } },
    { 'icebreaker', 'tundra_rompehielos', open = { 'dazzled' }, shut = { 'stand', 'seek', 'ram' } },
    { 'armatoste', 'oceano_armatoste', open = { 'stalled' }, shut = { 'stand', 'volley', 'charge', 'suck', 'light', 'nets', 'logs', 'gale', 'flak', 'chain', 'swap', 'turn', 'd_idle', 'd_serve', 'd_dash', 'd_throw', 'd_spin', 'd_junk',
        'd_cross', 'd_spiral', 'd_curtain', 'd_storm_warn', 'd_storm', 'd_pant' } },
    -- (su segunda mitad: con un arma al rojo, esté haciendo lo que esté haciendo; un golpe a una no tapa a las otras: `free`)
    { 'armatoste', 'oceano_armatoste', tag = 'armatoste_rojo', free = true, open = { 'stand', 'volley', 'charge', 'raid', 'hang' }, shut = { 'chain', 'swap', 'turn', 'last' },
      prep = function(b) b.raging = true; if b.state ~= 'chain' and b.state ~= 'swap' and b.state ~= 'last' and b.state ~= 'turn' then b:heat(1) end end },
}

local fails = 0
local function check(case, ok, msg)
    print(('%-15s %s  %s'):format(case, ok and 'OK   ' or 'FALLA', msg))
    if not ok then fails = fails + 1 end
end

local function fight(name, file)
    local data
    if file then data = json.decode(love.filesystem.read('assets/levels/' .. file .. '.json'))
    else
        local tiles = {}
        for r = 1, 14 do tiles[r] = {}; for c = 1, 40 do tiles[r][c] = (r > 12) and 1 or 0 end end
        data = { name = 't', width = 40, height = 14, playerStart = { 6, 12 }, tiles = tiles, entities = { { type = name, col = 24, row = 12 } },
                 bossZones = { { id = 1, col = 3, row = 1, w = 34, h = 13 } } }
    end
    local level = Level.fromData(data)
    Difficulty.bind(level)
    local es, boss = {}, nil
    for _, pl in ipairs(level.entities) do es[#es + 1] = Entities.create(pl) end
    level.liveEntities, level.players = es, {}
    BossZones.newController(level, es)
    for _, e in ipairs(es) do
        if e.wantsLevel then e.levelRef = level end
        if e.def.name == name and not boss then boss = e end
    end
    boss.levelRef = level
    local z = boss.zone
    local pa = PlayerAdventure:new(z.x0 + 3 * TILE_PX, z.y1 - 2 * TILE_PX)
    pa.invT = 0
    level.players = { pa }
    boss:startFight(1)
    boss:update(DT, level)
    boss.hp, boss.hpMax = math.max(boss.hp, 6), math.max(boss.hpMax, 6)
    return level, es, boss, pa
end

local function hits(b, n)
    local hp = b.hp
    b:damage(n or 1, 'special')
    return b.hp < hp
end

local function run(def)
    local name, file = def[1], def[2]
    local wrong, n = {}, 0
    -- un estado cualquiera: lo que dice y lo que pasa
    local function probe(st, inv, want)
        local _, _, b = fight(name, file)
        b:enter(st); b.inv, b.ghost, b.hitDrop, b.hitOnce, b.hitThis, b.stunHits, b.phase = inv or 0, false, false, false, false, 0, b.phase
        if def.prep then def.prep(b) end
        local says, marks = b:canHurt(), #b:weakMarks()
        local did = hits(b)
        n = n + 1
        if says ~= did or did ~= want then wrong[#wrong + 1] = ('%s inv %.1f: dice %s, le hace daño %s (se esperaba %s)'):format(st, inv or 0, tostring(says), tostring(did), tostring(want)) end
        local wantMarks = (want and not def.always) and 1 or 0
        if marks ~= wantMarks then wrong[#wrong + 1] = ('%s: %d flechas, no %d'):format(st, marks, wantMarks) end
    end
    for _, st in ipairs(def.open) do probe(st, 0, true); probe(st, 0.5, def.free or false) end
    for _, st in ipairs(def.shut or {}) do probe(st, 0, false) end
    probe('dormant', 0, false); probe('intro', 0, false); probe('dying_hold', 0, false)
    local _, _, b = fight(name, file)
    if b:hasWindow() ~= not def.always then wrong[#wrong + 1] = 'hasWindow = ' .. tostring(b:hasWindow()) end
    check(def.tag or name, #wrong == 0, #wrong == 0 and ('%d estados: lo que dice es lo que pasa; %s'):format(n, def.always and 'siempre se le puede dar (sin flecha)' or 'con flecha solo cuando se le puede dar')
          or table.concat(wrong, '; '))
end

local function specials()
    -- el Chupaciénagas con gas dentro: el fuego sí le hace
    local _, _, s = fight('swampsucker', 'pantano_chupacienagas')
    s:enter('hover'); s.gas, s.inv = 1, 0
    local says = s:canHurt()
    check('gas', says and hits(s), 'el Chupaciénagas con gas dentro: se le puede dar=' .. tostring(says))
    -- el Sopladunas: la flecha, también sobre las copias
    local _, _, b = fight('sandblaster', 'desierto_sopladunas')
    b:setPost(1); b:enter('cool'); b.deadTimer, b.inv, b.copies = 1, 0, { { post = 2 }, { post = 4, fadeT = 0.1 } }
    check('copias', #b:weakMarks() == 2, ('el Sopladunas con una copia entera y otra deshaciéndose: %d flechas'):format(#b:weakMarks()))
    -- el Rey Gummy partido
    local lv, _, k = fight('megagummy', 'reino_gummy')
    k:startSplit(lv)
    for _ = 1, 600 do if k.state == 'parts' then break end; k:update(DT, lv) end
    for _, p in ipairs(k.parts) do p.st, p.inv = 1, 0 end
    local all, can = #k:weakMarks(), k:canHurt()
    k.parts[1].inv = 1
    local less = #k:weakMarks()
    for _, p in ipairs(k.parts) do p.inv = 1 end
    check('trozos', k.state == 'parts' and can and all == #k.parts and less == all - 1 and not k:canHurt() and #k:weakMarks() == 0,
          ('el Rey Gummy en %d trozos: %d flechas; con uno recién golpeado %d; con todos %d'):format(#k.parts, all, less, #k:weakMarks()))
    -- sitio
    local Fx = require 'src/fx/BossFx'
    local W, H, bad, n = 65, 60, {}, 0
    local function outside(x, y0, y1, half, prev, who)
        local mx, my, side = Fx.placeMark(x, y0, y1, half, W, H, 14, 20, prev)
        local w, h = W, H + 20
        if side == 'left' or side == 'right' then w, h = h, w end
        n = n + 1
        local hit = mx < x + half and mx + w > x - half and my < y1 and my + h > y0
        local off = my < Fx.MARK_TOP or my + h > WINDOW_H or ((side == 'up' or side == 'down') and (mx < 0 or mx + w > WINDOW_W))
        if hit or off then bad[#bad + 1] = ('%s (%.0f, %.0f-%.0f): %s %s'):format(who, x, y0, y1, side, hit and 'dentro' or 'fuera de la pantalla') end
        return side
    end
    for _, half in ipairs({ 30, 100, 190 }) do
        for _, tall in ipairs({ 60, 200, 340, 560 }) do
            for x = 100, WINDOW_W - 100, 90 do
                for y = -40, WINDOW_H - 60, 35 do for _, prev in ipairs({ false, 'up', 'down', 'left' }) do outside(x, y, y + tall, half, prev or nil, 'caja') end end
            end
        end
    end
    for _, def in ipairs(BOSSES) do
        if not def.always and def[2] then
            local _, _, bs = fight(def[1], def[2])
            if def.prep then def.prep(bs) end
            bs.state, bs.inv = def.open[1], 0
            local x, y0, y1, half = bs:markBox()
            if not (y1 and half and y1 > y0) then bad[#bad + 1] = def[1] .. ': sin caja' else
                for _, top in ipairs({ 0, 60, 110, 200, WINDOW_H - (y1 - y0) }) do outside(WINDOW_W / 2, top, top + y1 - y0, half, nil, def[1]) end
            end
        end
    end
    local prev, flips = nil, 0
    for i = 1, 600 do
        local top = 200 + math.sin(i / 20) * 20
        local side = select(3, Fx.placeMark(600, top, top + 250, 100, W, H, 14, 20, prev))
        if prev and side ~= prev then flips = flips + 1 end
        prev = side
    end
    check('sitio', #bad == 0 and flips <= 1, #bad == 0 and ('%d sitios: siempre fuera de lo que señala y en pantalla; meciéndose en el límite cambia de lado %d vez'):format(n, flips) or (#bad .. ': ' .. table.concat(bad, ' | ', 1, math.min(#bad, 5))))
    -- encima
    local SL, order = require 'src/world/level/SceneLayers', {}
    local lvm, esm, bm = fight('armatoste', 'oceano_armatoste')
    local rm = bm.renderMarks
    bm.renderMarks = function() order[#order + 1] = 'marcas' end
    bm.render = function() order[#order + 1] = 'jefe' end
    bm:renderLive(0, 0); SL.drawMarks(esm, 0, 0)
    bm.renderMarks = rm
    check('encima', table.concat(order, ' ') == 'jefe marcas', table.concat(order, ' → '))
    -- rebota
    local seen, real = 0, Entity.fx
    Entity.fx = function(kind) if kind == 'boss_block' then seen = seen + 1 end end
    local lvb, es, m, pa = fight('megacrabby', 'guarida_cangrejo_rey')
    local function land(st)
        m:enter(st); m.inv, m.hitDrop, seen = 0, false, 0
        for _ = 1, 6 do
            local ob = m:getOuterBounds()
            pa.x, pa.y, pa.prevY, pa.vy, pa.invT = m.x, ob.y + 4 - pa:getOuterBounds().h / 2, nil, 300, 0
            Interactions.run(pa, { m }, {})
        end
        return seen
    end
    local shut = land('fight')
    m.inv = 0
    for _ = 1, 40 do m:update(DT, lvb) end
    local again = land('fight')
    local open = land('stuck')
    Entity.fx = real
    check('rebota', shut == 1 and again == 1 and open == 0, ('saltarle encima 6 pasos seguidos: %d avisos con la coraza puesta; más tarde, otra vez %d; %d en su ventana'):format(shut, again, open))
end

function love.load()
    local only = os.getenv('CASE')
    for _, d in ipairs(BOSSES) do
        if not only or only == d[1] then
            local ok, err = pcall(run, d)
            if not ok then check(d[1], false, tostring(err)) end
        end
    end
    if not only then
        local ok, err = pcall(specials)
        if not ok then check('especiales', false, tostring(err)) end
    end
    print(fails == 0 and 'OK' or ('FALLA: %d'):format(fails))
    love.event.quit(fails == 0 and 0 or 1)
end
