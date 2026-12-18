-- src/states/adventure/MirrorIntro.lua
-- LA INTRO DE LA MENTE DEL ESPEJO (el usuario, 2026-12-17; docs/design/mente-del-espejo.md): en un nivel con `mirror`,
-- EN LUGAR de la tarjeta de presentación y la cuenta atrás. Toda la pantalla empieza cubierta de ESTÁTICA, que se
-- disipa mientras suena el principio de la música (que empieza con su propia estática de tocadiscos); debajo, la cámara
-- muy cerca del monstruo (el zoom de src/fx/CameraZoom.lua), que MIRA A LOS LADOS (perdido) y luego arriba; la cámara se
-- aleja y entonces se le da el control. El mundo, congelado mientras dura (como la cuenta atrás). Saltar la acorta: va
-- directo a alejarse (reintentar no obliga a verla entera). Un jugador; ni en la demo ni probando desde el editor.
-- EN LA PELEA AL REVÉS (un nivel con el rival del Espejo, `mirrorFoe`) NO hay intro (el usuario, 2026-12-18: fuera la
-- escena del Espejo ensayando ser el monstruo, 0.5.281-0.5.294): ni esta ni la tarjeta; solo la cuenta atrás.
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
function MirrorIntro.hasFoe(level)
    local ET = require 'src/world/entities/base/EntityTypes'
    for _, pl in ipairs(level.entities or {}) do
        local t = ET.get(pl.type)
        if t and t.class and t.class.mirrorFoe then return true end
    end
    return false
end

function MirrorIntro.new(state)
    if not state.level.mirror or state.demo or state.fromEditor or MirrorIntro.hasFoe(state.level) then return nil end
    local self = setmetatable({ st = state, t = 0 }, MirrorIntro)
    state.zoom:to(MirrorIntro.ZOOM, 0)
    return self
end

function MirrorIntro:update(dt)
    local st, p = self.st, self.st.player
    -- (saltarla: directo a alejarse. Antes se miraba el CRUCE de OUT con el tiempo de después del salto: caía justo en OUT,
    --  no lo cruzaba, la cámara no se alejaba y el zoom ×2,4 se quedaba para siempre — el usuario, desde el Juego Libre —)
    local OUT = MirrorIntro.OUT
    if self.t > 1.0 and self.t < OUT and Input.pressed('jump') then self.t = OUT end
    self.t = self.t + dt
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
