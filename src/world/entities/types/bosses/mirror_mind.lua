-- Jefe EL REFLEJO (types/bosses/mirror_mind.lua): la ÚLTIMA pelea con el Espejo, dentro de su mente (el usuario,
-- 2026-12-17: "Al otro lado", justo después del nivel de la Mente del Espejo, y el espejo queda ROTO;
-- docs/design/mente-del-espejo-jefe.md, docs/bosses/mirror_mind.md). Completamente distinto del Espejo de siempre:
--   1. NO SE MUEVE SOLO: el suelo de la arena es un CRISTAL (una fila de casillas) y el Reflejo vive DEBAJO, boca abajo,
--      con los colores invertidos: es siempre el reflejo del jugador más cercano a través del cristal (la misma columna,
--      la altura al revés: si el jugador salta, él baja; en una plataforma alta, él va hondo). Lleva su pose, espejada.
--   2. SE LE DAÑA CON TUS MOVIMIENTOS: su mitad (la de abajo) tiene PINCHOS en sitios y hondos distintos
--      (`spots1..3`: uno por golpe y fase; colgando bajo el cristal o más abajo). Si su cuerpo toca uno, recibe un golpe,
--      el cristal se agrieta donde estaba y ESE pincho se rompe (cada uno sirve una vez). Nada de pisotones: tocarlo no
--      se puede (está al otro lado del cristal).
--   3. SU ATAQUE, LA MANO: marca en el cristal, bajo el jugador, una grieta que parpadea (aviso, WARN s, chasquido) y
--      sale por ella una COLUMNA DE ESTÁTICA hacia arriba (1 casilla de ancho, 3 de alto, UP s): 1 de vida y un empujón.
--      Se esquiva apartándose. Cada fase, más a menudo; en la 3.ª, de dos en dos.
--   4. FASES (por vida, 3 golpes cada una con 9 de vida): al cambiar, sus pinchos se recolocan (los que quedaban se
--      deshacen en estática) y la mano se acelera.
--   5. ENTRADA (genérica de Boss, INTRO s): aparece bajo el cristal desde la estática. MUERTE propia ('dying_shatter'):
--      el cristal se ROMPE entero (grietas por todo, trozos), el Reflejo se deshace en estática, las caras de la sala
--      se DESTAPAN (level.mmUncovered: sin cuadros negros) y libera la zona; el espejo queda roto.
--   6. MÚSICA: la del nivel es silencio; durante la pelea suena `mente_espejo_jefe` (la versión tensa de la Mente del Espejo
--      con el tema del héroe de la pelea original de puente: tools/music/tema_him_jefe.py; musicOverride); después, silencio.
-- Un jugador (el nivel no se lista en línea); la simulación no toca love.graphics.
local Entity      = require 'src/world/entities/base/Entity'
local Boss        = require 'src/world/entities/base/Boss'
local SpriteStrip = require 'src/fx/SpriteStrip'
local PS          = require 'src/player/PlayerSprite'
local TileCodec   = require 'src/world/tiles/TileCodec'
local DS          = require 'src/player/DamageSource'

local MM = Entity.extend(Boss, { hitbox = { outerW = 0.6, outerH = 0.9, innerW = 0.5, innerH = 0.8 } })
MM.hurtSound   = 'glassHit'
MM.introLength = 3.2
MM.wantsLevel  = true
MM.INV_TIME    = 1.6

MM.WARN, MM.UP, MM.REACH = 1.0, 0.7, 3          -- la mano: aviso, columna arriba (s), alto (casillas)
MM.EVERY = { 4.0, 3.0, 2.3 }                    -- s entre manos, por fase
MM.PAIR  = { false, false, true }               -- de dos en dos
MM.SHATTER, MM.RELEASE = 3.2, 1.8               -- la muerte: lo que dura, y cuándo suelta la zona

local DEATH = { dying_shatter = true }

-- (la caja de su cuerpo es la del jugador: se dibuja con su sprite)
function MM.loadAssets() PS.clip('idle') end
function MM.sizePx() return 9 * PLAYER_SCALE, 16 * PLAYER_SCALE end

function MM:initBoss()
    self.glassRow = self.props.glassRow ~= 0 and self.props.glassRow or (self.row - 2)
    self.hands, self.cracks, self.spots = {}, {}, {}
    self.phase, self.handT, self.facing, self.frame = 1, 0, 1, 3
end

function MM:glassTop() return (self.glassRow - 1) * TILE_PX end
function MM:glassBottom() return self.glassRow * TILE_PX end

function MM:bossPhase() return self.phase or 1 end
function MM:musicOverride() return (self:inFight() or self:inIntro()) and 'mente_espejo_jefe' or nil end   -- (la versión tensa, con el tema del héroe)

-- ── El reflejo: su sitio sale del jugador ────────────────────────────────────────────────────────────────────────
function MM:reflect(level)
    local pa = self:nearestPlayer(level)
    if not pa then return end
    self.x = pa.x
    self.y = self:glassTop() + self:glassBottom() - pa.y
    self.facing = pa.facing or 1
    self.frame = pa.frame or 3
end

-- ── Sus pinchos (los de la fase: casillas de su mitad con pinchos que salen del suelo o cuelgan del cristal) ──────
local UP_SPIKES   = { [3] = { present = true, dir = TileCodec.DIR_UP }, [4] = { present = true, dir = TileCodec.DIR_UP } }
local DOWN_SPIKES = { [1] = { present = true, dir = TileCodec.DIR_DOWN }, [2] = { present = true, dir = TileCodec.DIR_DOWN } }
function MM:placeSpots(level, n)
    for _, s in ipairs(self.spots) do level:setTileRaw(s.col, s.row, 0); Entity.emitFx('smoke', (s.col - 0.5) * TILE_PX, (s.row - 0.5) * TILE_PX) end
    self.spots = {}
    for _, p in ipairs(self.props['spots' .. n] or {}) do
        local hanging = p.row == self.glassRow + 1
        level:setTileRaw(p.col, p.row, TileCodec.encode(0, false, hanging and DOWN_SPIKES or UP_SPIKES))
        self.spots[#self.spots + 1] = { col = p.col, row = p.row }
    end
end

-- ¿Su cuerpo toca uno de sus pinchos? → el pincho (se rompe al dañarle)
function MM:touchedSpot()
    local b = self:getOuterBounds()
    for i, s in ipairs(self.spots) do
        local x0, y0 = (s.col - 1) * TILE_PX, (s.row - 1) * TILE_PX
        local hanging = s.row == self.glassRow + 1
        local sy0, sy1 = hanging and y0 or y0 + TILE_PX / 2, hanging and y0 + TILE_PX / 2 or y0 + TILE_PX
        if b.x < x0 + TILE_PX - 6 and b.x + b.w > x0 + 6 and b.y < sy1 and b.y + b.h > sy0 then return i end
    end
    return nil
end

-- ── La mano ──────────────────────────────────────────────────────────────────────────────────────────────────────
local handId = 0
function MM:spawnHand(x)
    handId = handId + 1
    self.hands[#self.hands + 1] = { id = handId, x = x, t = 0 }
    Sound.play('mirrorSkip')
end
function MM:handBox(h)
    return { x = h.x - TILE_PX / 2 + 6, y = self:glassTop() - MM.REACH * TILE_PX, w = TILE_PX - 12, h = MM.REACH * TILE_PX }
end
function MM:updateHands(dt, level)
    for i = #self.hands, 1, -1 do
        local h = self.hands[i]
        local was = h.t
        h.t = h.t + dt
        if was < MM.WARN and h.t >= MM.WARN then Sound.play('mirrorFake'); Entity.emitFx('shake_small', h.x, self:glassTop()) end
        if h.t >= MM.WARN and h.t < MM.WARN + MM.UP then
            local hb = self:handBox(h)
            for _, pa in ipairs(level.players or {}) do
                if not pa.dying and not pa:isInvulnerable() and Boss.overlap(pa:getOuterBounds(), hb) then
                    -- (1 de vida y un empujón hacia fuera; la fuente: su estática — `shock` —, para el aviso de la muerte)
                    local src = DS.of(self, 'shock')
                    Boss.strike(pa, { 1, 300, -420, 0.25, 0 }, (pa.x >= h.x) and 1 or -1, src)
                end
            end
        end
        if h.t >= MM.WARN + MM.UP then table.remove(self.hands, i) end
    end
end

-- ── La pelea ─────────────────────────────────────────────────────────────────────────────────────────────────────
function MM:rollStart(r) self.handT = r(1.5, 2.5) end
function MM:onFightStart(n)
    self.phase = 1
    if self.levelRef then self:placeSpots(self.levelRef, 1) end
    self.state, self.deadTimer = 'fight', 0
end

function MM:updateBoss(dt, level)
    self.levelRef = self.levelRef or level
    self.deadTimer = self.deadTimer + dt
    self:reflect(level)
    if DEATH[self.state] then return self:updateShatter(dt, level) end
    if not self:inFight() then return end
    -- sus pinchos: si los toca, golpe
    if self.inv <= 0 then
        local i = self:touchedSpot()
        if i then
            local s = table.remove(self.spots, i)
            level:setTileRaw(s.col, s.row, 0)
            Entity.emitFx('mirror_shards', (s.col - 0.5) * TILE_PX, (s.row - 0.5) * TILE_PX)
            self:damage(1, 'mirror')
        end
    end
    -- (si se le acaban los pinchos sin pasar de fase — más vida en otra dificultad —, vuelven al rato)
    if #self.spots == 0 then
        self.refillT = (self.refillT or 0) + dt
        if self.refillT >= 1.2 then self.refillT = 0; self:placeSpots(level, self.phase) end
    end
    -- la mano
    self.handT = self.handT - dt
    if self.handT <= 0 then
        local pa = self:nearestPlayer(level)
        if pa then
            self:spawnHand(pa.x)
            if MM.PAIR[self.phase] then
                local zx0, zx1 = self:zoneBounds()
                local dx = (pa.x < (zx0 + zx1) / 2) and 3 * TILE_PX or -3 * TILE_PX
                self:spawnHand(pa.x + dx)
            end
        end
        self.handT = MM.EVERY[self.phase] or 3
    end
    self:updateHands(dt, level)
end

function MM:onDamaged(n, kind)
    self.cracks[#self.cracks + 1] = { x = self.x, k = #self.cracks % 3 + 1 }
    -- (la fase: 3 golpes cada una con la vida de siempre; al cambiar, sus pinchos se recolocan)
    local per = math.max(1, math.floor(self.hpMax / 3 + 0.5))
    local ph = math.min(3, 1 + math.floor((self.hpMax - self.hp) / per))
    if ph ~= self.phase and self.hp > 0 then
        self.phase = ph
        self.hands = {}
        self:placeSpots(self.levelRef, ph)
        Sound.play('mirrorWarp')
    end
end

-- ── La muerte: el cristal se rompe ───────────────────────────────────────────────────────────────────────────────
function MM:isActive() return Boss.isActive(self) and not DEATH[self.state] end
function MM:isDying() return DEATH[self.state] == true or Boss.isDying(self) end
function MM:releasesZone() return (DEATH[self.state] and self.deadTimer >= MM.RELEASE) or self.state == 'dead' end
function MM:defeat()
    self.hp, self.inv = 0, 0
    self.state, self.deadTimer = 'dying_shatter', 0
    self.hands = {}
    if self.levelRef then
        self:placeSpots(self.levelRef, 0)                              -- (sus pinchos se deshacen)
        self.levelRef.mmUncovered = true                               -- (las caras se destapan: src/fx/MirrorMarks)
    end
    Sound.play('glassRise')
end
function MM:updateShatter(dt, level)
    if math.floor((self.deadTimer - dt) / 0.25) < math.floor(self.deadTimer / 0.25) and self.deadTimer < 2.2 then
        local zx0, zx1 = self:zoneBounds()
        Entity.emitFx('mirror_shards', zx0 + math.random() * (zx1 - zx0), self:glassTop() + TILE_PX / 2)
        Sound.play('glassHit', 0.8 + math.random() * 0.4)
    end
    if self.deadTimer >= MM.SHATTER then self.state, self.alive = 'dead', false end
end

-- nada lo toca: está al otro lado del cristal
function MM:interact(pa) return nil end
function MM:isSolidBody() return false end
function MM:canBeKnocked() return false end
function MM:debugBoxes()
    local out = {}
    for _, h in ipairs(self.hands) do if h.t >= MM.WARN then out[#out + 1] = self:handBox(h) end end
    return out
end

-- ── Entrada ──────────────────────────────────────────────────────────────────────────────────────────────────────
function MM:introFocus() local zx0, zx1, zy0, zy1 = self:zoneBounds(); return (zx0 + zx1) / 2, (zy0 + zy1) / 2 end
function MM:onIntroStart(level, players) self.levelRef = level; Sound.play('mirrorAppear') end
function MM:updateIntro(dt, level, t) self:reflect(level); end

-- ── Red (solo un jugador; lo mínimo para que un cliente lo dibuje igual) ──────────────────────────────────────────
function MM:netPackExtra()
    local out = { self.phase or 1, self.facing or 1, self.frame or 3, #self.cracks, #self.hands }
    for _, c in ipairs(self.cracks) do out[#out + 1] = math.floor(c.x) end
    for _, h in ipairs(self.hands) do out[#out + 1] = math.floor(h.x); out[#out + 1] = math.floor(h.t * 100) end
    return out
end
function MM:netApplyExtra(a, b)
    self.phase, self.facing, self.frame = b[1] or 1, b[2] or 1, b[3] or 3
    local nc, nh, k = b[4] or 0, b[5] or 0, 6
    self.cracks = {}
    for i = 1, nc do self.cracks[i] = { x = b[k], k = (i - 1) % 3 + 1 }; k = k + 1 end
    self.hands = {}
    for i = 1, nh do self.hands[i] = { x = b[k], t = (b[k + 1] or 0) / 100, id = i }; k = k + 2 end
end

-- ── Dibujo ───────────────────────────────────────────────────────────────────────────────────────────────────────
local crackStrip, markStrip, tearStrip, invShader
local function art()
    if crackStrip == nil then
        local function L(p, w) local ok, s = pcall(SpriteStrip.load, p, w); return ok and s or false end
        crackStrip = L('assets/images/fx/mirror/glass_crack-Sheet.png', 32)
        markStrip  = L('assets/images/fx/mirror/glass_mark-Sheet.png', 16)
        tearStrip  = L('assets/images/fx/mirror/tear_tall-Sheet.png', 12)
    end
end
local function frameOf(s, t) return math.floor(t * 12) % s.count + 1 end
local function drawStrip(s, f, x, y, sx, sy, a)
    if not s then return end
    love.graphics.setColor(1, 1, 1, a or 1)
    love.graphics.draw(s.images and s.images[f] or s.image, s.quads[f], x, y, 0, sx, sy)
end

function MM:render(camX, camY)
    art()
    local now = love.timer.getTime()
    local gy = math.floor(self:glassTop() - camY)
    local S = 4
    -- las grietas del cristal (y en la muerte, por todo el cristal)
    if crackStrip then
        for _, c in ipairs(self.cracks) do
            drawStrip(crackStrip, c.k, math.floor(c.x - camX - 16 * S), gy, S, S, 0.95)
        end
        if DEATH[self.state] or self.state == 'dead' then
            local zx0, zx1 = self:zoneBounds()
            local n = math.floor((zx1 - zx0) / (32 * S))
            local shown = math.min(n, math.floor(n * self.deadTimer / 1.6))
            for i = 0, shown do drawStrip(crackStrip, i % 3 + 1, math.floor(zx0 + i * 32 * S - camX), gy, S, S, 1) end
        end
    end
    -- la mano: la grieta que avisa y la columna de estática
    for _, h in ipairs(self.hands) do
        local hx = math.floor(h.x - camX)
        if h.t < MM.WARN then
            if markStrip then drawStrip(markStrip, math.floor(now * 10) % markStrip.count + 1, hx - 8 * S, gy, S, S, 0.6 + 0.4 * math.abs(math.sin(now * 14))) end
        elseif tearStrip then
            local u = math.min(1, (h.t - MM.WARN) / 0.12)
            local hgt = MM.REACH * TILE_PX * u
            drawStrip(tearStrip, frameOf(tearStrip, now), hx - TILE_PX / 2, math.floor(gy - hgt), TILE_PX / tearStrip.w, hgt / tearStrip.h, 0.95)
        end
    end
    -- el Reflejo: el sprite del jugador, boca abajo y con los colores invertidos
    if self.state == 'dormant' and self.zone and not EDITOR_VIEW then return end
    local a = 1
    if self.state == 'intro' then a = math.min(1, (self.deadTimer or 0) / (MM.introLength * 0.8)) end
    if DEATH[self.state] then a = math.max(0, 1 - self.deadTimer / 1.4) end
    if self:flashRed() then a = a * (math.floor(now * 16) % 2 == 0 and 0.35 or 1) end
    if a <= 0 then return end
    invShader = invShader == nil and (require('src/fx/Shaders').get('invert') or false) or invShader
    if invShader then love.graphics.setShader(invShader) end
    love.graphics.setColor(1, 1, 1, a)
    local f = PS.recOf(self, self.frame or 3)
    PS.draw(f, math.floor(self.x - camX), math.floor(self.y - camY), 0, PLAYER_SCALE * (self.facing or 1), -PLAYER_SCALE, f.w / 2, f.h / 2)
    love.graphics.setShader()
    love.graphics.setColor(1, 1, 1, 1)
end

local G = 'El Reflejo'
return {
    name = 'mirror_mind', label = 'El Reflejo (Mente del Espejo)', category = 'Jefes',
    description = 'La última pelea con el Espejo, dentro de su mente: vive bajo un suelo de cristal y es tu reflejo. '
               .. 'Se le daña llevándolo, con tus movimientos, a los pinchos de su lado; su mano de estática sale por '
               .. 'el cristal donde estás (se avisa con una grieta). Al final el cristal se rompe.',
    class = MM,
    boss = { title = 'EL REFLEJO' },
    faceBox = { 0, 0.2, 0.8, 0.45 },              -- (boca abajo: la cara, abajo; src/fx/MirrorMarks)
    alwaysMark = true,
    hide = Boss.HIDE,
    defaults = { points = 30 },
    props = Boss.props({ hp = 9, hpPerPlayer = 0 }, {
        { key='glassRow', kind='int', label='Fila del cristal (0 = dos por encima de él)', group=G, default=0, min=0, max=200,
          help='Colócalo DOS filas bajo el cristal: justo debajo, su cuerpo tocaría el cristal y quedaría enterrado' },
        { key='spots1', kind='points', label='Sus pinchos, fase 1', group=G, min=1, max=8,
          default=function(d) return { { col = d.col, row = d.row } } end,
          help='Casillas de SU mitad (bajo el cristal). Justo debajo del cristal cuelgan; más abajo salen del suelo' },
        { key='spots2', kind='points', label='Sus pinchos, fase 2', group=G, min=1, max=8,
          default=function(d) return { { col = d.col, row = d.row + 2 } } end },
        { key='spots3', kind='points', label='Sus pinchos, fase 3', group=G, min=1, max=8,
          default=function(d) return { { col = d.col, row = d.row + 4 } } end },
    }),
    editor = { sprite = 'assets/images/player/monstrito3.png', invert = true },
}
