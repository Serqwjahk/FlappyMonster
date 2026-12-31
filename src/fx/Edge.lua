-- src/fx/Edge.lua
-- EL BORDE DE CONTRASTE de los personajes (docs/art/contrast-edge.md): un filo claro u oscuro que separa al
-- jugador, a los enemigos, a los jefes y a los objetos de lo que tienen detrás, solo donde se pierden. Dos modos
-- (ajuste BORDE, pestaña AYUDAS; por defecto según el aparato):
--   'shader'  los personajes se dibujan en su propio lienzo; por cada uno se mira qué parte de su contorno se pierde
--             contra lo que tiene detrás (con la luz del nivel) y, si es bastante, el filo rodea TODO su sprite, con
--             fundido (ver «Modo shader»)
--   'simple'  (aparatos modestos) la silueta de siempre — 8 copias corridas de un color, src/fx/Silhouette.lua — en
--             los personajes con el rasgo `edge`, clara, con fundido; donde lo de detrás es oscuro (una copia muy reducida
--             de la escena, leída unas veces por segundo): el monstruo, y de los demás los de cuerpo oscuro (`edgeDark`)
--
--   Edge.mode()                      'shader' | 'simple' (el ajuste, o el de su aparato; sin shaders, simple)
--   Edge.level                       el nivel que se está dibujando (lo pone quien dibuja la escena; nil fuera)
--   Edge.draw(owner, x, y, fn, ...)  dibuja a `owner` (en el mundo: x, y) con su borde; fn(dx, dy, ...) lo dibuja
--                                    corrido esos píxeles de pantalla
--   Edge.direct(fn, ...)             lo que dibuje fn(...) va SIN borde y DETRÁS de los personajes (sombras, el suelo)
--   Edge.over(fn, ...)               SIN borde y ENCIMA (estrellas de delante, nombres, focos, marcas, lo que cae)
--   Edge.simpleKind(level, x, y)     'light' | nil: el modo simple donde no hay copia de la escena: por nivel y altura
local Silhouette = require 'src/fx/Silhouette'
local Shaders    = require 'src/fx/Shaders'
local Atlas      = require 'src/fx/Atlas'

local Edge = { OFF = 160 }      -- (OFF: px fuera de la pantalla desde los que un enemigo u objeto va sin filo; ver simpleDraw)

-- (escenas abiertas del modo shader — ver Edge.open —: aquí arriba porque Edge.draw las mira)
local stack, depth, actorPool, overPool, idPool = {}, 0, {}, {}, {}
local function top() return stack[depth] end
-- (el filo del modo simple forzado por una cinemática — Edge.scene —; un escenario de nivel dentro lo suspende)
local forceKind = nil

Edge.W     = 2                                   -- grosor (px de pantalla) en modo shader
Edge.T_LO, Edge.T_HI = 2.5, 6.5                  -- diferencia A LA VISTA (CIELAB con FLARE; el tono, al 30 %): no se distingue / se ve bien
Edge.FLARE = 0.025                               -- la luz del cuarto que refleja la pantalla: cerca del negro todo se parece
Edge.L_LO, Edge.L_HI = 0.12, 0.3                 -- luz del sitio: sin filo / filo entero (a oscuras no delata nada)
Edge.LIGHT = { 1, 1, 1 }
Edge.DARK  = { 0.05, 0.06, 0.10 }
Edge.MAX_A = 0.9
Edge.FADE  = 0.3                                 -- s del fundido del modo simple
Edge.HALO  = 118                                 -- px: a oscuras, lo que alumbra el halo de un jugador (Darkness HALO_ON)
Edge.clock = love.timer and love.timer.getTime or os.clock
Edge.level = nil

-- ¿Tiene que leerse ENTERO? El monstruo sí — los jugadores, los de las cinemáticas: lo que no es una entidad —; a los demás basta con verlos
function Edge.isWhole(owner)
    if owner.edgeWhole ~= nil then return owner.edgeWhole end
    return owner.def == nil
end

local DESKTOP = { Windows = true, ['OS X'] = true, Linux = true }
function Edge.defaultMode(os) return DESKTOP[os] and 'shader' or 'simple' end

local Settings
function Edge.mode()
    Settings = Settings or require 'src/core/Settings'
    local m = Settings.edge
    if m ~= 'shader' and m ~= 'simple' then
        m = Edge.defaultMode(love.system and love.system.getOS() or 'Linux')
    end
    if m == 'shader' and not (Shaders.get('edge_composite') and Shaders.get('edge_measure') and Shaders.get('edge_decide')) then
        m = 'simple'
    end
    return m
end

-- El AGUA en la que está (su tinte se pone después, encima de todo: Level:renderWaterEffect): el color, y desde qué altura del
-- mundo; nil = seco. Se pregunta por sus pies
local function waterOf(owner, x, y)
    local level = owner.edgeLevel or Edge.level
    if not (level and level.liquidAt and level.waterSurfaceAt) then return nil end
    local fy = y + (owner.getOuterBounds and owner.outerH or 60) * 0.4
    local m = level:liquidAt(x, fy)
    if not m then return nil end
    local tint = (level.coldAt and level:coldAt(x, fy) and m.coldTint) or m.tint
    if not tint then return nil end
    return tint, level:waterSurfaceAt(x, fy, 6 * TILE_PX) or fy - 6 * TILE_PX
end

-- ── Modo simple ──────────────────────────────────────────────────────────────
-- QUÉ HAY DETRÁS (0.6.82; el usuario: que también se porte bien en Android y Switch). Antes se decidía por nivel y altura (de noche y
-- en cueva, todos con filo; si no, nadie): en el examen le sobraba a uno de cada tres enemigos y al monstruo le faltaba en las
-- piedras oscuras de día. Ahora se MIRA la escena, sin sombreadores: cada PEEK_T s, justo antes de dibujar a los personajes, se
-- copia muy reducida (un punto por cada PEEK px) con su luz, y se lee PEEK_WAIT fotogramas después, cuando la gráfica ya la terminó
-- (leerla en el acto la haría esperar). Con la parte OSCURA de lo que queda detrás de un cuerpo basta para acertar casi
-- siempre lo que el sombreador: el monstruo es negro; de los demás solo se pierden los de cuerpo oscuro (el rasgo `edgeDark` de su clase).
-- Sin copia (una cinemática, el primer instante), la regla de antes: Edge.simpleKind
Edge.PEEK, Edge.PEEK_T, Edge.PEEK_WAIT = 16, 0.25, 3
-- (un punto de detrás es OSCURO por debajo de esta claridad — 0..100, con FLARE —; con esta parte de puntos oscuros, filo; con menos de esta, sin él)
Edge.BEHIND_WHOLE = { 23, 0.36, 0.26 }
Edge.BEHIND_DARK  = { 20, 0.60, 0.45 }           -- (los demás, si son de cuerpo oscuro)
local peek = { n = 0, at = -math.huge }          -- la copia (canvas), la leída (data, level, camX, camY, n) y la que espera (wait)
function Edge.peekScene(scene, level, camX, camY, light)
    local now = Edge.clock()
    if peek.wait or (level == peek.level and now >= peek.at and now - peek.at < Edge.PEEK_T) then return end
    local w, h = scene:getDimensions()
    local k = 1 / Edge.PEEK
    local cw, ch = math.ceil(w * k), math.ceil(h * k)
    if not peek.canvas or peek.canvas:getWidth() ~= cw or peek.canvas:getHeight() ~= ch then
        if peek.canvas then peek.canvas:release() end
        peek.canvas = love.graphics.newCanvas(cw, ch, { dpiscale = 1 })
    end
    local f1, f2 = scene:getFilter()
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setShader()
    love.graphics.setCanvas(peek.canvas)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setBlendMode('replace', 'premultiplied')
    scene:setFilter('linear', 'linear')
    love.graphics.draw(scene, 0, 0, 0, k, k)
    if light then
        love.graphics.setBlendMode('multiply', 'premultiplied')
        love.graphics.draw(light, 0, 0, 0, w * k / light:getWidth(), h * k / light:getHeight())
    end
    love.graphics.pop()
    scene:setFilter(f1, f2)
    peek.at, peek.wait, peek.nextLevel, peek.nextX, peek.nextY = now, Edge.PEEK_WAIT, level, camX, camY
end
-- (al empezar cada fotograma, antes de abrir el lienzo de la escena)
function Edge.peekRead()
    if not peek.wait then return end
    peek.wait = peek.wait - 1
    if peek.wait > 0 then return end
    peek.wait = nil
    if peek.data then peek.data:release() end
    peek.data = peek.canvas:newImageData()
    peek.level, peek.camX, peek.camY, peek.n = peek.nextLevel, peek.nextX, peek.nextY, peek.n + 1
end

local function clarity(r, g, b)                   -- (lo mismo que `eye` del sombreador, solo la claridad)
    r, g, b = r * (r * (r * 0.305306011 + 0.682171111) + 0.012522878), g * (g * (g * 0.305306011 + 0.682171111) + 0.012522878),
              b * (b * (b * 0.305306011 + 0.682171111) + 0.012522878)
    return 116 * ((0.2126 * r + 0.7152 * g + 0.0722 * b + Edge.FLARE) / (1 + Edge.FLARE)) ^ (1 / 3) - 16
end
local MOODS
local behindBuf = {}
-- Qué parte de lo que hay detrás de `owner` en la última copia es más oscura que `dark`; nil si no se vio (más de media figura fuera)
function Edge.behind(owner, x, y, dark)
    local d = peek.data
    if not d then return nil end
    local bx, by, bw, bh = x - 30, y - 48, 60, 96
    if owner.getOuterBounds then local b = owner:getOuterBounds(behindBuf); bx, by, bw, bh = b.x, b.y, b.w, b.h end
    local P, W, H = Edge.PEEK, d:getWidth(), d:getHeight()
    local i0, j0 = math.floor((bx - peek.camX) / P + 0.5), math.floor((by - peek.camY) / P + 0.5)
    local i1, j1 = math.max(i0, math.floor((bx + bw - peek.camX) / P - 0.5)), math.max(j0, math.floor((by + bh - peek.camY) / P - 0.5))
    local tint, surf = waterOf(owner, x, y)
    local amb
    if tint then
        MOODS = MOODS or require('src/fx/Darkness').MOODS
        local lv = Edge.level or {}
        local m = MOODS[lv.light] or lv.depth and Silhouette.on(lv, y) and MOODS.cave      -- (la luz del sitio, a ojo: la copia ya la lleva)
        amb = m and m.amb
    end
    local sum, n = 0, 0
    for j = math.max(0, j0), math.min(H - 1, j1) do
        local wet = tint and (j + 0.5) * P + peek.camY >= surf
        for i = math.max(0, i0), math.min(W - 1, i1) do
            local r, g, b = d:getPixel(i, j)
            if wet then
                local a = tint[4]
                r, g, b = r * (1 - a) + tint[1] * a * (amb and amb[1] or 1), g * (1 - a) + tint[2] * a * (amb and amb[2] or 1), b * (1 - a) + tint[3] * a * (amb and amb[3] or 1)
            end
            if clarity(r, g, b) < dark then sum = sum + 1 end
            n = n + 1
        end
    end
    if n < 0.5 * (i1 - i0 + 1) * (j1 - j0 + 1) then return nil end
    return sum / n
end
local Lights, Particles
function Edge.simpleKind(level, x, y)
    if not level then return nil end
    if Silhouette.on(level, y) then
        if not level.dark then return 'light' end
        -- (a oscuras: solo lo que se ve — la linterna o el halo de un jugador —; lo demás, sin filo que lo delate)
        Lights = Lights or require 'src/world/level/Lights'
        if Lights.lit(level, x, y) then return 'light' end
        for _, p in ipairs(level.players or {}) do
            local dx, dy = (p.x or 0) - x, (p.y or 0) - y
            if dx * dx + dy * dy <= Edge.HALO * Edge.HALO then return 'light' end
        end
        return nil
    end
    -- (en fondos claros de día — nieve — NADA: probado y quitado, el usuario 2026-11-12: los sprites ya llevan su
    -- contorno oscuro justo por eso y el filo oscuro de nivel entero no quedaba bien. En modo shader se decide por
    -- píxel: ese contorno ya contrasta y no sale nada)
    return nil
end

local fade = setmetatable({}, { __mode = 'k' })     -- owner → { a, t, kind }
function Edge.alphaOf(owner) local f = fade[owner]; return f and f.a or 0 end

local DIRS = { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 }, { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } }
local tintBuf = { 0, 0, 0, 0 }
local passDepth = 0
function Edge.inPass() return passDepth > 0 end

-- LAS COPIAS NO TIENEN EFECTOS: el dibujo de un jefe se llama 9 veces (8 copias + la de verdad) y muchos apuntan algo
-- al dibujar (cuánto se movió desde el dibujo anterior, cuándo soltó polvo...), sueltan partículas o tiran del azar.
-- Durante las copias: el shader plano no se cambia, las partículas no salen, el azar es otro (el de la partida no se
-- mueve: el fondo de los menús es una carrera fija) y lo que se apunte en el dueño se deshace al acabar.
local function keepFlat() end
local function keepBlend() end
local function noEmit() end
local passRng
local function passRandom(a, b)
    passRng = passRng or love.math.newRandomGenerator(1)
    if a then return passRng:random(a, b) end
    return passRng:random()
end
local saved, savedKeys = {}, {}                     -- (reutilizadas: sin basura)
local function snapshot(owner)
    local n = 0
    for k, v in pairs(owner) do n = n + 1; savedKeys[n] = k; saved[k] = v end
    savedKeys.n = n
end
local function restore(owner)
    for k in pairs(owner) do if saved[k] == nil then owner[k] = nil end end
    for i = 1, savedKeys.n do local k = savedKeys[i]; owner[k] = saved[k]; saved[k] = nil; savedKeys[i] = nil end
end

-- Dibuja fn(dx, dy, ...) con `shader` puesto y SIN efectos (ver arriba): `dirs` = desplazamientos (las 8 copias del
-- modo simple) o nil (una vez, en su sitio: la pasada de identidad del modo shader). `keepBlendMode`: nada lo cambia
local ONE = { { 0, 0 } }
local function quietDraw(owner, shader, dirs, px, keepBlendMode, fn, ...)
    local prev = love.graphics.getShader()
    love.graphics.setShader(shader)
    Particles = Particles or require 'src/fx/Particles'
    local realSetShader, realBlend = love.graphics.setShader, love.graphics.setBlendMode
    local realEmit, realRandom = Particles.emit, math.random
    love.graphics.setShader, Particles.emit, math.random = keepFlat, noEmit, passRandom
    if keepBlendMode then love.graphics.setBlendMode = keepBlend end
    local _, _, _, sa = love.graphics.getColor()
    snapshot(owner)
    passDepth = passDepth + 1
    local ok, err = true, nil
    for _, d in ipairs(dirs or ONE) do
        love.graphics.setColor(1, 1, 1, sa)
        ok, err = pcall(fn, d[1] * px, d[2] * px, ...)
        if not ok then break end
    end
    passDepth = passDepth - 1
    restore(owner)
    love.graphics.setShader, love.graphics.setBlendMode = realSetShader, realBlend
    Particles.emit, math.random = realEmit, realRandom
    love.graphics.setShader(prev)
    if not ok then error(err, 0) end
end

-- LAS 8 COPIAS GRABADAS (0.5.348): en una escena con atlas, el dibujo del personaje se GRABA una vez (sin efectos, como
-- las copias: src/fx/Atlas.lua, Atlas.recordBegin) y las 8 copias se ponen desde lo grabado, desde las copias planas
-- (Atlas.replayFlat): el Lua del dibujo corre 2 veces (la grabación y la de verdad) en vez de 9. Las transformaciones
-- (push/translate/scale/rotate: los jefes) se graban metidas en cada trozo (0.5.350). Lo que no se puede grabar (un
-- shader, otro modo de mezcla, texto, una imagen sin copia plana aún) vuelve al camino de siempre y no se intenta grabar
-- en un rato
local recBuf = { n = 0, flat = true }
local noRec = setmetatable({}, { __mode = 'k' })    -- dueño → dibujos que faltan para volver a intentar grabarlo
local REC_BACKOFF = 30
local function recordedCopies(owner, c, alpha, px, fn, ...)
    local wait = noRec[owner]
    if wait then
        if wait > 1 then noRec[owner] = wait - 1 else noRec[owner] = nil end
        return false
    end
    Particles = Particles or require 'src/fx/Particles'
    local realEmit, realRandom = Particles.emit, math.random
    Particles.emit, math.random = noEmit, passRandom
    local _, _, _, sa = love.graphics.getColor()
    snapshot(owner)
    passDepth = passDepth + 1
    love.graphics.setColor(1, 1, 1, sa)
    Atlas.recordBegin(recBuf)
    local ok, err = pcall(fn, 0, 0, ...)
    Atlas.recordEnd()
    passDepth = passDepth - 1
    restore(owner)
    Particles.emit, math.random = realEmit, realRandom
    if not ok then error(err, 0) end
    if recBuf.fail or recBuf.noflat then noRec[owner] = REC_BACKOFF; return false end
    for i = 1, #DIRS do
        local d = DIRS[i]
        Atlas.replayFlat(recBuf, d[1] * px, d[2] * px, c, alpha)
    end
    return true
end
-- (EDGE_REC=0 lo apaga: para comparar fotos con y sin)
local recOn = os.getenv('EDGE_REC') ~= '0'

local busy = setmetatable({}, { __mode = 'k' })     -- dueños que se están dibujando ahora (Edge.draw dentro de otro)
-- ¿Lleva el filo ahora? `f` = lo que se recuerda de él (lo decidido dura al menos HOLD; se mira una vez por copia)
local function simpleWants(owner, level, x, y, f, now)
    if not (peek.data and level and peek.level == level) then
        f.seen, f.want = nil, nil
        if level and peek.nextLevel == level then return nil end      -- (la copia ya está pedida: llega en PEEK_WAIT fotogramas)
        return Edge.simpleKind(level, x, y)
    end
    if f.seen ~= peek.n then
        f.seen = peek.n
        local dark = owner.edgeDark
        if type(dark) == 'function' then dark = dark(owner) end
        local lim = Edge.isWhole(owner) and Edge.BEHIND_WHOLE or dark and Edge.BEHIND_DARK
        local c = lim and Edge.behind(owner, x, y, lim[1])
        local want = f.want
        if not lim then want = false elseif c then if c >= lim[2] then want = true elseif c < lim[3] then want = false end end
        if want ~= f.want and (f.want == nil or now - (f.since or -math.huge) >= Edge.HOLD) then f.want, f.since = want, now end
    end
    -- (a oscuras: solo lo que se ve; ni el filo delata)
    return f.want and (not level.dark or Edge.simpleKind(level, x, y)) and 'light' or nil
end

local function simpleDraw(owner, x, y, fn, ...)
    -- (dentro de las copias de otro, o el mismo dueño otra vez — una subclase que llama al dibujo de su base —: sin copias)
    if passDepth > 0 or busy[owner] then return fn(0, 0, ...) end
    -- (fuera de la pantalla el filo no se ve: sin copias. Al volver a entrar ha pasado más de FADE: sale ya puesto)
    if owner.cullDraw and not forceKind then
        local sx, sy, m = x - Edge.camX, y - Edge.camY, Edge.OFF + (owner.outerW or 0) + (owner.outerH or 0)
        if sx < -m or sx > WINDOW_W + m or sy < -m or sy > WINDOW_H + m then return fn(0, 0, ...) end
    end
    local now = Edge.clock()
    local f = fade[owner]
    if not f then f = { a = 0, t = now }; fade[owner] = f end
    local kind = forceKind or simpleWants(owner, owner.edgeLevel or Edge.level, x, y, f, now)  -- (edgeLevel: un actor de cinemática)
    local dt = math.max(0, math.min(Edge.FADE, now - f.t))
    f.t, f.on = now, kind ~= nil
    local step = dt / Edge.FADE
    if kind then f.kind = kind; f.a = math.min(1, f.a + step) else f.a = math.max(0, f.a - step) end
    local flat = f.a > 0 and f.kind and Shaders.get('silhouette_flat')
    if flat then
        local c = f.kind == 'dark' and Edge.DARK or Edge.LIGHT
        local r, g, b, sa = love.graphics.getColor()
        local px = owner.edgeThin and 1 or math.max(1, math.floor(PLAYER_SCALE / 3 + 0.5))
        tintBuf[1], tintBuf[2], tintBuf[3], tintBuf[4] = c[1], c[2], c[3], f.a * Edge.MAX_A
        flat:send('tint', tintBuf)
        -- (en una escena con atlas, las copias van SIN shader desde las copias planas: no cortan el lote — src/fx/Atlas.lua —)
        if recOn and Atlas.canRecord() and recordedCopies(owner, c, tintBuf[4], px, fn, ...) then
            -- (grabadas una vez y puestas 8: ver arriba)
        elseif Atlas.flatBegin(c, tintBuf[4], flat) then
            local ok, err = pcall(quietDraw, owner, nil, DIRS, px, false, fn, ...)
            Atlas.flatEnd()
            if not ok then error(err, 0) end
        else
            quietDraw(owner, flat, DIRS, px, false, fn, ...)
        end
        love.graphics.setColor(r, g, b, sa)
    end
    busy[owner] = true
    local ok, err = pcall(fn, 0, 0, ...)
    busy[owner] = nil
    if not ok then error(err, 0) end
end

local shaderBody                                     -- (modo shader: más abajo)
function Edge.draw(owner, x, y, fn, ...)
    if Edge.mode() == 'simple' then return simpleDraw(owner, x, y, fn, ...) end
    local f = top()
    if not f or passDepth > 0 or busy[owner] then return fn(0, 0, ...) end
    local cur = love.graphics.getCanvas()
    -- (una escena abierta y se dibuja EN ella: el cuerpo, al lienzo de los personajes; en otro lienzo — un reflejo, un
    -- lienzo propio de un jefe — se queda donde está)
    if cur == f.scene then
        f.on = true
        love.graphics.setCanvas(f.actor)
        shaderBody(f, owner, x, y, fn, ...)
        f.on = false
        love.graphics.setCanvas(f.scene)
        return
    elseif cur == f.actor then
        return shaderBody(f, owner, x, y, fn, ...)
    end
    fn(0, 0, ...)
end

-- Lo que se dibuje por fn(...) en una cinemática va con el filo forzado SUSPENDIDO (un escenario de nivel dentro)
function Edge.pauseForce() local p = forceKind; forceKind = nil; return p end
function Edge.resumeForce(p) forceKind = p end
function Edge.suspendForce(fn, ...)
    local p = Edge.pauseForce()
    local ok, err = pcall(fn, ...)
    Edge.resumeForce(p)
    if not ok then error(err, 0) end
end

-- ── Modo shader ──────────────────────────────────────────────────────────────
-- POR PERSONAJE, SPRITE ENTERO (el usuario, 2026-11-12: "lo hace o no lo hace, pero con el fundido"):
--   1. Los personajes se dibujan en el LIENZO DE LOS PERSONAJES (transparente) y, otra vez y sin efectos, su NÚMERO en
--      el LIENZO DE IDENTIDAD (cada dueño tiene uno fijo mientras exista: hasta SLOTS).
--   2. MEDIDA (edge_measure): la zona de cada personaje se reparte en K×K trozos, un fragmento por trozo, que la
--      recorren píxel a píxel (o cada `paso` px si es muy grande). Cuenta los píxeles del CONTORNO — fuera de todo
--      personaje y con un píxel SUYO (su número) a `banda` px — y cuántos se PIERDEN: ni ese píxel del borde ni los de
--      dentro hasta DEPTH px contrastan con el fondo de ese sitio (con la luz del sitio: a oscuras, fuera de la luz, no
--      cuenta: no delata). Lo de otro personaje no cuenta nunca (ni su contorno ni su cuerpo).
--   3. DECISIÓN (edge_decide): un píxel de la textura de ESTADO por número suma sus trozos. Si se pierde bastante
--      contorno y la figura no destaca (WHOLE / OTHER), su filo va hacia 1; si no, hacia 0 (en medio, sigue lo que había: no parpadea en
--      el umbral), en FADE s. El estado (alfa, ¿filo claro?, lo que quiere) vive en la GPU: nada se lee.
--   4. La composición pone el filo alrededor de TODO el sprite con el alfa de su personaje.
-- Las pasadas leen la escena y escriben en su pareja: un shader no puede leer el lienzo en que dibuja.
--
-- EL FALLO DE 0.5.214-0.5.230 (el usuario, 2026-11-15: «a oscuras no tengo el filo; a veces sale y a veces no en el
-- mismo sitio; y sale donde no hace falta, también en otras entidades»): la pasada miraba 24×24 muestras sueltas de la
-- zona (al contorno, de 2 px, le tocaban pocas y otras al moverse 1 px), contaba lo de los personajes vecinos como
-- suyo, y el «cuerpo que destaca» (VIS) contaba la cara blanca del monstruo como cuerpo visible: con el cielo estelar
-- casi negro se daba por visto, y en el umbral cambiaba con la pose. Ahora: todos los píxeles, solo los suyos, y lo de
-- dentro cuenta solo pegado al contorno (un borde oscuro fino con cuerpo de color se ve; el monstruo negro no).
--
-- EL EXAMEN (el usuario, 2026-12-30: «casi siempre lo activa cuando NO es necesario y cuando SÍ, no hay ningún contraste»;
-- tools/tests/edge_exam: miles de pantallas de todos los niveles, juzgadas a ojo y medidas). Había tres errores: la diferencia era
-- la de los números RGB y no la que se VE (el cielo azul de noche, donde se lee, salía «perdido»; la tierra y la piedra oscuras,
-- donde solo se ve la cara, no); la luz de color se contaba como gris y el tinte del agua no contaba; y solo se miraba el
-- contorno: a un Crabby de cuerpo blanco le salía el filo por sus patas negras. Ahora: color como lo ve el ojo, con su luz y su
-- agua, y dos preguntas: ¿cuánto contorno se pierde? y ¿cuánto de la FIGURA ENTERA destaca de lo que tiene justo detrás?
-- Con dos varas de medir: el MONSTRUO (lo que se maneja: `whole`) tiene que leerse entero; a un enemigo basta con verlo.
--                                     parte del contorno que se pierde: filo / sin filo · parte de la figura que se ve: filo / sin filo
Edge.WHOLE = { 0.20, 0.14, 0.80, 0.87 }          -- (entre medias sigue lo que había: no parpadea en el umbral)
Edge.OTHER = { 0.50, 0.38, 0.30, 0.38 }
Edge.HOLD = 0.6                                  -- s que aguanta lo decidido antes de poder cambiar otra vez (al andar, sin parpadeos)
Edge.DEPTH = 9                                   -- px hacia dentro que se miran tras el borde (pasa el contorno oscuro
                                                 -- de 1 px de arte de un sprite a ×4..×8 y llega a su cuerpo)
Edge.SLOTS = 255                                 -- números de personaje (el 0 = ninguno; caben en un canal de 8 bits)
local K, MAXI = 12, 15                           -- trozos por lado de cada zona · muestras por lado de cada trozo
local CELLS = 16                                 -- números por fila del lienzo de medidas (16×16 = 256)

Shaders.define('edge_id', [[
    extern float slot;
    vec4 effect(vec4 c, Image t, vec2 uv, vec2 sc) {
        if (Texel(t, uv).a < 0.02) discard;
        return vec4(slot / 255.0, 0.0, 0.0, 1.0);
    }
]])

-- CONTRASTE DE COLOR (0.5.214; el usuario: «no solo luminosidad: el contraste del color»; 0.6.82: el que se VE, ΔE de CIELAB).
-- Lo que sale de cada trozo: r = 128 ± contorno / 2 (+ = fondo oscuro), g = contorno perdido, b = figura, a = figura que se ve (/ 255)
Shaders.define('edge_measure', [[
    extern Image actors;
    extern Image ids;
    extern Image scene;
    extern Image light;
    extern vec2 lightK;
    extern vec2 size;          // tamaño de la escena (px)
    extern vec4 box;           // zona del personaje (px de la escena): x0, y0, x1, y1
    extern vec2 tsize;         // px de cada trozo
    extern vec2 origin;        // esquina de sus trozos en el lienzo de medidas (px)
    extern vec4 th;            // T_LO, T_HI, L_LO, L_HI
    extern vec4 cfg;           // número, paso, banda, FLARE
    extern vec4 tint;          // el tinte del agua en la que está (a = 0: seco)
    extern float waterY;       // … desde esta altura para abajo (px de la escena)
    extern vec3 probe;         // las 3 distancias hacia dentro tras el borde
    float lum(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }
    // el color como llega al ojo (CIELAB, con la luz del cuarto reflejada)
    vec3 eye(vec3 c, vec3 L, float y) {
        if (y >= waterY) c = mix(c, tint.rgb, tint.a);
        c = clamp(c * L, 0.0, 1.0);
        c = c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878);       // (sRGB → luz)
        vec3 t = vec3(dot(c, vec3(0.4339, 0.3762, 0.1899)), dot(c, vec3(0.2126, 0.7152, 0.0722)), dot(c, vec3(0.0177, 0.1095, 0.8728)));
        t = pow((t + cfg.w) / (1.0 + cfg.w), vec3(1.0 / 3.0));
        // (el tono pesa el 30 %: negro sobre azul marino son números muy distintos y a la vista casi lo mismo)
        return vec3(116.0 * t.y - 16.0, 150.0 * (t.x - t.y), 60.0 * (t.y - t.z));
    }
    // ¿es SUYO el píxel (en px de la escena)?
    bool mine(vec2 q) {
        if (q.x < 0.0 || q.y < 0.0 || q.x >= size.x || q.y >= size.y) return false;
        vec2 u = q / size;
        return Texel(actors, u).a > 0.0 && abs(Texel(ids, u).r * 255.0 - cfg.x) < 0.5;
    }
    vec4 effect(vec4 col, Image t, vec2 uv, vec2 sc) {
        vec2 start = box.xy + floor(sc - origin) * tsize;
        vec2 stop = min(start + tsize, box.zw);
        float total = 0.0, lost = 0.0, darkBg = 0.0, body = 0.0, seen = 0.0;
        float s = cfg.y, band = cfg.z;
        for (int j = 0; j < ]]..MAXI..[[; j++) {
            float y = start.y + float(j) * s + 0.5;
            if (y >= stop.y) break;
            for (int i = 0; i < ]]..MAXI..[[; i++) {
                float x = start.x + float(i) * s + 0.5;
                if (x >= stop.x) break;
                vec2 p = vec2(x, y);
                vec4 here = Texel(actors, p / size);
                if (here.a > 0.0) {                                       // (dentro de un personaje: no es contorno)
                    if (mine(p)) {
                        vec3 La = Texel(light, p / size * lightK).rgb;
                        body += 1.0;
                        seen += smoothstep(th.x, th.y, distance(eye(here.rgb / here.a, La, y), eye(Texel(scene, p / size).rgb, La, y)));
                    }
                    continue;
                }
                // el píxel SUYO más opaco a `banda` px, y hacia dónde queda (hacia dentro)
                vec2 dir = vec2(0.0);
                float best = 0.0;
                vec2 ds[4];
                ds[0] = vec2(1.0, 0.0); ds[1] = vec2(-1.0, 0.0); ds[2] = vec2(0.0, 1.0); ds[3] = vec2(0.0, -1.0);
                for (int k = 0; k < 4; k++) {
                    vec2 q = p + ds[k] * band;
                    if (!mine(q)) continue;
                    float qa = Texel(actors, q / size).a;
                    if (qa > best) { best = qa; dir = ds[k]; }
                }
                if (best <= 0.0) continue;
                vec2 qp = p + dir * band;
                vec4 qc = Texel(actors, qp / size);
                vec3 L = Texel(light, p / size * lightK).rgb;
                vec3 back = Texel(scene, p / size).rgb, bg = eye(back, L, y);
                float vis = smoothstep(th.x, th.y, distance(eye(qc.rgb / qc.a, L, y), bg));
                // lo de DENTRO, pegado al borde: un contorno oscuro fino con el cuerpo de color se ve igual
                for (int k = 0; k < 3; k++) {
                    vec2 r = qp + dir * probe[k];
                    if (!mine(r)) continue;
                    vec4 rc = Texel(actors, r / size);
                    vis = max(vis, smoothstep(th.x, th.y, distance(eye(rc.rgb / rc.a, L, y), bg)));
                }
                total += 1.0;
                lost += (1.0 - vis) * smoothstep(th.z, th.w, lum(L));
                darkBg += (lum(back * L) < 0.5) ? 1.0 : -1.0;
            }
        }
        return vec4((128.0 + (darkBg >= 0.0 ? 0.5 : -0.5) * total) / 255.0, lost / 255.0, body / 255.0, seen / 255.0);
    }
]])

Shaders.define('edge_decide', [[
    extern Image meas;
    extern Image prev;
    extern vec2 measSize;
    extern vec2 origin;        // esquina de sus trozos en el lienzo de medidas (px)
    extern vec3 step;          // dt / FADE, reiniciar (1/0), dt / HOLD
    extern vec4 need;          // contorno perdido: filo, sin filo · figura que se ve: filo, sin filo
    extern float statsW;       // ancho de la textura de estado (este píxel = sc.x)
    vec4 effect(vec4 col, Image t, vec2 uv, vec2 sc) {
        float total = 0.0, dark = 0.0;
        vec3 sum = vec3(0.0);                               // contorno perdido, figura, figura que se ve
        for (int j = 0; j < ]]..K..[[; j++) {
            for (int i = 0; i < ]]..K..[[; i++) {
                vec4 m = Texel(meas, (origin + vec2(float(i), float(j)) + 0.5) / measSize);
                float n = (m.r * 255.0 - 128.0) * 2.0;
                total += abs(n);
                dark += max(n, 0.0);
                sum += m.gba * 255.0;
            }
        }
        vec4 was = Texel(prev, vec2(sc.x / statsW, 0.5));
        bool reset = step.y > 0.5;
        float a = reset ? 0.0 : was.r;
        float want = reset ? 0.0 : was.b;
        float lightEdge = was.g;
        float before = want, hold = reset ? 1.0 : min(1.0, was.a + step.z);    // (1 = ya puede cambiar)
        if (total > 0.5) {
            float r = sum.x / total, v = sum.y > 0.5 ? sum.z / sum.y : 0.0;
            if (r >= need.x && v < need.z) want = 1.0; else if (r < need.y || v > need.w) want = 0.0;    // (en medio: lo que había)
            float d = dark / total;
            if (reset) lightEdge = (d >= 0.5) ? 1.0 : 0.0;
            else if (d >= 0.6) lightEdge = 1.0; else if (d <= 0.4) lightEdge = 0.0;
        }
        if (hold < 1.0) want = before;
        if (abs(want - before) > 0.5) hold = 0.0;
        a = (want > a) ? min(want, a + step.x) : max(want, a - step.x);
        return vec4(a, lightEdge, want, hold);
    }
]])

Shaders.define('edge_composite', [[
    extern Image actors;
    extern Image ids;
    extern Image stats;
    extern vec2 texel;         // 1 / tamaño
    extern float W;
    extern float slots;        // ancho de la textura de estado
    extern vec3 lightC;
    extern vec3 darkC;
    extern float maxA;
    vec4 effect(vec4 col, Image scene, vec2 uv, vec2 sc) {
        vec4 s = Texel(scene, uv);
        vec4 a = Texel(actors, uv);
        if (a.a > 0.0) return vec4(a.rgb + s.rgb * (1.0 - a.a), a.a + s.a * (1.0 - a.a));
        float n = 0.0;
        vec2 at = uv;
        for (int dy = -1; dy <= 1; dy++) {
            for (int dx = -1; dx <= 1; dx++) {
                if (dx == 0 && dy == 0) continue;
                for (int k = 1; k <= 4; k++) {
                    if (float(k) > W) break;
                    vec2 q = uv + vec2(float(dx), float(dy)) * texel * float(k);
                    if (q.x < 0.0 || q.y < 0.0 || q.x > 1.0 || q.y > 1.0) continue;
                    float pa = Texel(actors, q).a;
                    if (pa > n) { n = pa; at = q; }
                }
            }
        }
        if (n <= 0.0) return s;
        float id = floor(Texel(ids, at).r * 255.0 + 0.5);
        if (id < 0.5) return s;
        vec4 st = Texel(stats, vec2((id + 0.5) / slots, 0.5));
        float k = st.r * maxA * n;
        if (k <= 0.0) return s;
        vec3 e = (st.g > 0.5) ? lightC : darkC;
        return vec4(s.rgb * (1.0 - k) + e * k, s.a * (1.0 - k) + k);
    }
]])

-- Números fijos por dueño (mientras exista): el estado de su filo es el píxel `slot` de la textura de estado
local slotOf = setmetatable({}, { __mode = 'k' })
local ownerOf = setmetatable({}, { __mode = 'v' })
local lastT, fresh, used = {}, {}, {}
local function slotFor(owner)
    local now = Edge.clock()
    local s = slotOf[owner]
    if s and ownerOf[s] == owner then used[s] = now; return s end
    -- (uno libre; si no queda ninguno — entidades de niveles anteriores que aún no recogió la basura —, el que lleva más
    -- tiempo sin dibujarse: su dueño, si vuelve, empieza de nuevo con el filo apagado)
    local pick, oldest = nil, math.huge
    for i = 1, Edge.SLOTS do
        if ownerOf[i] == nil then pick = i; break end
        if (used[i] or -math.huge) < oldest then pick, oldest = i, used[i] or -math.huge end
    end
    local old = ownerOf[pick]
    if old then slotOf[old] = nil end
    ownerOf[pick], slotOf[owner], fresh[pick], lastT[pick], used[pick] = owner, pick, true, nil, now
    return pick
end
Edge._slotFor = slotFor                             -- (para las pruebas)
Edge._top = top                                     -- (para las pruebas: la escena abierta)

-- La ZONA del personaje en pantalla (su caja de golpe con margen; sin ella, una de tamaño de monstruo): en el mundo
-- (x, y) y con la cámara de la escena (Edge.camX / camY; 0 donde todo va ya trasladado), por la transformación actual
Edge.camX, Edge.camY = 0, 0
local boundsBuf = {}
local function screenBox(owner, x, y)
    local bx, by, bw, bh
    if owner.getOuterBounds then
        local b = owner:getOuterBounds(boundsBuf)
        bx, by, bw, bh = b.x, b.y, b.w, b.h
    else
        bw, bh = owner.edgeW or 100, owner.edgeH or 130
        bx, by = x - bw / 2, y - bh / 2
    end
    local m = math.max(16, 0.4 * math.max(bw, bh))
    local x0, y0 = love.graphics.transformPoint(bx - m - Edge.camX, by - m - Edge.camY)
    local x1, y1 = love.graphics.transformPoint(bx + bw + m - Edge.camX, by + bh + m - Edge.camY)
    return math.min(x0, x1), math.min(y0, y1), math.max(x0, x1), math.max(y0, y1)
end

local idShader
shaderBody = function(f, owner, x, y, fn, ...)
    busy[owner] = true
    local ok, err = pcall(fn, 0, 0, ...)
    busy[owner] = nil
    if not ok then error(err, 0) end
    local slot = slotFor(owner)
    idShader = idShader or Shaders.get('edge_id')
    if not (slot and idShader) then return end
    -- (el mismo dueño dos veces en la escena: una zona que abarca las dos; si no, la segunda decisión — con dt 0 —
    -- pisaba a la primera y su fundido no avanzaba)
    local x0, y0, x1, y1 = screenBox(owner, x, y)
    local tint, wy = waterOf(owner, x, y)
    if tint then local _; _, wy = love.graphics.transformPoint(0, wy - Edge.camY) end
    local b
    for i = 1, f.nSlots do if f.boxes[i].slot == slot then b = f.boxes[i]; break end end
    if b then
        b[1], b[2], b[3], b[4] = math.min(b[1], x0), math.min(b[2], y0), math.max(b[3], x1), math.max(b[4], y1)
    else
        local n = f.nSlots + 1
        f.nSlots = n
        b = f.boxes[n] or {}
        f.boxes[n] = b
        b.slot, b[1], b[2], b[3], b[4] = slot, x0, y0, x1, y1
    end
    b.tint, b.waterY = tint, wy
    b.whole = Edge.isWhole(owner)
    local cur = love.graphics.getCanvas()
    love.graphics.setCanvas(f.ids)
    local bm, am = love.graphics.getBlendMode()
    love.graphics.setBlendMode('replace', 'premultiplied')
    idShader:send('slot', slot)
    quietDraw(owner, idShader, nil, 0, true, fn, ...)
    love.graphics.setBlendMode(bm, am)
    love.graphics.setCanvas(cur)
end

local partner = setmetatable({}, { __mode = 'k' })  -- lienzo de la escena → su pareja (mismo tamaño)
local whiteImg
local function sized(cv, w, h)
    if cv and cv:getWidth() == w and cv:getHeight() == h then return cv end
    local c = love.graphics.newCanvas(w, h)
    c:setFilter('nearest', 'nearest')
    return c
end
-- ESCENAS ABIERTAS, una dentro de otra (una cinemática entera — Edge.scene — y dentro un decorado — Stage.drawSet —):
-- cada nivel con su lienzo de personajes. `on` = el destino es ahora el de los personajes

-- Abre una escena en `scene` (el destino sigue siendo la escena): lo que se dibuje por Edge.draw irá a los personajes
function Edge.open(scene)
    depth = depth + 1
    local f = stack[depth] or {}
    stack[depth] = f
    local w, h = scene:getDimensions()
    actorPool[depth] = sized(actorPool[depth], w, h)
    idPool[depth] = sized(idPool[depth], w, h)
    f.scene, f.actor, f.ids, f.on, f.overUsed = scene, actorPool[depth], idPool[depth], false, false
    f.nSlots, f.boxes = 0, f.boxes or {}
    love.graphics.setCanvas(f.ids)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setCanvas(f.actor)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.setCanvas(scene)
end

-- Abre una escena y empieza a dibujar personajes: el lienzo de los personajes pasa a ser el destino
function Edge.begin(scene)
    Edge.open(scene)
    local f = top()
    f.on = true
    love.graphics.setCanvas(f.actor)
end

-- La textura de ESTADO (por número: alfa del filo, ¿filo claro?, lo que quiere, cuánto lleva así), en dos para ir y volver; y el lienzo
-- de MEDIDAS (por número, K×K trozos: contorno, perdido, fondo oscuro — /255 —)
local statsA, statsB, meas
local buf2a, buf2b, buf2c, buf2d, buf3 = { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0 }, { 0, 0, 0 }
local buf4a, buf4b, buf4c = { 0, 0, 0, 0 }, { 0, 0, 0, 0 }, { 0, 0, 0, 0 }
local function statsCanvas()
    if not statsA then
        statsA = sized(nil, Edge.SLOTS + 1, 1)
        statsB = sized(nil, Edge.SLOTS + 1, 1)
        for _, c in ipairs({ statsA, statsB }) do love.graphics.setCanvas(c); love.graphics.clear(0, 0, 0, 1) end
    end
    return statsA
end
local function measCanvas()
    if not meas then
        -- (en coma flotante si se puede: las sumas, sin redondeo de 8 bits; si no, también sirve)
        local fmts = love.graphics.getCanvasFormats and love.graphics.getCanvasFormats(true) or {}
        meas = love.graphics.newCanvas(CELLS * K, CELLS * K, { format = fmts.rgba16f and 'rgba16f' or nil, dpiscale = 1 })
        meas:setFilter('nearest', 'nearest')
    end
    return meas
end
local function cellOf(s) return (s % CELLS) * K, math.floor(s / CELLS) * K end
function Edge.stateOf(owner)                         -- (para las pruebas: alfa y ¿filo claro? del modo shader)
    local s = slotOf[owner]
    if not (s and statsA) then return 0, 0 end
    local r, g = statsA:newImageData():getPixel(s, 0)
    return r, g
end
function Edge.wantOf(owner)                          -- (para las pruebas: ¿lo quiere ahora?, sin esperar al fundido; en los dos modos)
    if Edge.mode() == 'simple' then return fade[owner] ~= nil and fade[owner].on == true end
    local s = slotOf[owner]
    if not (s and statsA) then return false end
    local _, _, b = statsA:newImageData():getPixel(s, 0)
    return b > 0.5
end
-- (para las pruebas: la última medida — píxeles del contorno, parte que se pierde, parte con fondo oscuro, parte de la figura que se ve —)
function Edge.measureOf(owner)
    local s = slotOf[owner]
    if not (s and meas) then return 0, 0, 0, 0 end
    local d = meas:newImageData()
    local cx, cy = cellOf(s)
    local t, l, k, body, seen = 0, 0, 0, 0, 0
    for j = 0, K - 1 do
        for i = 0, K - 1 do
            local r, g, b, a = d:getPixel(cx + i, cy + j)
            local n = (r * 255 - 128) * 2
            t, k, l, body, seen = t + math.abs(n), k + math.max(n, 0), l + g * 255, body + b * 255, seen + a * 255
        end
    end
    if t <= 0.5 then return 0, 0, 0, 0 end
    return math.floor(t + 0.5), l / t, k / t, body > 0 and seen / body or 0
end

local DRY = { 0, 0, 0, 0 }
local function whiteTex()
    if not whiteImg then
        local d = love.image.newImageData(1, 1); d:setPixel(0, 0, 1, 1, 1, 1)
        whiteImg = love.graphics.newImage(d)
    end
    return whiteImg
end

-- Mide y decide el filo de cada personaje dibujado en esta escena (ver arriba)
local function decide(f, scene, light, w, h)
    local mh, dh = Shaders.get('edge_measure'), Shaders.get('edge_decide')
    if not (mh and dh) or f.nSlots == 0 then return end
    statsCanvas()
    local mc = measCanvas()
    love.graphics.setBlendMode('replace', 'premultiplied')
    -- 1. MEDIDA: K×K fragmentos por personaje, cada uno con su trozo de la zona
    love.graphics.setCanvas(mc)
    love.graphics.setShader(mh)
    mh:send('actors', f.actor)
    mh:send('ids', f.ids)
    mh:send('scene', scene)
    mh:send('light', light or whiteTex())
    if light then buf2a[1], buf2a[2] = w / (light:getWidth() * 4), h / (light:getHeight() * 4) else buf2a[1], buf2a[2] = 1, 1 end
    mh:send('lightK', buf2a)
    buf2b[1], buf2b[2] = w, h
    mh:send('size', buf2b)
    buf4a[1], buf4a[2], buf4a[3], buf4a[4] = Edge.T_LO, Edge.T_HI, Edge.L_LO, Edge.L_HI
    mh:send('th', buf4a)
    local dp = Edge.DEPTH
    buf3[1], buf3[2], buf3[3] = math.max(1, math.floor(dp / 3)), math.max(1, math.floor(dp * 2 / 3)), dp
    mh:send('probe', buf3)
    for i = 1, f.nSlots do
        local b = f.boxes[i]
        -- (la zona, recortada a la escena y en px enteros: lo que queda fuera no se ve ni se mide)
        local x0, y0 = math.max(0, math.floor(b[1])), math.max(0, math.floor(b[2]))
        local x1, y1 = math.min(w, math.ceil(b[3])), math.min(h, math.ceil(b[4]))
        if x1 < x0 then x1 = x0 end
        if y1 < y0 then y1 = y0 end
        local tw, th = math.max(1, math.ceil((x1 - x0) / K)), math.max(1, math.ceil((y1 - y0) / K))
        local stride = math.max(1, math.ceil(math.max(tw, th) / MAXI))   -- (zonas muy grandes: cada `stride` px)
        buf4b[1], buf4b[2], buf4b[3], buf4b[4] = x0, y0, x1, y1
        mh:send('box', buf4b)
        buf2c[1], buf2c[2] = tw, th
        mh:send('tsize', buf2c)
        local cx, cy = cellOf(b.slot)
        buf2d[1], buf2d[2] = cx, cy
        mh:send('origin', buf2d)
        buf4c[1], buf4c[2], buf4c[3], buf4c[4] = b.slot, stride, math.max(Edge.W, stride), Edge.FLARE
        mh:send('cfg', buf4c)
        mh:send('tint', b.tint or DRY)
        mh:send('waterY', b.tint and b.waterY or 1e6)
        love.graphics.rectangle('fill', cx, cy, K, K)
    end
    -- 2. DECISIÓN: un píxel de estado por personaje
    local now = Edge.clock()
    love.graphics.setCanvas(statsB)
    love.graphics.setShader()
    love.graphics.draw(statsA, 0, 0)                -- (los que no se dibujan ahora se quedan como estaban)
    love.graphics.setShader(dh)
    dh:send('meas', mc)
    dh:send('prev', statsA)
    buf2b[1], buf2b[2] = mc:getWidth(), mc:getHeight()
    dh:send('measSize', buf2b)
    dh:send('statsW', Edge.SLOTS + 1)
    for i = 1, f.nSlots do
        local s = f.boxes[i].slot
        local dt = lastT[s] and math.max(0, math.min(Edge.FADE, now - lastT[s])) or 0
        lastT[s] = now
        local cx, cy = cellOf(s)
        buf2d[1], buf2d[2] = cx, cy
        dh:send('origin', buf2d)
        buf3[1], buf3[2], buf3[3] = dt / Edge.FADE, fresh[s] and 1 or 0, dt / Edge.HOLD
        dh:send('step', buf3)
        dh:send('need', f.boxes[i].whole and Edge.WHOLE or Edge.OTHER)
        fresh[s] = nil
        love.graphics.rectangle('fill', s, 0, 1, 1)
    end
    statsA, statsB = statsB, statsA
    love.graphics.setShader()
end

-- Suelta la pareja de un lienzo de escena que se va a soltar
function Edge.forget(scene)
    local p = partner[scene]
    partner[scene] = nil
    if p then p:release() end
end

-- Junta la escena y los personajes con el filo en la pareja de la escena; la deja de destino y la devuelve
function Edge.finish(light)
    local f = top()
    depth = depth - 1
    local scene, actorCv, overCv = f.scene, f.actor, f.overUsed and f.over
    local w, h = scene:getDimensions()
    local out = sized(partner[scene], w, h)
    partner[scene] = out
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setColor(1, 1, 1, 1)
    decide(f, scene, light, w, h)
    local sh = Shaders.get('edge_composite')
    sh:send('actors', actorCv)
    sh:send('ids', f.ids)
    sh:send('stats', statsCanvas())
    buf2b[1], buf2b[2] = 1 / w, 1 / h
    sh:send('texel', buf2b)
    sh:send('W', Edge.W)
    sh:send('slots', Edge.SLOTS + 1)
    sh:send('lightC', Edge.LIGHT)
    sh:send('darkC', Edge.DARK)
    sh:send('maxA', Edge.MAX_A)
    love.graphics.setCanvas(out)
    love.graphics.setShader(sh)
    love.graphics.setBlendMode('replace', 'premultiplied')
    love.graphics.draw(scene, 0, 0)
    love.graphics.setShader()
    if overCv then                                   -- (lo de ENCIMA de los personajes: Edge.over)
        love.graphics.setBlendMode('alpha', 'premultiplied')
        love.graphics.draw(overCv, 0, 0)
    end
    love.graphics.pop()
    f.scene, f.actor, f.ids, f.on, f.overUsed, f.nSlots = nil, nil, nil, false, false, 0
    love.graphics.setCanvas(out)
    return out
end

-- ¿Es una FUENTE DE LUZ ahora? (el usuario, 2026-11-12: el Saltarín de cueva con su farol no lleva filo: él es la
-- luz). Genérico: una entidad cuya `lights()` da alguna luz centrada en ella (dentro de su caja, con margen); las que
-- da lejos — las bolas de fuego del mortero — no cuentan
local litBuf = {}
function Edge.selfLit(e)
    if not e.lights then return false end
    local list = e:lights()
    if not list or #list == 0 then return false end
    local bx, by, bw, bh
    if e.getOuterBounds then
        local b = e:getOuterBounds(litBuf)
        bx, by, bw, bh = b.x, b.y, b.w, b.h
    else
        bx, by, bw, bh = (e.x or 0) - 32, (e.y or 0) - 32, 64, 64
    end
    local m = 0.5 * math.max(bw, bh)
    for _, L in ipairs(list) do
        local lx, ly = L.x or e.x, L.y or e.y
        if lx >= bx - m and lx <= bx + bw + m and ly >= by - m and ly <= by + bh + m then return true end
    end
    return false
end

-- ¿Va al lienzo de los personajes? (modo shader y el rasgo `edge`)
function Edge.wants(e) return e.edge == true end

function Edge.direct(fn, ...)
    if passDepth > 0 then return end                 -- (las copias del modo simple: solo el cuerpo)
    local f = top()
    if f and f.on and love.graphics.getCanvas() == f.actor then   -- (modo shader: a la escena, no a los personajes)
        f.on = false
        love.graphics.setCanvas(f.scene)
        local a, b, c = fn(...)
        f.on = true
        love.graphics.setCanvas(f.actor)
        return a, b, c
    end
    return fn(...)
end

-- Lo que dibuje fn(...) va SIN borde y ENCIMA de los personajes (estrellas de delante, nombres, focos, lo que cae
-- encima): en modo shader, a un lienzo que se pone sobre la escena ya juntada; si no, como Edge.direct
function Edge.over(fn, ...)
    if passDepth > 0 then return end
    local f = top()
    local cur = love.graphics.getCanvas()
    if f and (cur == f.actor or cur == f.scene) then
        if not f.overUsed then
            local w, h = f.scene:getDimensions()
            overPool[depth] = sized(overPool[depth], w, h)
            f.over, f.overUsed = overPool[depth], true
            love.graphics.setCanvas(f.over)
            love.graphics.clear(0, 0, 0, 0)
        end
        love.graphics.setCanvas(f.over)
        local a, b, c = fn(...)
        love.graphics.setCanvas(cur)
        return a, b, c
    end
    return fn(...)
end

-- UNA ESCENA SUELTA (cada plano de una cinemática: src/story/Film.lua): fn(...) se dibuja en un lienzo propio con una
-- escena abierta — los monstruos (Edge.draw) a los personajes, lo demás de fondo — y el resultado, ya con el filo, va
-- a donde se estaba dibujando. `o.simple` = el filo del modo simple, forzado mientras dura ('light': el monstruo es
-- casi negro y en las cinemáticas siempre lo llevaba)
local sceneCvs = {}
function Edge.scene(fn, o, ...)
    if Edge.mode() ~= 'shader' then
        local prevForce = forceKind
        forceKind = o and o.simple
        local ok, err = pcall(fn, ...)
        forceKind = prevForce
        if not ok then error(err, 0) end
        return
    end
    local d = depth + 1
    sceneCvs[d] = sized(sceneCvs[d], WINDOW_W, WINDOW_H)
    local cv = sceneCvs[d]
    love.graphics.push('all')
    love.graphics.origin()
    love.graphics.setScissor()
    love.graphics.setCanvas(cv)
    love.graphics.clear(0, 0, 0, 1)
    local pcx, pcy = Edge.camX, Edge.camY
    Edge.camX, Edge.camY = 0, 0
    Edge.open(cv)
    local ok, err = pcall(fn, ...)
    Edge.camX, Edge.camY = pcx, pcy
    if not ok then while depth >= d do depth = depth - 1 end; love.graphics.pop(); error(err, 0) end
    local out = Edge.finish(nil)
    love.graphics.pop()
    love.graphics.push('all')
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setBlendMode('alpha', 'premultiplied')
    love.graphics.draw(out, 0, 0)
    love.graphics.pop()
end

return Edge
