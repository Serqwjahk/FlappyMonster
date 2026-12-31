-- src/ui/PerfLog.lua
-- EL REGISTRO del medidor de rendimiento (src/ui/PerfOverlay.lua): con el medidor encendido, al salir de cada nivel (o al
-- repetirlo) añade una línea a `perf.log`, en la carpeta de guardado, para leerla después sin haber tenido que mirar la
-- pantalla: el peor medio segundo y dónde estaba el jugador, cuántos fotogramas llegaron tarde y los ms de CPU.
-- Solo se escribe al salir del nivel: escribir en la SD en mitad de la partida daría el tirón que se quiere medir.
local PerfLog = { FILE = 'perf.log', MAX = 64 * 1024 }

local SKIP = 2            -- medios segundos del principio que no cuentan (la carga del nivel)
local SLOW = 58           -- menos FPS que esto en un medio segundo: cuenta como lento
local cur = nil           -- { st = estado, name, n, … } del nivel en marcha

-- El nivel que se juega (también con la pausa encima): su estado y su nombre, o nil
function PerfLog.playing()
    local stack = gStateMachine and gStateMachine.stack
    for i = stack and #stack or 0, 1, -1 do
        local st = stack[i]
        if st.level and (st.player or st.localPa) then
            local path = st.levelPath or st.level.path or st.level.id or st.level.name or '?'
            return st, (tostring(path):match('([^/]+)%.json$') or tostring(path)), st.player or st.localPa
        end
    end
end

function PerfLog.line(c)
    return ('%s v%s %s  %s: %d s  FPS media %.1f, peor %.1f (a los %d s, columna %d)  lentos %d de %d  tarde %d  peor fotograma %.1f ms  '
         .. 'update %.1f ms (peor %.1f)  dibujo %.1f ms (peor %.1f)%s'):format(os.date('%Y-%m-%d %H:%M'), PerfLog.version(), love.system.getOS(),
        c.name, c.t + 0.5, c.frames / c.t, c.minFps, c.minAt, c.minCol, c.slow, c.n, c.late, c.worst, c.upd / c.n, c.updMax, c.dr / c.n, c.drMax,
        c.clocks and ('  ' .. c.clocks) or '')
end
local version
function PerfLog.version()
    version = version or (love.filesystem.read('version.txt') or '?'):match('%S+')
    return version
end

-- Escribe lo del nivel que acaba (si dio para algo)
function PerfLog.flush()
    local c = cur
    cur = nil
    if not c or c.n < 1 then return end
    local info = love.filesystem.getInfo(PerfLog.FILE)
    if info and (info.size or 0) > PerfLog.MAX then              -- (que no crezca sin fin: se queda la mitad más nueva)
        local s = love.filesystem.read(PerfLog.FILE) or ''
        love.filesystem.write(PerfLog.FILE, (s:sub(-PerfLog.MAX / 2):gsub('^[^\n]*\n', '')))
    end
    pcall(love.filesystem.append, PerfLog.FILE, PerfLog.line(c) .. '\n')
end

-- Cada medio segundo del medidor: s = { t, frames, late, worst, upd, updMax, dr, drMax, clocks } (ms; upd / dr, medias)
function PerfLog.sample(s)
    local st, name, pa = PerfLog.playing()
    if cur and cur.st ~= st then PerfLog.flush() end
    if not st then return end
    if not cur then
        cur = { st = st, name = name, skip = SKIP, n = 0, t = 0, frames = 0, late = 0, worst = 0, slow = 0, upd = 0, updMax = 0,
                dr = 0, drMax = 0, minFps = math.huge, minAt = 0, minCol = 0 }
    end
    local c = cur
    if c.skip > 0 then c.skip = c.skip - 1; return end
    if gStateMachine:_top() ~= st then return end                -- (en pausa no cuenta)
    local fps = s.frames / s.t
    c.n, c.t, c.frames, c.late = c.n + 1, c.t + s.t, c.frames + s.frames, c.late + s.late
    if fps < SLOW then c.slow = c.slow + 1 end
    if fps < c.minFps then c.minFps, c.minAt, c.minCol = fps, c.t, math.floor((pa.x or 0) / TILE_PX) + 1 end
    c.worst = math.max(c.worst, s.worst)
    c.upd, c.dr = c.upd + s.upd, c.dr + s.dr
    c.updMax, c.drMax = math.max(c.updMax, s.updMax), math.max(c.drMax, s.drMax)
    c.clocks = s.clocks or c.clocks
end

return PerfLog
