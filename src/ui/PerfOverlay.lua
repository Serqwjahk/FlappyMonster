-- src/ui/PerfOverlay.lua
-- El MEDIDOR de rendimiento en pantalla (Configuración → Rendimiento, o F3): para ver en el aparato de verdad (Switch,
-- móvil) a dónde se va el fotograma. Cada medio segundo: FPS (con el reloj de verdad: el dt del juego va recortado y, en
-- consola, redondeado — src/core/FramePacer.lua —), el fotograma más largo y cuántos llegaron tarde (los tirones), ms de CPU de update y de dibujo (media y peor), memoria de
-- Lua y de texturas, llamadas de dibujo. Si los FPS caen y los ms de CPU son bajos, lo que falta es GPU.
-- Ver docs/testing/performance.md.
local Settings = require 'src/core/Settings'
local Switch2  = require 'src/core/Switch2'
local Prof     = require 'src/core/Prof'
local FramePacer = require 'src/core/FramePacer'
local PerfLog  = require 'src/ui/PerfLog'
local PerfNet  = require 'src/ui/PerfNet'

local PerfOverlay = {}

local PERIOD = 0.5
local LINE_H = 20
local acc, frames = 0, 0
local lastT, worst, late = nil, 0, 0
local LATE = 0.0195         -- (más que esto entre dos fotogramas: se saltó un refresco de 60 Hz)
local upd, updMax, dr, drMax = 0, 0, 0, 0
local lines = nil
local sample = {}           -- (lo de este medio segundo, para el registro: src/ui/PerfLog.lua)
local t0 = 0

-- Las partes del desglose, en el orden en que se enseñan (abreviadas: la línea cabe en el recuadro)
local UPD_PARTS  = { { 'jugador', 'jug' }, { 'entidades', 'ent' }, { 'choques', 'cho' }, { 'nivel', 'niv' } }
local DRAW_PARTS = { { 'bloques', 'blq' }, { 'personajes', 'per' }, { 'decor', 'dec' }, { 'cielo', 'cie' },
                     { 'fondo', 'fon' }, { 'agua', 'agu' } }
local partBuf = {}
function PerfOverlay.parts(label, list, p, total, frames)
    local n, sum = 1, 0
    partBuf[1] = label
    for _, e in ipairs(list) do
        local ms = (p[e[1]] or 0) / frames
        sum = sum + ms
        n = n + 1; partBuf[n] = string.format('%s %.1f', e[2], ms)
    end
    n = n + 1; partBuf[n] = string.format('resto %.1f', math.max(0, total - sum))
    for i = n + 1, #partBuf do partBuf[i] = nil end
    return table.concat(partBuf, ' ')
end

-- ¿Se mide? (el panel en pantalla, o el monitor en red del menú de depuración, que mide sin pintar nada)
local function measuring() return Settings.showPerf or Settings.perfMonitor end

-- Lo que ve el PC (tools/perf_monitor.py)
local netData = {}
local function forNet()
    local _, name, pa = PerfLog.playing()
    local d, s = netData, sample
    d.v, d.os, d.level, d.col = PerfLog.version(), love.system.getOS(), name, pa and math.floor((pa.x or 0) / TILE_PX) + 1 or nil
    d.fps, d.worst, d.late, d.upd, d.updMax, d.dr, d.drMax = s.frames / s.t, s.worst, s.late, s.upd, s.updMax, s.dr, s.drMax
    d.lua, d.tex, d.calls, d.clocks, d.secure = collectgarbage('count') / 1024, s.tex, s.calls, s.clocks, s.secure      -- (secure: en línea, el cifrado y lo que cuesta)
    d.updParts, d.drParts = lines[6], lines[7]
    return d
end

function PerfOverlay.toggle() PerfLog.flush(); Settings.setShowPerf(not Settings.showPerf) end

function PerfOverlay.beginStep()
    Prof.on = measuring() == true          -- (el desglose por partes: src/core/Prof.lua)
    if measuring() then t0 = love.timer.getTime() end
end

function PerfOverlay.endUpdate()
    if not measuring() then lastT = nil; return end
    local ms = (love.timer.getTime() - t0) * 1000
    upd, updMax = upd + ms, math.max(updMax, ms)
    local gap = lastT and t0 - lastT or 0         -- (de principio a principio del fotograma)
    lastT = t0
    if gap > 0 then
        acc, worst = acc + gap, math.max(worst, gap)
        if gap > LATE then late = late + 1 end
    end
    frames = frames + 1
end

-- Después de dibujar el juego; lo suyo no cuenta
function PerfOverlay.endDraw()
    if not measuring() then return end
    local ms = (love.timer.getTime() - t0) * 1000
    dr, drMax = dr + ms, math.max(drMax, ms)
    local s = love.graphics.getStats()
    if acc >= PERIOD and frames > 0 then
        lines = lines or {}
        lines[1] = string.format('%.1f FPS%s  peor %.1f ms  tarde %d', frames / acc, FramePacer.on and ' (fijo 60)' or '', worst * 1000, late)
        lines[2] = string.format('update %.1f ms (peor %.1f)', upd / frames, updMax)
        lines[3] = string.format('dibujo %.1f ms (peor %.1f)', dr / frames, drMax)
        lines[4] = string.format('Lua %.1f MB  texturas %.0f MB', collectgarbage('count') / 1024, s.texturememory / 1048576)
        lines[5] = string.format('llamadas %d', s.drawcalls)
        -- EL DESGLOSE (src/core/Prof.lua): ms por fotograma de cada parte; "resto" = lo que no está en ninguna
        local p = Prof.take()
        lines[6] = PerfOverlay.parts('upd', UPD_PARTS, p, upd / frames, frames)
        lines[7] = PerfOverlay.parts('dib', DRAW_PARTS, p, dr / frames, frames)
        local cpu, gpu, ram, boost = Switch2.clocks()     -- (Switch 2: los relojes, para comparar con y sin boost)
        local NC = package.loaded['src/network/NetworkClient']
        local sec = NC and NC:secureLine()                -- (en línea: si va cifrado y lo que cuesta)
        cpu = cpu and string.format('CPU %d GPU %d RAM %d MHz%s', cpu + 0.5, gpu + 0.5, ram + 0.5, boost and ' boost' or '') or nil
        lines[8] = sec or cpu
        lines[9] = sec and cpu or nil
        sample.t, sample.frames, sample.late, sample.worst = acc, frames, late, worst * 1000
        sample.upd, sample.updMax, sample.dr, sample.drMax, sample.clocks = upd / frames, updMax, dr / frames, drMax, cpu
        sample.tex, sample.calls, sample.secure = s.texturememory / 1048576, s.drawcalls, sec
        PerfLog.sample(sample)
        if Settings.perfMonitor then PerfNet.step(forNet) end
        acc, frames, upd, updMax, dr, drMax, worst, late = 0, 0, 0, 0, 0, 0, 0, 0
    end
    if lines and Settings.showPerf then
        love.graphics.push('all')
        love.graphics.origin()
        love.graphics.setScissor()
        love.graphics.setShader()
        love.graphics.setFont(FONT_SMALL)
        love.graphics.setColor(0, 0, 0, 0.7)
        love.graphics.rectangle('fill', 4, 4, 520, #lines * LINE_H + 8)
        love.graphics.setColor(0.6, 1, 0.6, 1)
        for i, line in ipairs(lines) do love.graphics.print(line, 10, 8 + (i - 1) * LINE_H) end
        love.graphics.pop()
    end
end

return PerfOverlay
