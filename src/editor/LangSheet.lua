-- src/editor/LangSheet.lua
-- La HOJA DE TEXTOS (assets/lang/translations.csv) para el editor de niveles: buscar, cambiar y añadir filas.
-- El usuario edita la misma hoja a mano (LibreOffice / Excel), así que:
--   · se relee del disco justo antes de escribir: no pisa lo que se haya guardado fuera;
--   · solo cambia los bytes de ESA fila; las demás quedan idénticas (comillas, separador, saltos de línea, BOM);
--   · una fila nueva va detrás de la última con su mismo prefijo (`tut.…` con los `tut.…`), o al final.
-- En la hoja `\n` es un salto de línea y `\\` una barra; aquí los textos llevan saltos de verdad (decode / encode).
local Lang = require 'src/core/Lang'

local Sheet = {}

function Sheet.decode(v) return (v:gsub('\\(.)', function(e) return e == 'n' and '\n' or e end)) end
function Sheet.encode(v) return (v:gsub('\\', '\\\\'):gsub('\r', ''):gsub('\n', '\\n')) end

-- Trozos de texto de cada fila: { from, to } (bytes, sin su salto de línea final) — respeta los saltos entre comillas —
local function spans(src)
    local out, from, quoted, i = {}, 1, false, 1
    if src:sub(1, 3) == '\239\187\191' then from, i = 4, 4 end
    while true do
        local p = src:find('["\n]', i)
        if not p then break end
        if src:sub(p, p) == '"' then quoted = not quoted
        elseif not quoted then
            local to = p - 1
            if src:sub(to, to) == '\r' then to = to - 1 end
            out[#out + 1] = { from, to }
            from = p + 1
        end
        i = p + 1
    end
    if from <= #src then out[#out + 1] = { from, #src } end
    return out
end

-- La hoja leída: { src, sep, eol, head = {nombres}, keyCol, rows = { { key, cells, from, to } }, byKey }
function Sheet.parse(src)
    local S = { src = src, rows = {}, byKey = {}, eol = src:find('\r\n', 1, true) and '\r\n' or '\n' }
    local list = spans(src)
    if not list[1] then return nil, 'la hoja está vacía' end
    local first = src:sub(list[1][1], list[1][2])
    S.sep = (not first:find(',', 1, true) and first:find(';', 1, true)) and ';' or ','
    S.head = {}
    for c, n in ipairs(Lang.parseCSV(first)[1] or {}) do
        n = n:match('^%s*(.-)%s*$'); S.head[c] = n
        if n == 'key' then S.keyCol = c end
    end
    if not S.keyCol then return nil, 'a la hoja le falta la columna «key»' end
    for i = 2, #list do
        local a, b = list[i][1], list[i][2]
        -- (el separador lo decide parseCSV por la primera línea: se le da la cabecera delante)
        local cells = Lang.parseCSV(first .. '\n' .. src:sub(a, b))[2] or {}
        local key = (cells[S.keyCol] or ''):match('^%s*(.-)%s*$')
        local row = { key = key, cells = cells, from = a, to = b }
        S.rows[#S.rows + 1] = row
        if key ~= '' and key:sub(1, 1) ~= '#' then S.byKey[key] = row end
    end
    return S
end

-- Los textos de una fila: { es = …, en = …, notes = … } (con saltos de línea de verdad)
function Sheet.texts(S, row)
    local out = {}
    for c, n in ipairs(S.head) do if n ~= 'key' and n ~= '' then out[n] = Sheet.decode(row.cells[c] or '') end end
    return out
end

local function cellText(v, sep)
    if v:find('["\r\n]') or v:find(sep, 1, true) or v:match('^%s') or v:match('%s$') then return '"' .. v:gsub('"', '""') .. '"' end
    return v
end

-- El texto de la hoja con la fila `key` puesta a `texts` (cambia la que hay o añade una). Función pura.
function Sheet.put(src, key, texts)
    local S, err = Sheet.parse(src)
    if not S then return nil, err end
    local old = S.byKey[key]
    local parts = {}
    for c, n in ipairs(S.head) do
        local v
        if n == 'key' then v = key
        elseif texts[n] ~= nil then v = Sheet.encode(texts[n])
        else v = old and old.cells[c] or '' end
        parts[c] = cellText(v, S.sep)
    end
    local line = table.concat(parts, S.sep)
    if old then return src:sub(1, old.from - 1) .. line .. src:sub(old.to + 1) end
    -- Nueva: detrás de la última de su prefijo
    local prefix = key:match('^(.-)%.')
    local after
    for _, r in ipairs(S.rows) do if prefix and r.key:sub(1, #prefix + 1) == prefix .. '.' then after = r end end
    after = after or S.rows[#S.rows]
    if not after then return src:gsub('%s*$', '') .. S.eol .. line .. S.eol end
    return src:sub(1, after.to) .. S.eol .. line .. src:sub(after.to + 1)
end

function Sheet.load()
    local src = love.filesystem.read(Lang.FILE)
    if not src then return nil, 'no se pudo leer ' .. Lang.FILE end
    return Sheet.parse(src)
end

-- ¿Vale como clave? (letras sin tilde, números, _ y al menos un punto: «cartel.lago_1»)
function Sheet.validKey(key) return key:match('^[%w_]+%.[%w_%.]*[%w_]$') ~= nil end

-- Escribe la fila en el repo. `write` = función(rutaRelativa, texto) (la del arnés no toca el repo)
Sheet.write = function(rel, text) return require('src/editor/ToolShell').writeRepo(rel, text) end
function Sheet.save(key, texts)
    if not Sheet.validKey(key) then return false, 'La clave lleva letras sin tilde, números y un punto (p. ej. cartel.lago_1)' end
    local src = love.filesystem.read(Lang.FILE)
    if not src then return false, 'No se pudo leer ' .. Lang.FILE end
    local out, err = Sheet.put(src, key, texts)
    if not out then return false, err end
    local ok, werr = Sheet.write(Lang.FILE, out)
    if not ok then return false, werr end
    Lang.reload()
    return true
end

-- Clave libre para un cartel nuevo de ese nivel: cartel.<nivel>_<n>
function Sheet.freeKey(S, level)
    level = (level or 'nivel'):lower():gsub('[^%w_]', '')
    if level == '' then level = 'nivel' end
    local n = 1
    while S.byKey['cartel.' .. level .. '_' .. n] do n = n + 1 end
    return 'cartel.' .. level .. '_' .. n
end

-- Abre la hoja con el programa del sistema (LibreOffice, Excel…)
function Sheet.openExternal()
    return love.system.openURL('file://' .. love.filesystem.getSource():gsub(' ', '%%20') .. '/' .. Lang.FILE)
end

return Sheet
