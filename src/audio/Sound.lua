-- src/audio/Sound.lua
local Music = require 'src/audio/Music'
local Sound = {}

local sources = {}
local music   = nil
local tracked = {}   -- fuentes rastreadas para stop/isPlaying individuales
local loops   = {}   -- name -> fuente del bucle de las pistas con intro (Sound.loadMusic)
local levelMusic = nil   -- pista que MANDA cuando se pide 'level' (p. ej. la del jefe)
local baseLevelMusic = nil   -- música del nivel actual (su campo "music"; nil = la de siempre)
local trackVol = {}          -- id -> volumen de la pista (assets/music/index.json)
local origin  = {}   -- name -> ruta del archivo de cada sonido
Sound._origin = origin

-- ── El catálogo: assets/sounds/index.json ─────────────────────────────────────
-- Cada sonido: su id (el de Sound.play), su archivo y, si los lleva, `gain` (ganancia horneada en las muestras al
-- cargar, para que todos se oigan parecido: ≈ -12 dBFS; puede pasar de 1), `range` (× el alcance) y `echo` (su peso en
-- el eco). Un sonido nuevo = su archivo + una línea en el índice.
local INDEX = 'assets/sounds/index.json'
local CATALOG, GAIN, RANGE, ECHO_W = {}, {}, {}, {}
do
    local ok, idx = pcall(function() return require('libs/json').decode(love.filesystem.read(INDEX)) end)
    if ok and type(idx) == 'table' then CATALOG = idx.sounds or {} else print('[Sound] no se pudo leer ' .. INDEX) end
    for _, e in ipairs(CATALOG) do
        GAIN[e.id], RANGE[e.id], ECHO_W[e.id] = e.gain, e.range, e.echo
    end
end
Sound.GAIN, Sound.CATALOG = GAIN, CATALOG

local function scaled(sd, g)
    if not g or g == 1 then return sd end
    local ch, n = sd:getChannelCount(), sd:getSampleCount()
    for i = 0, n - 1 do
        for c = 1, ch do
            local v = sd:getSample(i, c) * g
            sd:setSample(i, c, v > 1 and 1 or (v < -1 and -1 or v))
        end
    end
    return sd
end

-- Volumen de las OPCIONES (0..1; src/core/Settings.lua): × todo lo que suena. Las muestras y las pistas se mezclan a 1.
local musicK, sfxK = 1, 1
-- (la VELOCIDAD de la música: 1 normal; al quedar poco tiempo, más rápida — src/audio/Hurry.lua —; LÖVE sube el tono a la vez)
local musicRate = 1
-- RITMO DEL MUNDO (las zonas de gravedad, src/audio/GravityAudio.lua): × el tono de TODO lo que suena (efectos, ecos,
-- bucles) y, salvo que se pida lo contrario (niveles con reloj de compás), de la música, encima de su musicRate
local worldRate, worldMusic = 1, true
local function mRate() return musicRate * (worldMusic and worldRate or 1) end
local matchN = 0             -- (cuántas veces se dejó una partida: GravityAudio se reinicia sin sonar)
function Sound.setVolumes(mus, sfx)
    if Sound.endFade then Sound.endFade() end               -- (si estaba subiendo, al volumen que iba)
    if music and musicK > 0 then music:setVolume(music:getVolume() / musicK * mus)
    elseif music then music:setVolume(mus * 0.7) end        -- (estaba a 0: su volumen se perdió; el de casi todas)
    musicK, sfxK = mus, sfx
end

local voices = {}                     -- las voces de cada sonido (ver playClone): [name] = { n = siguiente a pisar, [i] }
local function load(name, path, stype)
    voices[name] = nil                -- (sus voces eran copias del sonido anterior)
    local g = GAIN[name]
    if g and g ~= 1 and stype == 'static' then
        -- Ganancia horneada en las muestras
        local ok, sd = pcall(love.sound.newSoundData, path)
        if ok then
            sources[name] = love.audio.newSource(scaled(sd, g), 'static')
            origin[name]  = path
            return
        end
    end
    local ok, result = pcall(love.audio.newSource, path, stype)
    if ok then
        sources[name] = result
        origin[name]  = path
    else
        sources[name] = nil
        print("[Sound] No se encontró: " .. path)
    end
end

function Sound.load()
    for _, e in ipairs(CATALOG) do load(e.id, e.file, e.stream and 'stream' or 'static') end
    if sources['drowning'] then sources['drowning']:setLooping(false) end
    -- Música: todas las pistas del índice (assets/music/index.json)
    for _, tr in ipairs(Music.list) do Sound.loadTrack(tr) end
end

-- Carga una pista del catálogo de música (src/audio/Music.lua)
function Sound.loadTrack(tr)
    trackVol[tr.id] = tr.volume
    if tr.pending then return end                    -- (hueco: su archivo aún no existe)
    if tr.intro then
        Sound.loadMusic(tr.id, tr.intro, tr.loopFile)
    elseif tr.loopFile then
        Sound.loadMusic(tr.id, nil, tr.loopFile)
    else
        load(tr.id, tr.file, 'stream')
        if sources[tr.id] then sources[tr.id]:setLooping(tr.loops) end
    end
end

-- Pista con INTRO + BUCLE: suena la intro una vez y después el bucle para
-- siempre (el cambio lo hace Sound.update). Se reproduce con playMusic(name).
function Sound.loadMusic(name, introPath, loopPath)
    if introPath then load(name, introPath, 'stream') end
    local ok, src = pcall(love.audio.newSource, loopPath, 'stream')
    if ok then
        src:setLooping(true)
        loops[name] = src
        if not sources[name] then sources[name] = src end   -- sin intro: solo el bucle
    else
        print("[Sound] No se encontró: " .. loopPath)
    end
end

-- ── Sonido en el mundo: atenuación por distancia ────────────────────────────
-- El juego pone el OYENTE (el jugador local) con lo que enseña su CÁMARA y,
-- mientras simula algo que está en el mundo, el EMISOR (la entidad, el
-- jugador...). Manda la cámara, no el jugador (el usuario, 2026-12-25: «si se
-- puede ver, mínimo debería poder escucharse»): entero en el centro de la
-- pantalla, al EDGE en su borde — por lejos que llegue el zoom de una sala de
-- puzle — y fuera de ella se apaga con la distancia al borde.
-- Sin cámara (arneses), por la distancia al oyente: entero hasta NEAR px,
-- nada a partir de FAR. Media pantalla de siempre = HALF px.
-- Los sonidos sin emisor (menús, avisos, los del propio jugador) suenan igual.
-- Online cada cliente calcula SU volumen: los eventos de sonido traen x, y.
Sound.NEAR = 480
Sound.FAR  = 1400
Sound.EDGE = 0.6
local HALF = 640
-- Alcance por sonido (`range` en el índice: multiplica NEAR y FAR): lo que hace algo enorme se oye en toda la arena
-- (un jefe que la cruza no debe quedarse mudo)
Sound.RANGE = RANGE
local listenerX, listenerY = nil, nil
local viewX0, viewY0, viewX1, viewY1 = nil, nil, nil, nil
local emitterX, emitterY   = nil, nil

-- (x, y) = quien escucha; x0, y0, x1, y1 = el trozo del mundo que enseña la cámara
function Sound.setListener(x, y, x0, y0, x1, y1)
    listenerX, listenerY = x, y
    viewX0, viewY0, viewX1, viewY1 = x0, y0, x1, y1
end
function Sound.getListener() return listenerX, listenerY end
function Sound.setEmitter(x, y) emitterX, emitterY = x, y end
function Sound.getEmitter() return emitterX, emitterY end
function Sound.clearEmitter() emitterX, emitterY = nil, nil end
function Sound.getEmitter() return emitterX, emitterY end

-- Ejecuta fn con el emisor en (x, y) y deja el anterior como estaba
function Sound.withEmitter(x, y, fn, ...)
    local ox, oy = emitterX, emitterY
    emitterX, emitterY = x, y
    local ok, err = pcall(fn, ...)
    emitterX, emitterY = ox, oy
    if not ok then error(err, 0) end
end

-- Factor 0..1 de un sonido en (x, y) para el oyente actual (`range`
-- multiplica las distancias, ver Sound.RANGE)
function Sound.falloff(x, y, range)
    if not x or not y or not listenerX then return 1 end
    local near, far, top = Sound.NEAR * (range or 1), Sound.FAR * (range or 1), 1
    local dx, dy = x - listenerX, y - listenerY
    if viewX0 then
        -- (lo de mucho alcance, un jefe, suena entero en toda la pantalla)
        if near < HALF then
            local u = math.max(math.abs(x - (viewX0 + viewX1) / 2) / (viewX1 - viewX0), math.abs(y - (viewY0 + viewY1) / 2) / (viewY1 - viewY0)) * 2
            top = 1 - (1 - Sound.EDGE) * math.max(0, math.min(1, u * 2 - 1))
        end
        dx, dy = math.max(viewX0 - x, 0, x - viewX1), math.max(viewY0 - y, 0, y - viewY1)      -- (cuánto se sale de la pantalla)
        near, far = math.max(0, near - HALF), far - HALF
    end
    local d = math.sqrt(dx * dx + dy * dy)
    if d <= near then return top end
    if d >= far then return 0 end
    local k = 1 - (d - near) / (far - near)
    return top * k * k                  -- cae suave al principio y rápido al final
end

-- Sonido en un punto del mundo (x, y) sin tocar el emisor actual
function Sound.playAt(name, x, y, pitch, volume)
    local ox, oy = emitterX, emitterY
    emitterX, emitterY = x, y
    Sound.play(name, pitch, volume)
    emitterX, emitterY = ox, oy
end

-- Fuente cargada de un sonido (nil si no existe) y su archivo: para pruebas
function Sound.source(name) return sources[name], origin[name] end

-- ECO (cuevas profundas: nivel con `echo`, Sound.setEcho): cada sonido se repite más flojo y
-- un poco más grave, y cuanto MÁS FUERTE llega, más eco deja (más repeticiones y más altas).
-- "Fuerte" = su volumen ya atenuado por la distancia × su peso (`echo` en el índice: un golpe en la roca
-- retumba; un paso, casi nada). Repeticiones a mano (clones con retraso): funciona igual en PC,
-- Switch y Android (los efectos de OpenAL no están en todas partes). La música no tiene eco.
local ECHO_DELAY, ECHO_DECAY, ECHO_MIN, ECHO_MAX = 0.21, 0.5, 0.07, 3
local echoK, echoes = 0, {}
local levelEcho, zoneEcho = 0, 0
local function setEchoK()
    echoK = math.max(levelEcho, zoneEcho)
    if echoK <= 0 then echoes = {} end
end
function Sound.setEcho(k) levelEcho = k or 0; setEchoK() end
-- El eco de una zona de gravedad: se suma al del nivel (el mayor de los dos)
function Sound.setZoneEcho(k) zoneEcho = k or 0; setEchoK() end
function Sound.echoLevel() return echoK end

-- LA MENTE DEL ESPEJO (nivel con `mirror`, docs/design/mente-del-espejo.md): los sonidos con una LIGERA DISTORSIÓN
-- y eco. La distorsión es un efecto de OpenAL (love.audio.setEffect) que no está en todas partes (Switch, algunos
-- Android): sin él queda el eco (que funciona en todas) y un tono un poco más grave y gastado (MIRROR_PITCH).
local MIRROR_PITCH = 0.97
local mirrorOn, mirrorFx = false, nil
local mirrorSet = setmetatable({}, { __mode = 'k' })   -- (fuente → si ya lleva el efecto: las fuentes son userdata)
function Sound.setMirror(on)
    mirrorOn = on == true
    if mirrorOn and mirrorFx == nil then
        mirrorFx = false
        if love.audio.isEffectsSupported and love.audio.isEffectsSupported() then
            local ok, res = pcall(love.audio.setEffect, 'fm_mirror',
                                  { type = 'distortion', gain = 0.18, edge = 0.35, lowcut = 6000, center = 2200, bandwidth = 3000, volume = 0.55 })
            mirrorFx = ok and res == true
        end
    end
end
function Sound.mirrorFx() return mirrorOn, mirrorFx end

-- VOCES: cada sonido tiene un grupo fijo de copias (como mucho VOICES) que se REUTILIZAN: se usa una que ya calló
-- y, si suenan todas, la que lleva más rato. Antes cada Sound.play hacía un clon nuevo que solo se liberaba al pasar
-- el recolector: en ráfagas (pasos, golpes, explosiones) se acumulaban fuentes de OpenAL, que en Switch / Android
-- son pocas (cuando se acaban, los sonidos dejan de oírse).
local VOICES = 6
local function playClone(name, pitch, vol)
    local src = sources[name]
    if not src then return end
    local pool = voices[name]
    if not pool then pool = { n = 1 }; voices[name] = pool end
    local v
    for i = 1, #pool do
        if not pool[i]:isPlaying() then v = pool[i]; break end
    end
    if not v then
        if #pool < VOICES then
            v = src:clone()
            pool[#pool + 1] = v
        else
            v = pool[pool.n]
            pool.n = pool.n % VOICES + 1
            v:stop()
        end
    end
    v:setPitch(pitch * worldRate * (mirrorOn and MIRROR_PITCH or 1))
    v:setVolume(vol * sfxK)
    if mirrorFx and (mirrorSet[v] or false) ~= mirrorOn then              -- (solo al cambiar: la mente del espejo)
        pcall(v.setEffect, v, 'fm_mirror', mirrorOn)
        mirrorSet[v] = mirrorOn
    end
    v:play()
end
-- (para los arneses: cuántas fuentes tiene cada sonido)
function Sound.voiceCount(name) return voices[name] and #voices[name] or 0 end
function Sound.voicesOf(name) return voices[name] end      -- (las copias de un sonido: arneses)

function Sound.play(name, pitch, volume)
    local src = sources[name]
    if not src then return end
    local k = Sound.falloff(emitterX, emitterY, Sound.RANGE[name])
    if k <= 0.01 then return end
    local vol = (volume or 1.0) * k
    playClone(name, pitch or 1.0, vol)
    if echoK > 0 then
        local e = math.min(1, vol) * (ECHO_W[name] or 0.6) * echoK
        local now = love.timer.getTime()
        for i = 1, ECHO_MAX do
            e = e * ECHO_DECAY
            if e < ECHO_MIN then break end
            echoes[#echoes + 1] = { name = name, at = now + ECHO_DELAY * i, pitch = (pitch or 1.0) * (0.985 ^ i), vol = e }
        end
    end
end

-- Reproduce rastreado (sin clonar) → permite stop/isPlaying precisos
function Sound.playTracked(name, pitch, volume)
    local src = sources[name]
    if not src then return end
    src:setPitch((pitch or 1.0) * worldRate)
    src:setVolume((volume or 1.0) * sfxK)
    if not src:isPlaying() then src:play() end
    tracked[name] = src
end

-- Bucle mientras `on` (lo llama cada fotograma quien lo dibuja: solo dibujo, p. ej. la
-- Gran Bola de Nieve rodando); el volumen sigue a la distancia de (x, y) al oyente
-- (gain: × el volumen; los escenarios de los créditos lo bajan)
function Sound.loop(name, on, x, y, gain)
    local src = sources[name]
    if not src then return end
    if not on then
        if tracked[name] then src:stop(); tracked[name] = nil end
        return
    end
    local k = (x and Sound.falloff) and Sound.falloff(x, y, Sound.RANGE[name]) or 1
    src:setVolume(k * (gain or 1) * sfxK)
    src:setPitch(worldRate)
    if not src:isPlaying() then src:setLooping(true); src:play() end
    tracked[name] = src
end

-- SOSTENIDO (src/audio/Voices.lua lo usa por los estados de las entidades): suena MIENTRAS se siga pidiendo, cada fotograma, con la
-- misma `key` (una tabla). En cuanto nadie lo pide se apaga solo, en RELEASE s para que no chasque: nadie tiene que acordarse de
-- pararlo ni saber cuánto dura. `loop`: en bucle; si no, una vez. `fit` = los s que quedan hasta que tenga que acabar: el tono se
-- ajusta (entre FIT_MIN y FIT_MAX) para que su final audible, medido en el archivo, caiga ahí; lo que no quepa, empieza ya avanzado, y
-- lo que sobre, empieza después
local held, idle = {}, {}
local ATTACK, RELEASE = 0.05, 0.09
local FIT_MIN, FIT_MAX = 0.62, 1.6
local HELD_MAX = 3                     -- (del mismo sonido a la vez: gana el que más cerca suena)
local ends = {}
-- Hasta dónde se oye de verdad un sonido (s; sin la cola en silencio)
function Sound.audibleEnd(name)
    if ends[name] then return ends[name] end
    local ok, sd = pcall(love.sound.newSoundData, origin[name] or '')
    if not ok then return 0 end
    local ch, n, step, top = sd:getChannelCount(), sd:getSampleCount(), 16, 0
    local function amp(i) return math.abs(ch > 1 and sd:getSample(i, 1) or sd:getSample(i)) end
    for i = 0, n - 1, step do top = math.max(top, amp(i)) end
    local last = n - 1
    for i = n - 1, 0, -step do if amp(i) > top * 0.1 then last = i; break end end
    ends[name] = last / sd:getSampleRate()
    return ends[name]
end
local function heldPitch(h) h.src:setPitch(math.max(0.05, h.pitch * h.fitK * worldRate * (mirrorOn and MIRROR_PITCH or 1))) end
local function letGo(key, h)
    h.src:stop()
    idle[h.name] = idle[h.name] or {}
    table.insert(idle[h.name], h.src)
    held[key] = nil
end
function Sound.hold(key, name, x, y, loop, pitch, volume, fit)
    local k = Sound.falloff(x, y, RANGE[name])
    local vol = (volume or 1) * k
    local h = held[key]
    if not h then
        if not sources[name] or (loop and vol <= 0.01) then return end
        local n, low, lowKey = 0, nil, nil
        for k2, o in pairs(held) do
            if o.name == name and not o.out then
                n = n + 1
                if not low or o.vol < low.vol then low, lowKey = o, k2 end
            end
        end
        if n >= HELD_MAX then
            if low.vol >= vol then return end
            letGo(lowKey, low)
        end
        h = { name = name, src = table.remove(idle[name] or {}) or sources[name]:clone(), k = loop and 0 or 1, fitK = 1, wait = 0 }
        local from = 0
        if fit then
            local len = Sound.audibleEnd(name) / (pitch or 1)
            h.fitK = math.max(FIT_MIN, math.min(FIT_MAX, len / math.max(0.05, fit)))
            local left = fit - len / h.fitK
            if left > 0 then h.wait = left else from = -left * (pitch or 1) * h.fitK end
        end
        held[key] = h
        h.src:setLooping(loop == true)
        h.vol, h.pitch = vol, pitch or 1
        heldPitch(h)
        h.src:setVolume(h.k * vol * sfxK)
        h.src:stop()
        if h.wait <= 0 then
            h.src:play()
            if from > 0 and from < h.src:getDuration() then h.src:seek(from) end
        end
    end
    h.vol, h.pitch, h.asked, h.out = vol, pitch or 1, true, false
end
local function stepHeld(dt)
    for key, h in pairs(held) do
        if not h.asked then h.out = true end
        h.asked = false
        if h.wait > 0 then
            h.wait = h.wait - dt
            if h.out then h.k = 0 elseif h.wait <= 0 then h.src:play() end
        end
        h.k = h.out and math.max(0, h.k - dt / RELEASE) or math.min(1, h.k + dt / ATTACK)
        if h.k <= 0 and h.out then letGo(key, h)
        else heldPitch(h); h.src:setVolume(h.k * h.vol * sfxK) end
    end
end
function Sound.heldList() return held end      -- (arneses)

function Sound.stopTracked(name)
    local src = tracked[name]
    if src then src:stop(); tracked[name] = nil end
end

function Sound.isPlaying(name)
    local src = tracked[name] or sources[name]
    if not src then return false end
    return src:isPlaying()
end

-- Pista que suena cuando el juego pide la música 'level' (nil = la normal).
-- Así, durante un jefe, respawns y demás siguen con la música del jefe.
function Sound.setLevelMusic(name) levelMusic = name end
function Sound.getLevelMusic() return levelMusic end

-- Música del nivel en juego (id del índice; nil o desconocido = la de siempre)
function Sound.setBaseLevelMusic(id) baseLevelMusic = id and Music.levelTrack(id) or nil end

-- 'level' = lo que deba sonar en el nivel: la del jefe (si manda), la del
-- nivel o la de siempre
local function resolve(name)
    if name == 'level' then name = levelMusic or baseLevelMusic or Music.DEFAULT end
    return Music.playable(name)          -- (ids antiguos y huecos sin pista todavía: src/audio/Music.lua)
end
Sound.resolveMusic = resolve

local musicName = nil
local mf                      -- (la música que se apaga o se enciende poco a poco: Sound.fadeOutMusic / fadeInMusic)
local musicStarts = 0        -- (Sound.musicStartCount)
function Sound.playMusic(name, volume)
    name = resolve(name)
    volume = volume or trackVol[name]
    local src = sources[name]
    if not src then return end
    mf = nil
    -- Pista con intro que ya está en su bucle: sigue sonando
    local lp = loops[name]
    if lp and music == lp and lp:isPlaying() then
        lp:setPitch(mRate()); lp:setVolume((volume or 0.7) * musicK)
        return
    end
    -- Siempre resetear pitch, aunque sea la misma pista
    if music == src and src:isPlaying() then
        src:setPitch(mRate())
        src:setVolume((volume or 0.7) * musicK)
        return
    end
    if music then
        music:setPitch(1.0)
        music:stop()
    end
    src:setPitch(mRate())
    src:setVolume((volume or 0.7) * musicK)
    -- Empieza SIEMPRE desde el principio: stop() rebobina (una pista que se
    -- quedó en pausa al salir de la partida seguía desde donde estaba)
    src:stop()
    if lp and lp ~= src then lp:stop() end
    src:play()
    music, musicName, adaptCur = src, name, nil
    musicStarts = musicStarts + 1
end
-- Cuántas veces ha EMPEZADO una pista desde el principio (el reloj de compás de los Bloques Beep vuelve a 0 con ella:
-- src/world/systems/BeatClock.lua)
function Sound.musicStartCount() return musicStarts end

-- Cambio intro → bucle de las pistas con intro (llamar cada frame).
local paused = nil
local xf, xfadeStep                        -- (el fundido cruzado de Sound.switchMusic: abajo)
local fadeStep                             -- (Sound.fadeOutMusic / fadeInMusic: abajo)
local INTRO_LEAD = 0.009
function Sound.update(dt)
    if xfadeStep then xfadeStep(dt or 0) end                -- (el fundido cruzado de switchMusic)
    if fadeStep then fadeStep(dt or 0) end
    if not paused then stepHeld(dt or 0) end
    if echoes[1] then                                      -- ecos pendientes
        local now = love.timer.getTime()
        for i = #echoes, 1, -1 do
            local e = echoes[i]
            if now >= e.at then
                if not paused then playClone(e.name, e.pitch, e.vol) end
                table.remove(echoes, i)
            end
        end
    end
    -- El bucle arranca cuando a la intro le queda menos de medio frame (su final va apagado: tools/music
    -- `export`), no un frame DESPUÉS de que se pare: así no hay hueco de silencio ni llega tarde al compás
    local lp = musicName and loops[musicName]
    if lp and music ~= lp and not paused then
        local left = 0
        if music:isPlaying() then
            local d = music:getDuration()
            left = d > 0 and (d - music:tell()) / math.max(0.1, music:getPitch()) or 1
        end
        if left <= math.max(INTRO_LEAD, math.min(0.03, (dt or 0) * 0.6)) then      -- (a ≤ medio frame de su final)
            lp:setPitch(music:getPitch()); lp:setVolume(music:getVolume())
            lp:seek(0); lp:play()
            music = lp
        end
    end
end

-- (lo que piden y leen los estados, sin el volumen de las opciones: ese lo pone Sound.setVolumes)
function Sound.setMusicVolume(v)
    if music then music:setVolume(v * musicK) end
end
function Sound.musicVolume() return (music and musicK > 0) and music:getVolume() / musicK or 0 end

-- ¿Está sonando la pista `name` (o cualquier música si name es nil)?
function Sound.isMusicPlaying(name)
    if not music or not music:isPlaying() then return false end
    name = name and resolve(name)
    return name == nil or sources[name] == music or loops[name] == music
end

-- Online: coloca la pista `name` (resuelta) en el punto que le toca a los
-- `t` segundos de haber empezado (intro una vez y luego el bucle), para que
-- todos los jugadores oigan lo mismo a la vez. Solo corrige si ya está
-- sonando esa pista y se ha desviado más de `tol` segundos.
function Sound.syncMusic(name, t, tol)
    name, tol = resolve(name), tol or 0.35
    if paused or name ~= musicName or not music or not music:isPlaying() or t < 0 then return false end
    local intro, lp = sources[name], loops[name]
    local src, pos
    if lp and intro and intro ~= lp then
        local d = intro:getDuration()
        if d <= 0 then return false end
        if t < d then src, pos = intro, t
        else
            local ld = lp:getDuration()
            if ld <= 0 then return false end
            src, pos = lp, (t - d) % ld
        end
    else
        src = lp or intro
        local d = src and src:getDuration() or -1
        if d <= 0 then return false end
        if src:isLooping() then pos = t % d elseif t < d then pos = t else return false end
    end
    if src == music and math.abs(src:tell() - pos) <= tol then return false end
    local pitch, vol = music:getPitch(), music:getVolume()
    if src ~= music then music:stop() end
    src:setPitch(pitch); src:setVolume(vol)
    src:seek(pos)
    if not src:isPlaying() then src:play() end
    music = src
    return true
end

-- Cambia a OTRA versión de la misma canción en el mismo punto (el mapa del mundo: cada isla su arreglo,
-- mismo tempo y largo — tools/music/worldmap_nes.py): sigue el compás, solo cambian los instrumentos.
-- FUNDIDO CRUZADO (0.5.95, el usuario: el cambio de golpe se notaba): la de antes sigue sonando y BAJA mientras la
-- nueva, en el mismo punto, SUBE (`fade` s; curva de igual potencia: no se hunde a medio camino). Sound.update lo lleva.
Sound.XFADE = 1.2
-- xf = { src (la que se va), v0, target (volumen de la nueva), t, dur }
function Sound.switchMusic(name, fade)
    local cur, pos = Sound.musicPosition()
    if cur and resolve(name) == cur then return end
    fade = fade or Sound.XFADE
    local old = music
    if xf then xf.src:stop(); xf = nil end                  -- (otro cambio a medio fundido: la que ya se iba, fuera)
    if fade > 0 and old and old:isPlaying() then music = nil end    -- (que playMusic no pare la de antes)
    Sound.playMusic(name)
    if pos then Sound.syncMusic(name, pos, 0) end
    if old and music and music ~= old and fade > 0 and old:isPlaying() then
        local target = music:getVolume()
        music:setVolume(0)
        xf = { src = old, v0 = old:getVolume(), target = target, t = 0, dur = fade }
    elseif old and music ~= old and old:isPlaying() then
        old:stop()
    end
end
function xfadeStep(dt)
    if not xf or paused then return end
    xf.t = xf.t + dt
    local k = math.min(1, xf.t / xf.dur)
    xf.src:setVolume(xf.v0 * math.cos(k * math.pi / 2))
    if music then music:setVolume(xf.target * math.sin(k * math.pi / 2)) end
    if k >= 1 then
        xf.src:stop()
        xf = nil
    end
end

-- La música SE APAGA en `dur` s y para (cambiar a OTRA canción sin corte: Transition con `opts.music`), y la que acaba de
-- empezar SUBE desde el silencio en `dur` s. Otra música pedida entre medias manda
function Sound.fadeOutMusic(dur)
    if music and music:isPlaying() then mf = { from = music:getVolume(), to = 0, t = 0, dur = math.max(0.01, dur), stop = true } end
end
function Sound.fadeInMusic(dur)
    if not (music and music:isPlaying()) then return end
    mf = { from = 0, to = music:getVolume(), t = 0, dur = math.max(0.01, dur) }
    music:setVolume(0)
end
function fadeStep(dt)
    if not mf or paused or not music then return end
    mf.t = mf.t + dt
    local k = math.min(1, mf.t / mf.dur)
    if k >= 1 then
        local stop, to = mf.stop, mf.to
        mf = nil
        if stop then Sound.stopMusic() else music:setVolume(to) end
        return
    end
    -- (de igual potencia, como el fundido cruzado)
    music:setVolume(mf.stop and mf.from * math.cos(k * math.pi / 2) or mf.to * math.sin(k * math.pi / 2))
end
function Sound.endFade()
    if mf and not mf.stop and music then music:setVolume(mf.to); mf = nil end
end
-- El volumen de una pista (el de su catálogo, sin el de las opciones)
function Sound.trackVolume(name) return trackVol[resolve(name)] or 0.7 end

-- Pista que suena y su posición (s) dentro del archivo actual (intro o bucle)
function Sound.musicPosition()
    if not music or not music:isPlaying() then return nil end
    return musicName, music:tell(), (loops[musicName] == music and sources[musicName] ~= music) and 'bucle' or 'inicio'
end

-- ── MÚSICA ADAPTATIVA (piezas que siguen un reloj: el Mega Mashup, docs/bosses/crab-mashup.md) ────────────────
-- Un MAPA (json: `pieces` = { id = { file, loop, length, music_end, bars, cuts, next } }, `volume`) y un reloj que
-- lleva OTRO (el director del evento: un jugador o el servidor, que no tiene audio): cada frame dice qué pieza suena,
-- en qué punto y el próximo cambio { piece, at = s de la pieza actual, pos = s de la siguiente }. Aquí solo se SIGUE:
-- la pieza que toca, recolocada si se desvía más de `ADAPT_TOL`, y el cambio a la siguiente medio frame ANTES (como
-- la intro → el bucle) para que no haya hueco. Las fuentes son de la música normal (`music`): pausa, tono y parar
-- funcionan igual.
local adaptMaps, adaptSrc = {}, {}
local adaptCur = nil                      -- id de la pieza que suena (con su mapa)
local ADAPT_TOL = 0.2                      -- (online: recolocar suena a salto; solo si se va más de esto)
Sound.ADAPTIVE = '_adaptativa'            -- (lo que vale getLevelMusic mientras manda una música adaptativa)

function Sound.adaptiveMap(path)
    if adaptMaps[path] == nil then
        local json = require 'libs/json'
        local ok, m = pcall(json.decode, love.filesystem.read(path) or '')
        adaptMaps[path] = (ok and type(m) == 'table' and type(m.pieces) == 'table') and m or false
        if not adaptMaps[path] then print('[Sound] mapa de música adaptativa ilegible: ' .. tostring(path)) end
    end
    return adaptMaps[path] or nil
end

local function adaptSource(map, path, pid)
    local key = path .. '#' .. pid
    if adaptSrc[key] == nil then
        local pc = map.pieces[pid]
        local ok, src = pcall(love.audio.newSource, Music.DIR .. (pc and pc.file or '?'), 'stream')
        adaptSrc[key] = ok and src or false
        if ok then src:setLooping(pc.loop == true) else print('[Sound] no se encontró la pieza ' .. pid) end
    end
    return adaptSrc[key] or nil
end

-- Sigue el reloj de `path` (mapa): pieza `pid` en `pos` s; `nxt` = { piece, at, pos } o nil. pid nil = callada.
function Sound.followAdaptive(path, pid, pos, nxt)
    if paused then return end
    local map = Sound.adaptiveMap(path)
    if not map or not pid or not map.pieces[pid] then
        if adaptCur then Sound.stopMusic() end
        return
    end
    local vol = tonumber(map.volume) or 1
    local function start(id, at)
        local src = adaptSource(map, path, id)
        if not src then return end
        if music and music ~= src then music:stop() end
        src:setPitch(mRate()); src:setVolume(vol * musicK)
        src:seek(math.max(0, at)); src:play()
        music, musicName, adaptCur = src, Sound.ADAPTIVE, id
    end
    -- ¿Ya se adelantó al cambio (medio frame antes) y el reloj aún no ha llegado? sigue
    if nxt and adaptCur == nxt.piece and adaptCur ~= pid and music and music:isPlaying() then return end
    if adaptCur ~= pid or not music or musicName ~= Sound.ADAPTIVE or not music:isPlaying() then
        start(pid, pos); return
    end
    local t = music:tell()
    local len = map.pieces[pid].music_end or music:getDuration()
    -- el cambio, a menos de medio frame
    if nxt and map.pieces[nxt.piece] then
        local left = nxt.at - t
        if map.pieces[pid].loop and left < -len / 2 then left = left + len end       -- (el corte es al dar la vuelta)
        if left <= INTRO_LEAD + 0.008 and left > -0.25 then start(nxt.piece, (nxt.pos or 0) - left); return end
    end
    local d = t - pos
    if map.pieces[pid].loop and len > 0 then d = (d + len / 2) % len - len / 2 end
    if math.abs(d) > ADAPT_TOL and music:getPitch() == 1 then
        music:seek(math.max(0, pos))
        Sound.adaptiveSeeks = (Sound.adaptiveSeeks or 0) + 1       -- (recolocaciones: se oyen; el arnés las cuenta)
    end
end

-- ¿Está sonando una música adaptativa?
function Sound.adaptivePlaying() return musicName == Sound.ADAPTIVE and music ~= nil and music:isPlaying() end
-- La pieza adaptativa que suena y su punto (s), o nil (en UN JUGADOR el reloj del director lo sigue: el audio manda)
function Sound.adaptiveTell()
    if not Sound.adaptivePlaying() or paused then return nil end
    return adaptCur, music:tell()
end

-- Lerp del pitch de la música (usado para el slowdown al morir)
function Sound.setMusicPitch(pitch)
    if music and music:isPlaying() then
        music:setPitch(math.max(0.1, pitch * mRate()))
    end
end

-- La velocidad de la música (1 = normal): ¡date prisa! (src/audio/Hurry.lua). Se queda para las pistas que empiecen
-- después hasta que se vuelva a poner a 1
function Sound.setMusicRate(k)
    musicRate = k or 1
    if music then music:setPitch(mRate()) end
end
function Sound.musicRate() return musicRate end

-- El ritmo del mundo (1 = normal; las zonas de gravedad lo bajan): `withMusic` = false deja la música a su ritmo
-- (niveles con reloj de compás: los Bloques Beep siguen a la música)
function Sound.setWorldRate(r, withMusic)
    r, withMusic = r or 1, withMusic ~= false
    if r == worldRate and withMusic == worldMusic then return end
    worldRate, worldMusic = r, withMusic
    if music then music:setPitch(mRate()) end
end
function Sound.worldRate() return worldRate end
function Sound.matchCount() return matchN end

-- Pausa: congela la música y los sonidos largos (ahogamiento) donde van,
-- para continuar EXACTAMENTE desde ahí al despausar.
function Sound.pauseAll()
    paused = {}
    if music and music:isPlaying() then music:pause(); table.insert(paused, music) end
    if xf and xf.src:isPlaying() then xf.src:pause(); table.insert(paused, xf.src) end
    for _, src in pairs(tracked) do
        if src:isPlaying() then src:pause(); table.insert(paused, src) end
    end
    for _, h in pairs(held) do
        if h.src:isPlaying() then h.src:pause(); table.insert(paused, h.src) end
    end
end

-- Devuelve true si había algo pausado que se reanudó.
function Sound.resumeAll()
    local list = paused
    paused = nil
    if not list or #list == 0 then return false end
    for _, src in ipairs(list) do src:play() end
    return true
end

-- Para todos los sonidos rastreados (ahogamiento...): al salir de una partida
function Sound.stopAllTracked()
    for _, src in pairs(tracked) do src:stop() end
    for key, h in pairs(held) do letGo(key, h) end
    if paused then
        for _, src in ipairs(paused) do src:stop() end
        paused = nil
    end
end

-- Deja la música "de partida" como al empezar: sin pista de jefe ni del nivel,
-- tono normal y nada sonando (la pantalla siguiente pone la suya)
function Sound.leaveMatch()
    Sound.stopAllTracked()
    Sound.setEcho(0); Sound.setZoneEcho(0); Sound.setMirror(false)
    worldRate, worldMusic, matchN = 1, true, matchN + 1
    levelMusic, baseLevelMusic = nil, nil
    if music then music:setPitch(1.0) end
    Sound.stopMusic()
end

-- Para la música (también si estaba en PAUSA: si no, al volver a pedirla
-- seguía desde donde se quedó) y olvida lo pausado
function Sound.stopMusic()
    mf = nil
    if music then music:stop() end
    if xf then xf.src:stop(); xf = nil end
    local lp = musicName and loops[musicName]
    if lp then lp:stop() end
    if paused then
        for _, src in ipairs(paused) do src:stop() end
        paused = nil
    end
    music, musicName, adaptCur = nil, nil, nil
end

function Sound.decimalPitch(score)
    local mult = score / 10
    return math.min(2.0, 0.9 + mult * 0.1)
end

return Sound