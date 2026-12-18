-- src/states/adventure/MirrorIntro.lua
-- LA INTRO DE LA MENTE DEL ESPEJO (el usuario, 2026-12-17; docs/design/mente-del-espejo.md): en un nivel con `mirror`,
-- EN LUGAR de la tarjeta de presentación y la cuenta atrás. Toda la pantalla empieza cubierta de ESTÁTICA, que se
-- disipa mientras suena el principio de la música (que empieza con su propia estática de tocadiscos); debajo, la cámara
-- muy cerca del monstruo (el zoom de src/fx/CameraZoom.lua), que MIRA A LOS LADOS (perdido) y luego arriba; la cámara se
-- aleja y entonces se le da el control. El mundo, congelado mientras dura (como la cuenta atrás). Saltar la acorta: va
-- directo a alejarse (reintentar no obliga a verla entera). Un jugador; ni en la demo ni probando desde el editor.
-- EN LA PELEA AL REVÉS (`mirrorPlayer`: el jugador es el Espejo) otra escena (el usuario: «un vistazo a lo que hacía el
-- Espejo antes de que llegáramos»; antes salía el monstruo normal y al empezar se volvía el Espejo de la nada): el
-- Espejo, solo, ENSAYA SER EL MONSTRUO — mira a los lados, anda, salta, doble salto, ground pound, se mira arriba y se
-- ríe con un saltito —. Es su cuerpo de verdad con un mando de mentira (PRACTICE: s, qué hace), el resto del mundo
-- congelado. Luego la cámara se aleja y se le da el control, como en la otra.
--   local mi = MirrorIntro.new(state)     (nil si el nivel no la lleva)
--   mi:update(dt) → true mientras dura    mi:draw()  la estática, encima de la escena y sin HUD
local PS = require 'src/player/PlayerSprite'

local MirrorIntro = {}
MirrorIntro.__index = MirrorIntro

MirrorIntro.ZOOM     = 2.4
MirrorIntro.STATIC   = 0.8      -- estática entera
MirrorIntro.CLEAR    = 3.2      -- …hasta aquí se disipa
MirrorIntro.LOOKS    = { { 3.2, 1 }, { 3.9, -1 }, { 4.7, 1 }, { 5.3, -1 }, { 5.9, 'up' } }   -- (s, hacia dónde mira)
MirrorIntro.OUT      = 6.8      -- la cámara se aleja…
MirrorIntro.OUT_T    = 1.2      -- …en esto, y se da el control
-- El ensayo del Espejo (la pelea al revés): { s, qué, valor[, dura] }
MirrorIntro.PRACTICE = {
    { 2.0, 'look', 1 }, { 2.6, 'look', -1 },
    { 3.2, 'walk', -1, 0.45 },                                   -- unos pasos, como él
    { 4.0, 'press', 'jump' }, { 4.28, 'press', 'jump' },          -- salto y doble salto…
    { 4.62, 'press', 'crouch' },                                  -- …y su ground pound
    { 5.5, 'look', 'up' },                                        -- se mira (¿así es él?)
    { 6.1, 'laugh' }, { 6.15, 'press', 'jump' },                  -- y se ríe, con un saltito
}
MirrorIntro.PRACTICE_OUT = 7.0

function MirrorIntro.hasFoe(level)
    local ET = require 'src/world/entities/base/EntityTypes'
    for _, pl in ipairs(level.entities or {}) do
        local t = ET.get(pl.type)
        if t and t.class and t.class.mirrorFoe then return true end
    end
    return false
end

function MirrorIntro.new(state)
    if not state.level.mirror or state.demo or state.fromEditor then return nil end
    local self = setmetatable({ st = state, t = 0 }, MirrorIntro)
    state.zoom:to(MirrorIntro.ZOOM, 0)
    -- (el ensayo, solo donde está su rival — la pelea al revés —; en la Mente del Espejo, que también lleva `mirrorPlayer`
    --  desde 2026-12-18 — el usuario: el protagonista del nivel también es el Espejo —, la intro de siempre)
    if state.level.mirrorPlayer and MirrorIntro.hasFoe(state.level) then
        self.practice, self.ev, self.held, self.pressed = true, 1, {}, {}
        self.OUT = MirrorIntro.PRACTICE_OUT
    end
    return self
end

-- El ensayo: los sucesos que tocan, el cuerpo con el mando de mentira y la pose de mirar cuando está quieto
function MirrorIntro:updatePractice(dt)
    local p, lv = self.st.player, self.st.level
    local list = MirrorIntro.PRACTICE
    while list[self.ev] and self.t >= list[self.ev][1] do
        local e = list[self.ev]
        if e[2] == 'look' then self.pose = e[3]
        elseif e[2] == 'walk' then self.pose, self.walkDir, self.walkEnd = nil, e[3], e[1] + e[4]
        elseif e[2] == 'press' then self.pose = nil; self.pressed[e[3]] = true
        elseif e[2] == 'laugh' then Sound.play('mirrorLaugh'); p.puff = 1.15 end
        self.ev = self.ev + 1
    end
    self.held.move_left = self.walkDir == -1 and self.t < (self.walkEnd or 0)
    self.held.move_right = self.walkDir == 1 and self.t < (self.walkEnd or 0)
    local real, held, pressed = Input, self.held, self.pressed
    Input = setmetatable({
        pressed = function(a) local v = pressed[a]; pressed[a] = nil; return v == true end,
        down = function(a) return held[a] == true end,
    }, { __index = real })
    local ok, err = pcall(p.update, p, dt, lv)
    Input = real
    if not ok then error(err, 0) end
    if self.pose and p.onGround and not p.gpPhase and math.abs(p.vx) < 20 then
        if self.pose == 'up' then p.frame = PS.LOOK_UP else p.frame, p.facing = PS.LOOK_SIDE, self.pose end
    end
end

function MirrorIntro:update(dt)
    local st, p = self.st, self.st.player
    -- (saltarla: directo a alejarse. Antes se miraba el CRUCE de OUT con el tiempo de después del salto: caía justo en OUT,
    --  no lo cruzaba, la cámara no se alejaba y el zoom ×2,4 se quedaba para siempre — el usuario, desde el Juego Libre —)
    local OUT = self.OUT or MirrorIntro.OUT
    if self.t > 1.0 and self.t < OUT and Input.pressed('jump') then self.t = OUT end
    self.t = self.t + dt
    if self.practice then
        if self.t < OUT then self:updatePractice(dt) end
        if self.t >= OUT and not self.out then
            self.out = true
            st.zoom:to(1, MirrorIntro.OUT_T)
        end
        st.zoom:update(dt)
        st:updateCamera(dt)
        return self.t < OUT + MirrorIntro.OUT_T
    end
    -- mirar a los lados (y arriba al final): la pose y hacia dónde mira, en sus momentos
    local look = MirrorIntro.LOOKS[1][2]
    for _, k in ipairs(MirrorIntro.LOOKS) do if self.t >= k[1] then look = k[2] end end
    if self.t >= MirrorIntro.LOOKS[1][1] and self.t < MirrorIntro.OUT then
        if look == 'up' then p.frame = PS.LOOK_UP else p.frame, p.facing = PS.LOOK_SIDE, look end   -- (ojos a un lado)
    end
    if self.t >= MirrorIntro.OUT and not self.out then                    -- (la primera vez que se llega, como sea)
        self.out = true
        st.zoom:to(1, MirrorIntro.OUT_T)
        p.frame = 3
    end
    st.zoom:update(dt)
    st:updateCamera(dt)
    return self.t < MirrorIntro.OUT + MirrorIntro.OUT_T
end

-- La estática por encima de la escena (su alfa baja de 1 a 0 entre STATIC y CLEAR)
function MirrorIntro:draw()
    local u = (self.t - MirrorIntro.STATIC) / (MirrorIntro.CLEAR - MirrorIntro.STATIC)
    local a = 1 - math.max(0, math.min(1, u))
    a = a * a * (3 - 2 * a)
    if a > 0 then require('src/fx/MirrorMind').screenStatic(a) end
end

return MirrorIntro
