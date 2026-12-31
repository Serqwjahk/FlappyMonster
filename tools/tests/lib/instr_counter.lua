-- tools/tests/lib/instr_counter.lua — INSTRUCCIONES de CPU del hilo del juego (perf INSTR=1), con el contador del
-- procesador (perf_event_open de Linux, x64 / arm64). Los ms de una máquina cargada bailan un 30 %; las instrucciones no:
-- sirven para saber si un cambio de Lua ahorra de verdad un 5 %. Solo este hilo y solo código de usuario.
--   local C = require('tools/tests/lib/instr_counter'); C.open() → true / nil, por qué; C.read() → instrucciones hasta ahora
local C = {}
-- En un procesador HÍBRIDO (núcleos P y E) cada clase de núcleo tiene su contador: se abren los dos y se suman (con uno
-- solo se perdía lo ejecutado en los otros núcleos: la misma versión daba de 3,2 a 5,1 millones).
local ffi, buf
local fds = {}

local function open(kind)
    -- struct perf_event_attr: type (u32), size (u32), config (u64)… y las banderas (u64) en el byte 40
    local attr = ffi.new('uint8_t[?]', 112)
    ffi.cast('uint32_t *', attr)[0] = 0                         -- PERF_TYPE_HARDWARE
    ffi.cast('uint32_t *', attr)[1] = 112
    ffi.cast('uint32_t *', attr)[2] = 1                         -- config: PERF_COUNT_HW_INSTRUCTIONS…
    ffi.cast('uint32_t *', attr)[3] = kind or 0                 -- …de esa clase de núcleo
    ffi.cast('uint64_t *', attr)[5] = 0x60                      -- exclude_kernel | exclude_hv
    local nr = (ffi.arch == 'arm64') and 241 or 298
    local int = function(n) return ffi.cast('int', n) end
    return tonumber(ffi.C.syscall(nr, attr, int(0), int(-1), int(-1), ffi.cast('unsigned long', 0)))
end

function C.open()
    local ok
    ok, ffi = pcall(require, 'ffi')
    if not ok or ffi.os ~= 'Linux' then return nil, 'solo en Linux' end
    ffi.cdef [[ long syscall(long n, ...); long read(int fd, void *buf, size_t n); ]]
    buf = ffi.new('uint64_t[1]')
    for _, name in ipairs({ 'cpu_core', 'cpu_atom' }) do
        local f = io.open('/sys/bus/event_source/devices/' .. name .. '/type')
        if f then
            local fd = open(f:read('*n'))
            f:close()
            if fd >= 0 then fds[#fds + 1] = fd end
        end
    end
    if not fds[1] then
        local fd = open()
        if fd < 0 then return nil, 'perf_event_open no deja (kernel.perf_event_paranoid tiene que ser 2 o menos)' end
        fds[1] = fd
    end
    return true
end

function C.read()
    local n = 0
    for _, fd in ipairs(fds) do ffi.C.read(fd, buf, 8); n = n + tonumber(buf[0]) end
    return n
end

-- Sin contador (Mac, Windows): instrucciones ≈ tiempo × lo rápido que va aquí el intérprete. Se mide con una vuelta de Lua
-- parecida al juego (campos, llamadas, cuentas) de coste conocido, la mejor de varias. ±30 %: solo para orientarse.
local LOOP = 7.33                                               -- millones de instrucciones que valen esas vueltas (medido con el contador)
local function work()
    local t, s = { x = 1, y = 2, f = function(a, b) return a + b end }, 0
    for i = 1, 20000 do t.x = t.x + 0.5; s = s + t.f(t.x, t.y) - (i % 7); if s > 1e6 then s = 0 end end
    return s
end
C.work = work
function C.byTime(clock)
    local best = math.huge
    for _ = 1, 40 do local t = clock(); work(); best = math.min(best, clock() - t) end
    local rate = LOOP * 1e6 / best
    C.approx = true
    C.read = function() return clock() * rate end
end

return C
