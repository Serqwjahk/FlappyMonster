-- src/world/entities/types/bosses/armatoste_draw.lua
-- PARTE de types/bosses/armatoste.lua: EL DIBUJO de la máquina (el duelista: armatoste_duel.lua). Solo dibujo: todo sale de state + deadTimer +
-- x, y + lo que viaja en netPackExtra. Cada arma es una pieza suelta con su hoja (entera, al rojo, rajada) y su muñón; los miembros — el brazo de
-- la sierra, la lengua-boquilla, el cuello del foco — son una fila de eslabones sobre una curva: ningún píxel se gira.
-- Las piezas se colocan en px de arte del casco (64x60, mirando a la izquierda), con las mismas cuentas que la vista previa que aprobó el usuario
-- (tools/art/bosses/make_armatoste_machine.py: `machine`); mirando a la derecha, todo en espejo.
return function(AR, C)
local T, A, S, Machine, imgs, clamp = C.T, C.A, C.S, C.Machine, C.imgs, C.clamp
local CX, CY = C.CX, C.CY
local rad = math.rad
local ST = { [0] = 'gone', 'cracked', 'whole' }

function AR.loadAssets()
    if imgs.hull then return end
    local D = 'armatoste'
    for name, w in pairs({ hull = C.FW, cannon = 27, launcher = 17, nozzle = 13, ring = 7, joint = 5, beam = 5, lamp = 15, saw = 21, stump = 13, flame = 7,
                           vent = 14, link = 5, pieces = 21, engine = 15, rotor = C.FW, pack = 29, brolly = 33, orb = 9 }) do
        imgs[name] = Machine.strip(D, name .. '-Sheet', w)
    end
    for name, w in pairs({ lift = 11, grille = 15, pipes = 20, rack = 14, parts = AR.PART }) do imgs[name] = Machine.strip(D, name, w) end
    imgs.fall  = Machine.strip(D, 'pilot_fall-Sheet', 28)
    imgs.pilot = Machine.strip('netcopter', 'pilot-Sheet', 9)
    imgs.bomb  = Machine.strip('netcopter', 'bomb-Sheet', 14)
    imgs.spark = Machine.strip('netcopter', 'spark-Sheet', 7)
    require('src/world/entities/base/EvilMonster').loadAssets()
end

-- ── Avisos en el suelo de la pelea ────────────────────────────────────────────
-- La franja por la que va a cruzar: roja si viene a por ti (la carga), clara si solo cambia de lado (o cruza soltando chatarra)
function AR:drawLane(camX, camY)
    local st = self.state
    if (st ~= 'charge_warn' and st ~= 'swap_warn' and st ~= 'raid_warn') or not self.laneY then return end
    local zx0, zx1 = self:zb()
    local f, now, red = self:face(), love.timer.getTime(), st == 'charge_warn'
    local ax, bx = math.floor((f < 0 and zx0 or self.x) - camX), math.floor((f < 0 and self.x or zx1) - camX)
    local y0, y1 = math.floor(self.laneY - T.LANE_UP - camY), math.floor(self.laneY + T.LANE_DOWN - camY)
    local g, b = red and 0.35 or 0.88, red and 0.2 or 0.6
    love.graphics.setColor(1, g, b, (red and 0.12 or 0.08) + 0.07 * (math.floor(now * 6) % 2))
    love.graphics.rectangle('fill', ax, y0, bx - ax, y1 - y0)
    local run = math.floor(now * 160) % 32
    for i = 0, 1 do
        local y = i == 0 and y0 or y1
        for d = run, bx - ax, 32 do
            local x = f < 0 and bx - d or ax + d
            love.graphics.setColor(0.17, 0.09, 0.07, 1)
            love.graphics.rectangle('fill', x - 2, y - 4, 20, 8)
            love.graphics.setColor(1, red and 0.48 or 0.88, red and 0.16 or 0.54, 1)
            love.graphics.rectangle('fill', x, y - 2, 16, 4)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- Una línea de puntos que corre por el camino `p` (fija ya: en rojo y deprisa); `off` = px a un lado de ella
function AR:dots(p, locked, camX, camY, off)
    local dx, dy = p[3] - p[1], p[4] - p[2]
    local L = math.max(1, math.sqrt(dx * dx + dy * dy))
    local ox, oy = -dy / L * (off or 0), dx / L * (off or 0)
    local run = math.floor(love.timer.getTime() * (locked and 260 or 120)) % 32
    for d = 50 + run, L, 32 do
        local x, y = math.floor((p[1] + ox + dx * d / L - camX) / 4) * 4, math.floor((p[2] + oy + dy * d / L - camY) / 4) * 4
        love.graphics.setColor(0.17, 0.09, 0.07, 1)
        love.graphics.rectangle('fill', x - 10, y - 10, 20, 20)
        love.graphics.setColor(1, locked and 0.36 or 0.78, locked and 0.2 or 0.36, 1)
        love.graphics.rectangle('fill', x - 6, y - 6, 12, 12)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- Lo que barre su cuerpo a los dos lados de su línea (px desde ella: `lo` ≤ 0 ≤ `hi`), según hacia dónde va
function AR:sweep()
    local p = self.path
    local dx, dy = p[3] - p[1], p[4] - p[2]
    local L = math.max(1, math.sqrt(dx * dx + dy * dy))
    local lo, hi = 0, 0
    for _, b in ipairs(self:contactBoxes()) do
        for k = 0, 3 do
            local x, y = b.x + (k % 2) * b.w - self.x, b.y + (k > 1 and b.h or 0) - self.y
            local n = (-dy * x + dx * y) / L
            lo, hi = math.min(lo, n), math.max(hi, n)
        end
    end
    return lo, hi
end
function AR:drawPaths(camX, camY)
    local st, p = self.state, self.path
    if not p then return end
    if st == 'chain_warn' then self:dots(p, self.deadTimer >= T.CHAIN_TRACK, camX, camY)
    elseif st == 'last_warn' then
        local lo, hi = self:sweep()
        self:dots(p, true, camX, camY); self:dots(p, true, camX, camY, hi); self:dots(p, true, camX, camY, lo)          -- (lo que ocupa)
    end
end
-- El haz: columnas de 8 px desde la lente
function AR:drawBeam(camX, camY)
    if not self:shining() then return end
    local lx, ly = self:at(A.lamp[1], A.lamp[2])
    local f, zx0, zx1 = self:face(), self:zb()
    local reach = f < 0 and lx - zx0 or zx1 - lx
    local t0, t1 = math.tan(math.max(rad(-85), self.ang - T.HALF)), math.tan(math.min(rad(85), self.ang + T.HALF))
    local hot = self.litT > 0
    for d = 40, reach, 8 do
        local y0, y1 = math.max(0, math.floor((ly + d * t0 - camY) / 4) * 4), math.min(WINDOW_H, math.floor((ly + d * t1 - camY) / 4) * 4)
        if y1 > y0 then
            local x, m = math.floor(lx + f * d - camX) - (f < 0 and 8 or 0), math.floor((y1 - y0) / 16) * 4
            if hot then love.graphics.setColor(1, 0.62, 0.4, 0.22) else love.graphics.setColor(0.86, 0.95, 1, 0.22) end
            love.graphics.rectangle('fill', x, y0, 8, y1 - y0)
            love.graphics.rectangle('fill', x, y0 + m, 8, y1 - y0 - m * 2)
        end
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- El aire que entra en la boquilla
function AR:drawSuck(camX, camY)
    if self.state ~= 'suck' then return end
    local nx, ny = self:at(A.mouth[1], A.mouth[2])
    local f, now = self:face(), love.timer.getTime()
    local a = math.min(1, self.deadTimer / T.SUCK_IN)
    for i = 0, 17 do
        local k = 1 - (now * 1.3 + i * 0.618) % 1
        local d, o = 40 + k * 700, ((i * 37) % 17 - 8) / 8
        local w = 16 + math.floor(k * 8) * 8
        love.graphics.setColor(1, 1, 1, 0.65 * a * (1 - k * 0.6))
        love.graphics.rectangle('fill', math.floor((nx + f * d - camX) / 4) * 4, math.floor((ny + o * (24 + k * 260) - camY) / 4) * 4, w, 4)
    end
    love.graphics.setColor(1, 1, 1, 1)
end
-- El vendaval: rachas en diagonal, desde el rotor hacia abajo y lejos de él
function AR:drawGale(camX, camY)
    if not self.galeT then return end
    local zx0, zx1, zy0, zy1 = self:zb()
    local f, now = self:face(), love.timer.getTime()
    local a = math.min(1, self.galeT / T.GALE_IN, math.max(0, T.GALE_IN + T.GALE_T - self.galeT) / 0.3)
    local w, h = zx1 - zx0, zy1 - zy0
    for i = 0, 33 do
        local k = (now * (0.75 + (i % 5) * 0.07) + i * 0.618) % 1
        local u = ((i * 53) % 97) / 97
        local x, y = (f < 0 and zx1 or zx0) + f * (u * 1.2 - 0.2 + k * 0.35) * w, zy0 + k * h * 1.05
        local n = 3 + i % 3
        local big = i % 3 == 0
        love.graphics.setColor(1, 1, 1, (big and 0.9 or 0.65) * a * math.sin(k * math.pi))
        for j = 0, n + (big and 3 or 0) do love.graphics.rectangle('fill', math.floor((x + f * j * 8 - camX) / 4) * 4, math.floor((y + j * 12 - camY) / 4) * 4, 8, 12) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

-- ── La máquina ────────────────────────────────────────────────────────────────
local OX, OY = 0, 0                                      -- (la esquina de su cuadro en pantalla: la pone drawMachine)
local function centre(s, f)                              -- tamaño del cuadro
    local _, _, w, h = s.quads[f]:getViewport()
    return w, h
end
-- La pieza `s`, cuadro `f`, centrada en (ax, ay) como la vista previa: la esquina en round(a) - lado // 2
local function put(s, f, ax, ay, flipY)
    local w, h = centre(s, f)
    local x, y = math.floor(ax + 0.5) - math.floor(w / 2), math.floor(ay + 0.5) - math.floor(h / 2)
    love.graphics.draw(s.image, s.quads[f], OX + x * S, OY + (flipY and y + h or y) * S, 0, S, flipY and -S or S)
end
local function corner(s, f, ax, ay) love.graphics.draw(s.image, s.quads[f], OX + ax * S, OY + ay * S, 0, S, S) end
-- Una llama con la base en (ax, ay): hacia arriba, o hacia atrás (turn)
local function fire(now, seed, ax, ay, turn)
    local f = math.floor(now * 11 + seed) % 4 + 1
    love.graphics.draw(imgs.flame.image, imgs.flame.quads[f], OX + ax * S, OY + ay * S, turn and math.pi / 2 or 0, S, S, 3.5, 12)
end
local function curve(p0, p1, p2, t) return (1 - t) ^ 2 * p0 + 2 * t * (1 - t) * p1 + t * t * p2 end

-- Cómo se ve cada arma: 'whole' | 'hot' | 'cracked' | 'gone'. A punto de enfriarse, parpadea
function AR:weaponLook(i, now)
    if self.state == 'turn' then return self.deadTimer >= T.TURN_GLOW and (math.floor(now * 10) % 3 > 0 and 'hot' or 'whole') or 'whole' end
    if not self.raging then return 'whole' end
    local h = self['h' .. i]
    if self:hot(i) and (h > 0.6 or math.floor(now * 14) % 2 == 0) then return 'hot' end
    return ST[self:weaponState(i)]
end
local JAW = { volley_warn = 2, volley = 3, flak_warn = 2, flak = 3, nets_warn = 2, nets = 2, suck = 3, light = 1, gale = 3, raid = 3, raid_warn = 2, last = 3, last_warn = 3,
              hang = 3, chain_warn = 2, chain = 3, stalled = 2, charge = 1, charge_warn = 1 }
-- El cuadro del casco: daño (0-3) y mandíbula; con el motor parado, los faros se apagan
function AR:hullFrame(broken)
    local ph = self:phase()
    if self.duel then return 15 end
    if broken and ph < 3 then return 12 + ph end
    local dmg = ph < 3 and ph - 1 or (self.raging and self:lost() >= 4) and 3 or 2
    local jaw = JAW[self.state] or (ph == 3 and 2 or 1)
    if self.state == 'turn' then dmg, jaw = self.deadTimer < T.TURN_BANG and 1 or 2, self.deadTimer < T.TURN_GLOW and 1 or 3 end
    return dmg * 3 + jaw
end
local OPEN = { 0, 5, 10 }

function AR:drawMachine(x, y, now)
    local st, t = self.state, self.deadTimer or 0
    local broken = self:broken()
    local rage, lost = self.raging, self.raging and self:lost() or 0
    if st == 'dying_hold' or st == 'p2_break' then x = x + math.floor((math.random() * 2 - 1) * 4)
    elseif st == 'recover' or (st == 'intro' and t >= T.SHAKE_AT and t < T.FIST_AT + 0.3) or (st == 'turn' and t > T.TURN_BANG and t < T.TURN_BANG + 1) then
        x = x + ((math.floor(now * 24) % 2 == 0) and 6 or -6)
    elseif st:find('_warn', 1, true) then x = x + ((math.floor(now * 30) % 2 == 0) and 2 or -2) end
    if lost >= 2 and not broken then y = y + math.floor(math.sin(now * (5 + lost)) * 1.6 + 0.5) * 6 end           -- (herida, cojea en el aire)
    OX, OY = x - CX * S, y - CY * S
    local a = self:ghostAlpha()
    local look = {}
    for i = 1, 5 do look[i] = self.duel and 'gone' or self:weaponLook(i, now) end
    local plate = self:phase() == 1 and st ~= 'turn'                                           -- (la boquilla y el foco, aún bajo su plancha)
    local hf = self:hullFrame(broken)
    local op = OPEN[hf <= 12 and (hf - 1) % 3 + 1 or hf == 15 and 3 or 2]
    if self:face() > 0 then love.graphics.push(); love.graphics.translate(x, 0); love.graphics.scale(-1, 1); love.graphics.translate(-x, 0) end
    love.graphics.setColor(1, 1, 1, a)
    -- los escapes
    corner(imgs.pipes, 1, 48, 12)
    if not broken then
        fire(now, 0, 67.5, 36.5, true); fire(now, 2, 66.5, 42.5, true)
        local flick = self.ventT and self.ventT < T.VENT_WARN and math.floor(now * 16) % 2 == 0
        if not self:ventOn() then fire(now, 1, 51.5, flick and 10 or 13) end
    end
    if self:ventOn() then
        local f = math.floor(now * 12) % 3 + 1
        love.graphics.draw(imgs.vent.image, imgs.vent.quads[f], OX + T.VENT_X * S, OY + 13 * S, 0, S, S, 7, 44)
        love.graphics.draw(imgs.vent.image, imgs.vent.quads[f], OX + T.VENT_X * S, OY + 45 * S, 0, S, -S, 7, 44)
    elseif self.ventT and math.floor(now * 16) % 2 == 0 then
        love.graphics.draw(imgs.flame.image, imgs.flame.quads[1], OX + T.VENT_X * S, OY + 45 * S, 0, S, -S, 3.5, 12)
    end
    -- el lanzarredes: sube por su tijera
    if look[2] == 'gone' then put(imgs.stump, 2, 57, 17)
    else
        local up = (st == 'nets_warn' and math.floor(math.min(1, t / 0.25) * 7) or st == 'nets' and 7) or look[2] == 'hot' and 7 or rage and 4 or 0
        if up > 0 then corner(imgs.lift, 1, 52, 20 - up) end
        put(imgs.launcher, look[2] == 'hot' and 2 or look[2] == 'cracked' and 3 or 1, 57, 18 - up)
    end
    -- las bombas que le quedan, bajo la popa
    if not rage and not self.duel and (st ~= 'turn' or t < T.TURN_BANG + 0.3) then corner(imgs.rack, 1, 48, 46) end
    -- el foco y su cuello
    if look[5] == 'gone' then put(imgs.stump, 5, 44, 48)
    elseif not plate then
        local lx, ly = A.lamp[1] + math.floor(math.sin(now * 1.8) * 1.5 + 0.5), A.lamp[2]
        for k = 0, 3 do put(imgs.joint, look[5] == 'hot' and 2 or 1, curve(44, 44, lx, k / 4), curve(46, ly - 3, ly, k / 4)) end
        put(imgs.lamp, look[5] == 'hot' and 3 or look[5] == 'cracked' and math.floor(now * 10) % 3 == 0 and 4 or (self:shining() or look[5] == 'cracked') and 2 or 1, lx, ly)
    end
    -- él (en el giro, con la bomba en alto hasta que le estalla)
    if st == 'turn' and t < T.TURN_BANG then
        love.graphics.draw(imgs.bomb.image, imgs.bomb.quads[math.floor(now * 14) % 2 + 1], OX + (C.PILOT_X - 7) * S, OY + (C.PILOT_Y - 12) * S, 0, S, S)
    end
    self:drawPilotAt(OX + C.PILOT_X * S, OY + C.PILOT_Y * S, S, function(px, py)
        love.graphics.draw(imgs.pilot.image, imgs.pilot.quads[broken and 1 or math.floor(now * 6) % 2 + 1], px, py, 0, S, S)
    end)
    if self:flashRed() then love.graphics.setColor(1, 0.3, 0.3, a) end
    corner(imgs.hull, hf, 0, 0)
    corner(imgs.rotor, broken and 1 or math.floor(now * ((self.galeT or st == 'last') and 30 or 18)) % 3 + 2, 0, 0)
    love.graphics.setColor(1, 1, 1, a)
    if rage and st ~= 'hang' and lost < 5 and not self.duel then put(imgs.grille, 1, A.engine[1], A.engine[2])
    else put(imgs.engine, broken and 3 or math.floor(now * (st == 'hang' and 12 or 5)) % 2 + 1, A.engine[1], A.engine[2]) end
    if st == 'hang' and math.floor(now * 8) % 2 == 0 then fire(now, 3, 46.5, 28) end
    -- la lengua: la boquilla sale por la boca
    if look[4] == 'gone' then put(imgs.stump, 4, 17, 38 + math.floor(op / 4))
    elseif not plate then
        local suck = st == 'suck'
        local tx, ty = A.nozzle[1] + (suck and 0 or math.floor(1.5 + math.sin(now * 1.7) * 2)), A.nozzle[2] + math.floor(math.sin(now * (suck and 20 or 2.3)) * (suck and 1 or 2) + 0.5)
        local y0 = 37 + op * 0.3
        local mx, my = (22 + tx) / 2, y0 + 7 + 5 * math.sin(now * 3)
        for k = 0, 8 do put(imgs.ring, look[4] == 'hot' and 2 or 1, curve(23, mx, tx + 6, k / 8), curve(y0, my, ty, k / 8)) end
        put(imgs.nozzle, look[4] == 'hot' and 2 or look[4] == 'cracked' and 3 or 1, tx, ty)
    end
    -- la sierra y su brazo (lanzada con la cadena: drawChain)
    if look[3] == 'gone' then put(imgs.stump, 3, 31, 49)
    elseif st == 'chain' then put(imgs.joint, 3, A.shoulder[1], A.shoulder[2])
    else
        local pose = self:sawPose() == 'lead' and 'lead' or 'folded'
        local el, sw = A.elbow[pose], A.saw[pose]
        local fast = pose == 'lead' or st == 'chain_warn'
        local sy = sw[2] + (broken and 0 or math.floor(math.sin(now * 5) + 0.5))
        local hot = look[3] == 'hot'
        put(imgs.saw, (hot and 2 or look[3] == 'cracked' and 4 or 0) + (broken and 1 or math.floor(now * (fast and 24 or 8)) % 2 + 1), sw[1], sy)
        for seg = 1, 2 do
            local x0, y0 = seg == 1 and A.shoulder[1] or el[1], seg == 1 and A.shoulder[2] or el[2]
            local x1, y1 = seg == 1 and el[1] or sw[1], seg == 1 and el[2] or sy
            local d = math.max(math.abs(x1 - x0), math.abs(y1 - y0), 1)
            for layer = 1, 2 do for i = 0, d do put(imgs.beam, (hot and 2 or 0) + layer, x0 + (x1 - x0) * i / d, y0 + (y1 - y0) * i / d) end end
        end
        put(imgs.joint, 3, A.shoulder[1], A.shoulder[2]); put(imgs.joint, 3, el[1], el[2]); put(imgs.joint, 3, sw[1], sy)
    end
    -- la torreta, delante de todo
    if look[1] == 'gone' then put(imgs.stump, 1, 24, 16); fire(now, 1, 25, 13)
    else
        local row = look[1] == 'hot' and 9 or look[1] == 'cracked' and 18 or 0
        put(imgs.cannon, row + clamp(math.floor(math.deg(self.gunA) / 15 + 0.5), -4, 4) + 5, A.gun[1], A.gun[2])
        if st == 'volley_warn' or st == 'flak_warn' then            -- la mecha
            local on = math.floor(now * 14) % 2 == 0
            local mx, my = A.gun[1] - 13 * math.cos(self.gunA), A.gun[2] + 13 * math.sin(self.gunA)
            love.graphics.setColor(1, on and 0.9 or 0.45, on and 0.5 or 0.15, 1)
            love.graphics.rectangle('fill', OX + math.floor(mx - 1) * S, OY + math.floor(my - 1) * S, 3 * S, 3 * S)
            love.graphics.setColor(1, 1, 1, 1)
        end
    end
    if look[2] == 'gone' then fire(now, 2, 57.5, 13) end
    if hf >= 10 and not broken then fire(now, 1, 33.5, 36); fire(now, 3, 58.5, 27) end          -- (el esqueleto, ardiendo por dentro)
    if self:face() > 0 then love.graphics.pop() end
    love.graphics.setColor(1, 1, 1, 1)
end

-- La sierra en el aire: los eslabones, de su hombro a ella
function AR:drawChain(camX, camY, now)
    if self.state ~= 'chain' or not self.path or not self:has(3) then return end
    local bx, by = self:chainAt()
    local sx, sy = self:at(A.shoulder[1], A.shoulder[2])
    local n = math.floor(math.sqrt((bx - sx) ^ 2 + (by - sy) ^ 2) / 27)
    for i = 1, n do
        love.graphics.draw(imgs.link.image, imgs.link.quads[i % 2 + 1], math.floor(sx + (bx - sx) * i / (n + 1) - camX), math.floor(sy + (by - sy) * i / (n + 1) - camY), 0, S, S, 2.5, 2.5)
    end
    local f = (self:weaponLook(3, now) == 'cracked' and 4 or 0) + math.floor(now * 24) % 2 + 1
    love.graphics.draw(imgs.saw.image, imgs.saw.quads[f], math.floor(bx - camX), math.floor(by - camY), 0, S, S, 10.5, 10.5)
end

function AR:render(camX, camY)
    local st = self.state
    if st == 'dormant' and not EDITOR_VIEW then return end
    AR.loadAssets()
    local now = love.timer.getTime()
    local x, y = math.floor(self.x - camX), math.floor(self.y - camY)
    love.graphics.setColor(1, 1, 1, 1)
    if st == 'fleeing' or st == 'dead' then
        self:drawFallingParts(imgs.parts, camX, camY)
        local f = self.deadTimer < T.FLIP_AT and 1 or math.floor(now * 8) % 2 + 2
        love.graphics.draw(imgs.fall.image, imgs.fall.quads[f], x - 14 * S, y - 22 * S, 0, S, S)
        return
    end
    if self:renderDuel(camX, camY, x, y, now) then return end
    self:drawLane(camX, camY)
    self:drawPaths(camX, camY)
    self:drawGale(camX, camY)
    self:drawBeam(camX, camY)
    self:drawSuck(camX, camY)
    self:drawMachine(x, y, now)
    self:drawChain(camX, camY, now)
    -- lo que se le acaba de caer
    if self.plateT and self.plateT < 2 and self.plateX then
        local pt = self.plateT
        love.graphics.draw(imgs.pieces.image, imgs.pieces.quads[(self.plateK or 0) + 1], math.floor(self.plateX - 70 * pt * self:face() - camX),
            math.floor(self.plateY - 320 * pt + self.PART_G * pt * pt / 2 - camY), math.floor(pt * 8) * math.pi / 2, S, S, 10.5, 10.5)
    end
    local a = self:hitAge()
    if a and a < 0.24 then
        love.graphics.draw(imgs.spark.image, imgs.spark.quads[math.min(3, math.floor(a / 0.08) + 1)], x, y - 30, 0, S, S, 3.5, 3.5)
    end
end
end
