-- src/player/PlayerCollision.lua
-- PARTE de src/player/PlayerAdventure.lua: moverse y chocar con el nivel (bloques, plataformas, cuerpos sólidos, paredes de arena) y los pinchos.
-- La carga PlayerAdventure.lua con require(...)(PlayerAdventure, P): añade sus funciones a la tabla PlayerAdventure. P = lo que
-- antes eran locales del archivo y comparten las partes.

local StepUp = require 'src/world/level/StepUp'

return function(PlayerAdventure, P)
local fx, DIR_UP, DIR_DOWN, DIR_LEFT, DIR_RIGHT, OUTER_YOFF = P.fx, P.DIR_UP, P.DIR_DOWN, P.DIR_LEFT, P.DIR_RIGHT, P.OUTER_YOFF
local INNER_W, INNER_H = P.INNER_W, P.INNER_H

-- ── Colisión ──────────────────────────────────────────────────────────────────
-- Todo se consulta al nivel por TIPO de tile (colisión, hitbox, material); aquí
-- no se nombra ningún tile concreto.

-- Si el jugador (en el suelo) está apoyado SOLO sobre plataformas
-- traspasables, devuelve la Y de su cara superior; si algo no traspasable lo
-- sostiene (sólido, plataforma normal...), devuelve nil.
local DROP_OB = {}                                              -- (caja de trabajo: sin tablas nuevas por fotograma)
local function dropPlatformTop(pa, level)
    local ob    = pa:getOuterBounds(DROP_OB)
    local footY = ob.y + ob.h + 2
    -- (de pie en un CUERPO traspasable — un platillo de la Balanza: `oneway` + `dropThrough` —: su cara)
    local sb = pa.standBody
    if sb and sb.oneway and sb.dropThrough and sb.alive ~= false then return sb:getOuterBounds().y end
    local top
    for k = 1, 3 do                                             -- (izquierda, centro, derecha)
        local cx = (k == 1 and pa.x - pa.w/2 + 4) or (k == 2 and pa.x) or (pa.x + pa.w/2 - 4)
        local t = level:getDefAt(cx, footY)
        if t.collision == 'oneway' and t.dropThrough then
            top = math.floor(footY / TILE_PX) * TILE_PX + t.hitbox.y * TILE_PX
        elseif t.collision ~= 'none' then
            return nil
        end
    end
    return top
end

-- Comprueba si un pincho dado (dir, pos) realmente golpea al jugador
-- basado en la dirección: la punta debe apuntar hacia el centro del jugador
local function spikeHitsPlayer(spike, pb)
    -- Centro del jugador
    local pcx = pb.x + pb.w/2
    local pcy = pb.y + pb.h/2
    -- Centro del pincho
    local scx = spike.x + spike.w/2
    local scy = spike.y + spike.h/2

    if spike.dir == DIR_UP    then return pcy < scy   end   -- punta hacia arriba, jugador encima
    if spike.dir == DIR_DOWN  then return pcy > scy   end
    if spike.dir == DIR_LEFT  then return pcx < scx   end
    if spike.dir == DIR_RIGHT then return pcx > scx   end
    return true
end

-- ESCALONES BAJOS (src/world/level/StepUp.lua; el usuario, 2026-10-29: «cuando en frente tenga un escalón menor a cierta
-- altura, podrá pasarlo sin necesidad de saltar»). De pie y moviéndose de lado contra algo cuya cara de arriba está como
-- mucho STEP_MAX px por encima de los pies, con sitio encima, se sube a él sin perder velocidad.
-- 16 px: las casillas y los bloques pequeños tienen la cara de arriba cada 32 px, así que NINGÚN escalón hecho de
-- casillas cambia (un bloque pequeño, 32, y una casilla, 64, siguen pidiendo un salto: las paredes son paredes); solo
-- cuentan los desniveles "sueltos" entre un cuerpo que se mueve y el suelo (la cabina del teleférico queda 4 px bajo su
-- estación). Es ~1/5 del alto del monstruo (75 px). Una tabla de la Balanza apoyada en el suelo (24 px) o un Iceberg
-- vacío (≈19 px sobre el agua) siguen siendo un escalón de verdad: se salta o se empuja como antes.
PlayerAdventure.STEP_MAX = 16
-- Se SUBE cuando el borde de delante ya está STEP_FOOT px encima del escalón: los pies se apoyan en una casilla desde
-- que pisan 4 px de ella (el aterrizaje mira de x-hw+4 a x+hw-4); subido antes, se caía otra vez abajo. Mientras
-- tanto el escalón no le para (se mete esos px en su esquina, que no se ve).
local CHY_P, CHX_P = {}, {}   -- (puntos de choque de cada lado, reutilizados: se recorren enseguida)
local SPIKE_OB, SPIKE_L = {}, {}   -- (caja y pinchos del paso: reutilizados)
local OB_B = {}            -- (caja de un cuerpo sólido, rellenada al probarlo: sin basura por paso; solo lectura)
local OB_C = {}            -- (otra: la de los demás cuerpos al buscar sitio libre — D3, aplastado —)
local STEP_FOOT = 4
-- (lo que se subió se DIBUJA subiendo en unos fotogramas: `stepVis`, PlayerAdventure STEP_EASE / PlayerRender)

-- ¿Puede subir un escalón andando? En el suelo (y sin estar saltando), de pie, sin nadar, ni bajando por una plataforma,
-- ni en un ground pound, congelado, tragado o quieto en la entrada de un jefe.
function PlayerAdventure:canStepUp()
    return self.onGround and (self.vy or 0) >= 0 and not self.crouching and not self.inWater and not self.dropping
       and not self.gpPhase and (self.iceT or 0) <= 0 and not self.gulped and not self.frozen and not self.dying
end

-- Mover en TROZOS de como mucho MOVE_STEP px: a pocos FPS (dt hasta 0.05) un paso de 75 px (ground pound) metía los
-- pies en la celda de DEBAJO de un suelo de una casilla y se atravesaba. Tras chocar en un eje, ese eje ya no sigue
-- (no rompe dos bloques de cabeza ni empuja la pared otra vez). A 60 FPS (y en el servidor) es un solo trozo.
-- (corrección de esquinas: ¿solo un borde de la cabeza toca techo, el centro no, y corriéndose hasta CORNER_PX hacia el
-- otro lado ya no toca nada — ni con la cabeza ni de lado —? → cuánto correrse; si no, nil)
local CORNER_PX = 12
local function cornerNudge(level, x, top, foot, hw)
    local L, R = x - hw + 4, x + hw - 4
    if level:collisionAt(x, top) then return nil end
    local hitL, hitR = level:collisionAt(L, top) ~= nil, level:collisionAt(R, top) ~= nil
    if hitL == hitR then return nil end
    local dir = hitL and 1 or -1
    for d = 2, CORNER_PX, 2 do
        local nx = x + dir * d
        local free = not level:collisionAt(nx - hw + 4, top) and not level:collisionAt(nx + hw - 4, top)
        local side = nx + dir * hw
        if free and not level:collisionAt(side, top + 4) and not level:collisionAt(side, (top + foot) / 2)
           and not level:collisionAt(side, foot - 4) then
            return dir * d
        end
    end
    return nil
end

-- El «bonk» del cabezazo, UNA vez por contacto: algo que te aprieta contra el techo (aire, columnas de burbujas) chocaba
-- en cada paso y el sonido se repetía decenas de veces por segundo (el usuario, 2026-12-22). Cada choque renueva
-- BUMP_HOLD s; solo suena si en ese rato no hubo otro (saltos seguidos bajo un techo bajo sí suenan cada uno)
local BUMP_HOLD = 0.15
local function headBump(self)
    local quiet = (self.bumpHold or 0) > 0
    self.bumpHold = BUMP_HOLD
    if quiet then return end
    Sound.play('headBump')
    fx(self, 'bump', self.x, self:getOuterBounds().y)
end
PlayerAdventure.headBump = headBump

local MOVE_STEP = 30
function PlayerAdventure:moveSteps(level, dx, dy)
    local n = math.ceil(math.max(math.abs(dx), math.abs(dy)) / MOVE_STEP)
    if n <= 1 then return self:moveAndCollide(level, dx, dy) end
    local sx, sy = dx / n, dy / n
    for _ = 1, n do
        local vx0, vy0 = self.vx, self.vy
        self:moveAndCollide(level, sx, sy)
        if self.dying then return end
        if sx ~= 0 and self.vx == 0 and vx0 ~= 0 then sx = 0 end
        if sy ~= 0 and (self.vy == 0 or (vy0 > 0) ~= (self.vy > 0)) then sy = 0 end
        if sx == 0 and sy == 0 then return end
    end
end

-- ¿Cabe la cabeza con los pies en `foot`? Lo de un solo sentido que recoge unos pies que quedaron por DEBAJO de su cara
-- (ONEWAY_SNAP) no lo sube a un hueco donde no cabe: lo metía en el techo y, si era un cuerpo — un muro agrietado —, salía
-- por ENCIMA de él sin romperlo (2026-12-25; lo encontró level_solve; puzzle_rules techo_entero)
local ROOM_OB = {}
local function headFits(self, level, bodies, x, foot, hw, hh, chx)
    local top = foot - 2 * hh + 1
    for _, px in ipairs(chx) do if level:collisionAt(px, top) then return false end end
    for _, o in ipairs(bodies or {}) do
        if o.solidFull and not o.oneway and o ~= self and o.alive ~= false then
            local ob = o:getOuterBounds(ROOM_OB)
            if x + hw - 2 > ob.x and x - hw + 2 < ob.x + ob.w and top < ob.y + ob.h and top > ob.y then return false end
        end
    end
    return true
end

local NEAR_BODY = 256
function PlayerAdventure:moveAndCollide(level, dx, dy)
    local T      = TILE_PX
    -- Caja con la que choca: la de pie o, agachado, la baja (mismos pies)
    local yoff, hh = OUTER_YOFF * (self.sizeK or 1), self.h/2           -- (sizeK: power-up PEQUEÑO)
    if self.crouching then
        local ob = self:getOuterBounds(DROP_OB)
        hh = ob.h / 2
        yoff = ob.y + hh - self.y
    end
    local x, y   = self.x, self.y+yoff
    local hw     = self.w/2
    -- Choque de este paso contra un cuerpo sólido: { o, face, speed }. Cara
    -- del CUERPO que se tocó ('top', 'bottom', 'left', 'right') y velocidad
    -- con la que se llegó (los trampolines la usan para saber si rebotar).
    self.bodyHit = nil

    -- Cuerpos sólidos con los que choca (también los mira el escalón)
    local bodies
    if self.solidAgainst then bodies = self.solidAgainst(level)
    elseif not self:isInvulnerable() then bodies = level.solidBodies
    elseif level.solidBodies then
        -- Invulnerable: atraviesa a los jefes, pero no los objetos sólidos (morteros...)
        bodies = {}
        for _, o in ipairs(level.solidBodies) do if o.solidFull then bodies[#bodies+1] = o end end
    end

    if bodies and self.flight then                                   -- (lo que a este jugador lo deja pasar: la reja de salida)
        for _, o in ipairs(bodies) do
            if o.passes and o:passes(self) then
                local all = bodies
                bodies = {}
                for _, q in ipairs(all) do if not (q.passes and q:passes(self)) then bodies[#bodies + 1] = q end end
                break
            end
        end
    end

    -- (SOLO LOS CERCANOS: hay niveles con 80 cuerpos — Vía Estelar — y abajo se recorren tres veces por paso con todas sus reglas.
    --  Los que están a más de NEAR_BODY px de su caja, y de lo que se mueve en este paso, no cuentan para nada; con alguno
    --  «dentro» apuntado — `sepDir`: se olvida al dejar de solapar —, todos)
    local every, near = bodies, nil
    if bodies and #bodies > 8 and not (self.sepDir and next(self.sepDir)) then
        local n = 0
        near, self._nearBodies = self._nearBodies or {}, nil       -- (su lista, reutilizada; se devuelve al acabar)
        local gx, gy = hw + math.abs(dx) + NEAR_BODY, hh + math.abs(dy) + NEAR_BODY
        local xa, xb, ya, yb = x - gx, x + gx, y - gy, y + gy
        for i = 1, #bodies do
            local o = bodies[i]
            local b = o:getOuterBounds(OB_C)
            if o == self.rideBody or o == self.standBody or (b.x < xb and b.x + b.w > xa and b.y < yb and b.y + b.h > ya) then n = n + 1; near[n] = o end
        end
        for i = #near, n + 1, -1 do near[i] = nil end
        bodies = near
    end

    -- X: al chocar, pegarse al borde de la hitbox del tile
    x = x + dx
    -- (escalón bajo delante: primero se sube — StepUp —; así el paso de lado ya no choca con él)
    -- (lift: lo que sube en este paso; pend: escalón de esa altura en el que aún está entrando — STEP_FOOT —)
    local lift, pend = 0, 0
    if dx ~= 0 and self:canStepUp() then
        local dir = dx > 0 and 1 or -1
        local h, face = StepUp.lift(level, x - hw, x + hw, y - hh, y + hh, dir, PlayerAdventure.STEP_MAX,
                                    bodies, STEP_FOOT + 0.5, self, self.rideBody)
        if h and ((dir > 0) and (x + hw - face) or (face - (x - hw))) >= STEP_FOOT then
            lift = h
            y = y - lift
            self.stepVis = math.min(PlayerAdventure.STEP_MAX, math.max(self.stepVis or 0, lift))
        elseif h then
            pend = h
        end
    end
    -- (con varios choques manda la cara más restrictiva: con subtiles, medio
    -- tile y un tile entero pueden tener caras distintas en la misma columna)
    -- (entrando en un escalón bajo, lo que hay por debajo de su cara no le para)
    local chy = level.samples and level:samples(y-hh+4, y+hh-math.max(4, pend+1), CHY_P) or {y-hh+4, y, y+hh-math.max(4, pend+1)}
    if dx > 0 then
        local edge
        for _,py in ipairs(chy) do
            local t = level:collisionAt(x+hw, py)
            if t then
                local e = math.floor((x+hw)/T)*T + t.hitbox.x*T
                if not edge or e < edge then edge = e end
            end
        end
        -- (solo se anula la velocidad que va HACIA la pared: empujado contra ella por algo de fuera — una Cinta
        -- transportadora, el viento —, la que ya va al otro lado se conserva y se puede ir; la revisión de 0.5.254)
        if edge then x = edge - hw; if self.vx > 0 then self.vx = 0 end end
    elseif dx < 0 then
        local edge
        for _,py in ipairs(chy) do
            local t = level:collisionAt(x-hw, py)
            if t then
                local e = t.fullHitbox and math.ceil((x-hw)/T)*T
                          or math.floor((x-hw)/T)*T + (t.hitbox.x + t.hitbox.w)*T
                if not edge or e > edge then edge = e end
            end
        end
        if edge then x = edge + hw; if self.vx < 0 then self.vx = 0 end end
    end

    -- Cuerpos sólidos (p. ej. el jefe espejo): de lado se chocan y se paran,
    -- sin empujones. Desde arriba no (eso es pisar / caer encima).
    local x0 = self.x
    if bodies then
        for _, o in ipairs(bodies) do
            -- (las plataformas de un solo sentido — `oneway`: hojas de la Semilla — no chocan de lado; el cuerpo en el
            -- que va montado tampoco: al subir se le mete por los pies)
            -- (ni el escalón bajo en el que está entrando: pend)
            if o ~= self and not o.dying and o.alive ~= false and not o.oneway and not o.topAt and o ~= self.rideBody
               and not (pend > 0 and o.solidFull and o:getOuterBounds(OB_B).y >= y + hh - pend - 0.5) then
                local ob = o:getOuterBounds(OB_B)
                local myTop, myBot = y - hh, y + hh
                -- Solapan en vertical "de lado": en los sólidos completos (solidFull,
                -- p. ej. el mortero) de verdad; en los demás, sin contar la zona de
                -- la cabeza (eso es pisarlo) ni los pies
                local sideTop = o.solidFull and (ob.y + 1) or (ob.y + ob.h * 0.35 + 10)
                -- (`graze`: px de cabeza por encima de los que pasa — lo que lleva un imán, base/CellBlock —)
                local sideBot = o.solidFull and (ob.y + ob.h - (o.graze or 1)) or (ob.y + ob.h - 8)
                if myBot > sideTop and myTop < sideBot
                   and x + hw > ob.x and x - hw < ob.x + ob.w then
                    -- (con margen: pegado a su cara por un redondeo contaba como «ya dentro» y lo separaba)
                    local was = x0 + hw > ob.x + 0.5 and x0 - hw < ob.x + ob.w - 0.5
                    if not was and dx ~= 0 and (ob.x + ob.w / 2 - x0) * dx <= 0 then
                        -- (lo roza por un pelo y se ALEJA de él, pero no puede: una pared al otro lado. No es un choque: lo pegaba al costado de enfrente,
                        --  al otro lado del cuerpo — apretado por un Aplastador contra una pared, 0.6.76 —)
                    elseif not was and dx ~= 0 then
                        -- (algo que se EMPUJA — la Caja —: andando por el suelo contra ella, se mueve lo que pueda y el
                        -- jugador se queda pegado a su cara sin perder el paso)
                        local pushed = 0
                        -- (solo ANDANDO hacia ella: parado a su lado — un resto de velocidad — no la empuja ni suena; el usuario)
                        -- (lo que flota — el Iceberg, `pushInWater` — también se empuja nadando contra él)
                        if o.pushBy and (self.onGround or (o.pushInWater and self.inWater)) and (self.inMoveX or 0) == ((dx > 0) and 1 or -1) then
                            local over = (dx > 0) and (x + hw - ob.x) or (x - hw - (ob.x + ob.w))
                            pushed = o:pushBy(self, over)
                            if pushed and pushed ~= 0 then self.pushPoseT = 0.15 end      -- (la pose de empujar)
                            ob = o:getOuterBounds()
                        end
                        -- Choque al moverse: se queda pegado a su costado
                        x = (dx > 0) and (ob.x - hw) or (ob.x + ob.w + hw)
                        self.bodyHit = { o = o, face = (dx > 0) and 'left' or 'right', speed = math.abs(self.vx) }
                        if pushed == 0 and self.vx * dx > 0 then self.vx = 0 end
                    -- (con más de 2 px de pie encima, como para contar de pie: con menos — al borde de una Cinta
                    -- transportadora — se quedaba colgado temblando, subido cada paso sin pisarla; el usuario, 0.5.255)
                    elseif was and o.solidFull and (y + hh) - ob.y <= 28 and (y + hh) - ob.y < math.min(x + hw - ob.x, ob.x + ob.w - (x - hw))
                           and math.min(x + hw - ob.x, ob.x + ob.w - (x - hw)) > 2 then
                        -- (un sólido completo — una caja — metido solo un poco por los pies: se sube ENCIMA, no se sale
                        -- de lado: así nunca aparece al otro lado ni se teletransporta; el usuario)
                        y = ob.y - hh
                        if (self.vy or 0) > 0 then self.vy = 0 end
                    elseif was then
                        -- Ya estaban metidos. APRETADOS (2026-12-19, D3 de docs/design/boss-balance-2026-12-r2.md; el
                        -- usuario: "se atraviesan, se teletransportan al otro lado"): antes salía por donde MENOS estaba
                        -- metido, 3 px por paso y mirando solo los tiles; un cuerpo que lo empujaba más deprisa lo metía
                        -- más allá de la mitad y salía por el OTRO lado. Ahora:
                        --  · si el cuerpo se MUEVE hacia él (`bodyDx`, Entities.solidBodies), sale entero hacia donde lo
                        --    empuja; si no, por el lado por el que entró (se recuerda: `sepDir`), poco a poco;
                        --  · el sitio al que sale tiene que estar libre de tiles Y de otros cuerpos;
                        --  · sin sitio — entre el cuerpo y una pared u otro cuerpo —: APLASTADO (`crushBy`: 1 de vida en
                        --    un jugador o el servidor, y sube encima del cuerpo si cabe)
                        self.sepDir = self.sepDir or setmetatable({}, { __mode = 'k' })
                        local mv = o.bodyDx or 0
                        local dir = self.sepDir[o]
                        if not dir then
                            dir = (x < ob.x + ob.w / 2) and -1 or 1
                            if o.solidFull then dir = ((x + hw - ob.x) < (ob.x + ob.w - (x - hw))) and -1 or 1 end
                        end
                        self.sepDir[o] = dir
                        -- (EMPUJA solo si va hacia el lado por el que entró: si se aleja — o es el jugador quien anda
                        --  contra él —, no; nunca se cambia de lado — mechanics aire_caja —)
                        if mv * dir <= 0 then mv = 0 end
                        -- (lo que CEDE ante los jugadores — `yieldsToPlayers`: la Caja, que los empuja ella misma y se para
                        --  en la pared, Box:moveAndCollide — ni empuja aquí ni aplasta)
                        local yields = o.yieldsToPlayers or (o.owner and o.owner.yieldsToPlayers)
                        if yields then mv = 0 end
                        if dx * dir < 0 then x = x - dx end        -- no avanzar hacia dentro
                        local function freeAt(px)
                            for _, yy in ipairs({ y - hh + 4, y, y + hh - 4 }) do
                                if level:collisionAt(px + dir * hw, yy) then return false end
                            end
                            for _, q in ipairs(every) do
                                if q ~= o and q ~= self and not q.oneway and not q.topAt and q.alive ~= false and not q.dying then
                                    local qb = q:getOuterBounds(OB_C)
                                    if px + hw > qb.x and px - hw < qb.x + qb.w and y + hh > qb.y + 2 and y - hh < qb.y + qb.h then return false end
                                end
                            end
                            return true
                        end
                        local out = (dir > 0) and (ob.x + ob.w + hw) or (ob.x - hw)
                        if math.abs(mv) > 0.5 then
                            if freeAt(out) then x = out else self.crushBy = o end
                        else
                            local nx = x + dir * 3
                            if freeAt(nx) then x = nx elseif not yields and not freeAt(out) then self.crushBy = o end
                        end
                        if (self.vx or 0) * dir < 0 then self.vx = 0 end
                    end
                    if not was and self.sepDir then self.sepDir[o] = nil end
                elseif self.sepDir then
                    -- (sin solapar se OLVIDA el lado: antes se recordaba para siempre y, tras un roce por la derecha de
                    -- una caja, el siguiente por la izquierda lo sacaba por la derecha; el usuario, 2026-12-22: «me
                    -- teletransporto al lado contrario de la caja» — mechanics caja_contra, memoria —)
                    self.sepDir[o] = nil
                end
            end
        end
    end

    -- Una BANDA inclinada (`topAt` + `bottomAt`: la Cinta transportadora diagonal, sólida por todas partes; el usuario):
    -- de lado, si se mete en ella más de lo que sube un escalón, no avanza (pisándola o subiéndose a ella, sí: eso lo
    -- arregla el apoyo de abajo)
    if bodies and dx ~= 0 then
        for _, o in ipairs(bodies) do
            if o.topAt and o.bottomAt and o.alive ~= false and o ~= self and o ~= self.rideBody then   -- (montado en ella, no)
                local ob = o:getOuterBounds(OB_B)
                local a, b = math.max(x - hw, ob.x), math.min(x + hw, ob.x + ob.w)
                if a < b then
                    local ta, tb = o:topAt(a), o:topAt(b)
                    local tMin, tMax = math.min(ta, tb), math.max(ta, tb)
                    local feet, head = y + hh, y - hh
                    local th = o:bottomAt(a) - ta
                    if tMin < feet - 20 and tMax + th > head + 2 and tMin > head - th then
                        x = x0
                        if self.vx * dx > 0 then self.vx = 0 end
                    end
                end
            end
        end
    end

    -- Zona de jefe activa: paredes invisibles (no se puede salir del área).
    -- La zona se mira desde donde ESTABA: ningún empujón la atraviesa.
    local arena = level.arenaAt and (level:arenaAt(x0, y) or level:arenaAt(x, y))
    if arena then
        if x - hw < arena.x0 then x = arena.x0 + hw; self.vx = 0 end
        if x + hw > arena.x1 then x = arena.x1 - hw; self.vx = 0 end
    end

    -- Y
    -- (MARGEN de lo traspasable — 0.5.300, el usuario: subiendo a través del platillo de la Balanza, la cima del salto
    -- le dejaba los pies 3-4 px DENTRO de la tabla — se veía encima — y el ground pound la atravesaba. Bajando, unos
    -- pies hasta ONEWAY_SNAP px por debajo de la cara de una plataforma o cuerpo de un solo sentido también se apoyan)
    local ONEWAY_SNAP = 10
    local prevFoot = self.y + yoff - OUTER_YOFF + hh - lift     -- (misma referencia que de pie; subido el escalón)
    local realFoot = self.y + yoff + hh - lift
    y = y + dy
    local groundTop                                     -- (la cara de la casilla en la que se apoya, si alguna)
    self.onGround = false
    self.groundDef = nil
    local chx = level.samples and level:samples(x-hw+4, x+hw-4, CHX_P) or {x-hw+4, x, x+hw-4}
    if dy > 0 then
        local best, bestT
        for _,px in ipairs(chx) do
            -- (una losa fina cuenta desde su cara hasta el fondo de la celda: un
            -- paso rápido no la atraviesa; abajo se comprueba que venía de arriba)
            local t = level:collisionAt(px, y+hh, true) or level:onewayCellAt(px, y+hh)
            if t then
                local top = math.floor((y+hh)/T)*T + t.hitbox.y*T
                local ok = true
                if t.collision == 'oneway' then
                    -- Bajando a través de ESTA plataforma traspasable: no colisionar
                    local passing = self.dropping and t.dropThrough and top==self.dropTop
                    -- `passAbove` (y del mundo): las plataformas cuya cara está por ENCIMA se atraviesan cayendo (un
                    -- jefe que salta a por alguien que está debajo: types/bosses/mirror.lua). Los bloques, no
                    if self.passAbove and top < self.passAbove - 8 then passing = true end
                    ok = not passing and prevFoot<=top+2+ONEWAY_SNAP
                         and (realFoot <= top + 2 or headFits(self, level, bodies, x, top, hw, hh, chx))
                end
                if ok and (not best or top < best) then best, bestT = top, t end
            end
        end
        if best then
            y=best-hh
            self.vy=0; self.onGround=true; self.jumpsLeft=2
            self.groundDef=bestT
            groundTop = best
        end
    elseif dy < 0 then
        -- CORRECCIÓN DE ESQUINAS (0.5.188): subiendo, si la cabeza solo roza una esquina de techo con un borde (el centro
        -- libre), se corre hasta CORNER_PX hacia el lado libre y sigue subiendo, en vez de darse de cabeza
        if not self.crouching then
            local nx = cornerNudge(level, x, y - hh, y + hh, hw)
            if nx then x = x + nx end
        end
        -- El centro primero: si hay un bloque rompible sobre la cabeza, es el que se rompe
        local heads = {x, x-hw+4, x+hw-4}
        if level.subSolid then for _, px in ipairs(chx) do heads[#heads+1] = px end end
        for _,px in ipairs(heads) do
            local t = level:collisionAt(px, y-hh)
            if t then
                local edge = t.fullHitbox and math.ceil((y-hh)/T)*T
                             or math.floor((y-hh)/T)*T + (t.hitbox.y + t.hitbox.h)*T
                if level.subSolid then
                    -- (subtiles: la cara más baja de todas las que toca)
                    for _, qx in ipairs(heads) do
                        local u = level:collisionAt(qx, y-hh)
                        if u and not u.fullHitbox then
                            edge = math.max(edge, math.floor((y-hh)/T)*T + (u.hitbox.y + u.hitbox.h)*T)
                        elseif u then
                            edge = math.max(edge, math.ceil((y-hh)/T)*T)
                        end
                    end
                end
                y = edge + hh; self.vy=0
                -- Cabezazo: rompe bloques rompibles y cambia los ON/OFF (desde abajo)
                local c, r = math.floor(px/T)+1, math.floor((y-hh-2)/T)+1
                local how = (t.breakable or t.toggle or t.thinIce) and level:playerHitTile(c, r, 'head', self)
                if how == 'crack' then
                    -- (hielo fino: los efectos los hace crackIce / el evento del servidor)
                elseif how == 'break' then
                    if not t.thinIce then fx(self, 'block_break', (c-1)*T, (r-1)*T) end
                elseif how == 'toggle' then
                    fx(self, 'switch_hit', (c-1)*T, (r-1)*T)
                elseif how == 'held' then                -- (la Campana del Eco escucha: lo pulsará el eco)
                    Sound.play('echoListen', 0.7)
                elseif not self.crouching then       -- (saltitos agachado en un túnel: sin "bonk")
                    headBump(self)
                end
                break
            end
        end
    end

    -- Sólidos completos (solidFull): se puede estar de pie encima y darse con
    -- la cabeza por debajo, como con un bloque
    if bodies then
        local footWas = self.y + yoff + hh - lift
        local headWas = self.y + yoff - hh - lift
        local bumped, bumpedW = nil, 0
        for _, o in ipairs(bodies) do
            if o.solidFull and o ~= self and o.alive ~= false then
                local ob = o:getOuterBounds(OB_B)
                -- (una RAMPA — `topAt(x)`: la escalera de la Cinta transportadora, mechanisms/conveyor.lua —: su cara de
                -- arriba es el punto MÁS ALTO bajo sus pies — como quien pisa un peldaño —; de un solo sentido, sin cara de
                -- abajo ni de lado)
                -- ¿Venía por encima? En la rampa se mira la línea donde ESTABA (la revisión: con la de donde está, al entrar
                -- andando el pie de delante ya quedaba por debajo y la atravesaba la mitad de las veces)
                local ramp = o.topAt and true or false
                local wasTop = ob.y
                if ramp then
                    ob.y = math.min(o:topAt(x - hw + 2), o:topAt(x + hw - 2))
                    wasTop = math.min(o:topAt(self.x - hw + 2), o:topAt(self.x + hw - 2))
                end
                if x + hw - 2 > ob.x and x - hw + 2 < ob.x + ob.w then
                    -- (montado en él y sin saltar: aunque suba o baje, sigue encima; un cuerpo que sube
                    -- `stepDy` px se ha metido eso en los pies)
                    local riding = o == self.rideBody and self.vy >= 0 and lift == 0   -- (subiendo un escalón: lo deja)
                    local up = math.max(0, -(o.stepDy or 0)) + (riding and (ramp and 16 or 8) or 0)
                    -- (bajando a través de este cuerpo traspasable: no se apoya en él)
                    local passing = self.dropping and o.oneway and o.dropThrough and math.abs(ob.y - (self.dropTop or -1e9)) < 40
                    if passing then riding = false end
                    -- (apoyado ya en algo MÁS ALTO — una casilla, otro cuerpo —: manda lo más alto; si no, montado en
                    -- la cabina que queda unos px por debajo de su estación, lo volvía a bajar a ella al subir el escalón)
                    local higher = groundTop and groundTop < ob.y - 0.5
                    if not passing and not higher and (dy > 0 or riding) and (footWas <= wasTop + 2 + up + (o.oneway and ONEWAY_SNAP or 0) or (ramp and self.vy >= 0 and y + hh <= ob.y + 20))
                       and y + hh >= ob.y - (riding and (ramp and 16 or 8) or 0)
                       and (not o.oneway or riding or footWas <= wasTop + 2 + up or headFits(self, level, bodies, x, ob.y, hw, hh, chx)) then
                        -- (en la BANDA, bajando con los pies metidos como mucho lo que sube un escalón también se apoya:
                        -- la revisión — un saltito subiendo la escalera dejaba los pies bajo la línea y la atravesaba —)
                        self.bodyHit = { o = o, face = 'top', speed = self.vy }
                        y = ob.y - hh; self.vy = 0; self.onGround = true; self.jumpsLeft = 2
                        self.groundDef = nil
                        self.standBody = o
                        groundTop = ob.y
                    elseif dy < 0 and o.bottomAt then
                        -- (por debajo de la banda: su parte de abajo, la más baja sobre la cabeza)
                        local roof = math.max(o:bottomAt(x - hw + 2), o:bottomAt(x + hw - 2))
                        local roofWas = math.max(o:bottomAt(self.x - hw + 2), o:bottomAt(self.x + hw - 2))
                        if headWas >= roofWas - 2 and y - hh < roof then
                            self.bodyHit = { o = o, face = 'bottom', speed = -self.vy }
                            y = roof + hh; self.vy = 0
                            headBump(self)
                        end
                    elseif dy < 0 and not o.oneway and not ramp and headWas >= ob.y + ob.h - (o.graze and o.graze + 1 or 2) and y - hh <= ob.y + ob.h then
                        self.bodyHit = { o = o, face = 'bottom', speed = -self.vy }
                        -- (con las antenas ya dentro — `graze` —, se queda como estaba: ni sube más ni lo mete en el suelo)
                        y = math.min(ob.y + ob.h + hh, math.max(y, self.y + yoff - lift)); self.vy = 0
                        if not o.bouncyFace then headBump(self) end
                        local over = math.min(x + hw, ob.x + ob.w) - math.max(x - hw, ob.x)
                        if over > bumpedW then bumped, bumpedW = o, over end
                    end
                end
            end
        end
        -- (un cuerpo puede reaccionar al cabezazo: `onHeadBump(pa, level)` — el Aplastador —; con dos a la vez, solo al
        -- que más le da)
        if bumped and bumped.onHeadBump then bumped:onHeadBump(self, level) end
    end

    -- Techo invisible de la zona de jefe
    if arena and y - hh < arena.y0 then y = arena.y0 + hh; if self.vy < 0 then self.vy = 0 end end

    self.x, self.y = x, y-yoff
    if near then self._nearBodies = near end

    -- Fin de la bajada: los pies ya pasaron la zona en la que la plataforma
    -- volvería a "atraparlos" (prevFoot se mide OUTER_YOFF más arriba que los
    -- pies reales, más el margen de 2px del aterrizaje Y los ONEWAY_SNAP px que acepta debajo de la cara), o aterrizó
    -- en otra cosa. (Sin el ONEWAY_SNAP aquí — 0.5.300 a 0.5.305 — la bajada acababa dentro de ese margen y la plataforma
    -- lo volvía a coger: NINGUNA traspasable se atravesaba; el usuario, 2026-12-19, en la pelea del Espejo)
    if self.dropping and (self.onGround or y + hh > self.dropTop + OUTER_YOFF + ONEWAY_SNAP + 4) then
        self.dropping = false
    end

    -- Contacto (hitbox interna) con materiales que matan o dañan
    local sk = self.sizeK or 1
    local iw2, ih2 = INNER_W*sk/2, INNER_H*sk/2
    local iy = self.y+OUTER_YOFF*sk
    if self.crouching then                      -- agachado: la caja interna baja
        local ib = self:getInnerBounds()
        ih2, iy = ib.h/2, ib.y + ib.h/2
    end
    -- (las cuatro esquinas, en el mismo orden de siempre, sin crear tablas en cada fotograma)
    local xl, xr, yt, yb = x - iw2 + 2, x + iw2 - 2, iy - ih2 + 2, iy + ih2 - 2
    for k = 1, 4 do
        local cx, cy = (k % 2 == 1) and xl or xr, (k <= 2) and yt or yb
        local t = level:contactAt(cx, cy)
        if t then
            if t.mat.viscous and self:swimsLava() then
                if self:lavaBurn(require('src/player/DamageSource').make(t.name)) then return end
            elseif t.mat.contact == 'kill' and self:hazardHit(require('src/player/DamageSource').make(t.name, nil, (math.floor(cx / TILE_PX) + 0.5) * TILE_PX)) then return end   -- (la lava: tile `danger`)
            if t.mat.contact == 'hurt' and not self:ghostPasses(t) and self:hurt(1, require('src/player/DamageSource').make(t.name, nil, (math.floor(cx / TILE_PX) + 0.5) * TILE_PX)) then return end   -- (FANTASMA: PlayerPowerups)
        end
    end

    -- Pinchos: usar outer bounds contra getSpikesInBox
    local ob = self:getOuterBounds(SPIKE_OB)
    local spikeList = level:getSpikesInBox(ob.x, ob.y, ob.w, ob.h, SPIKE_L)
    for _, sp in ipairs(spikeList) do
        if spikeHitsPlayer(sp, ob) and self:hazardHit(require('src/player/DamageSource').make('spikes', nil, sp.x + sp.w / 2)) then return end
    end

    -- Líquidos
    local was = self.liquid
    self.liquid  = level:liquidInBox(ob.x, ob.y, ob.w, ob.h)
    if not self.liquid and self:swimsLava() then self.liquid = level:lavaInBox(ob.x, ob.y, ob.w, ob.h) end
    self.inWater = self.liquid ~= nil
    if self.inWater and self.onGround then self.jumpsLeft=2 end
    -- (LAVA: se nada a brazadas — otra en cuanto la anterior se frena — y al salir queda siempre un salto para la orilla)
    local swim = self.liquid and self.liquid.swim
    if (swim and self.vy > swim) or (was and was.swim and not self.liquid) then self.jumpsLeft = math.max(1, self.jumpsLeft) end
end

P.dropPlatformTop = dropPlatformTop
end
