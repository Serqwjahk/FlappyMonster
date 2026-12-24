-- src/editor/EditorTexts.lua
-- PARTE de src/editor/Editor.lua: los TEXTOS de los carteles sin salir del editor. Una propiedad `lang` (el cartel de
-- ayuda) enseña el texto de su clave y dos botones: escribir uno nuevo —la clave se pone sola— o buscar y cambiar los que
-- hay. Se guarda en assets/lang/translations.csv (src/editor/LangSheet.lua: solo esa fila) al pulsar Guardar: la hoja no
-- es parte del nivel, así que Ctrl+Z no la deshace.
local ui    = require 'src/editor/ui'
local Sheet = require 'src/editor/LangSheet'

return function(E, P)
local ET, th, Editor, msg, markDirty, pushUndo = P.ET, P.th, P.Editor, P.msg, P.markDirty, P.pushUndo

local LANG_NAME = { es = 'Español', en = 'Inglés' }
local MARKS = { 'jump', 'run', 'crouch', 'grab', 'light', 'left', 'right', 'special' }      -- (src/world/entities/types/items/hint.lua)

-- Claves que usan los carteles de los niveles: { [clave] = { 'tutorial', … } } (se busca una vez por diálogo)
local function usedKeys()
    local used = {}
    for _, f in ipairs(love.filesystem.getDirectoryItems(P.LEVELS_DIR)) do
        if f:match('%.json$') and not f:match('^_') then
            local src = love.filesystem.read(P.LEVELS_DIR .. '/' .. f) or ''
            local seen = {}
            for k in src:gmatch('"text"%s*:%s*"([%w_%.]+)"') do
                if not seen[k] then seen[k] = true; used[k] = used[k] or {}; table.insert(used[k], (f:gsub('%.json$', ''))) end
            end
        end
    end
    return used
end

local function reload(md)
    local S, err = Sheet.load()
    if not S then msg('Hoja de textos: ' .. tostring(err), 'error') end
    md.sheet = S
end

local function edit(md, key)
    local row = md.sheet.byKey[key]
    md.key, md.isNew, md.dirty, md.escWarned, md.asked = key, row == nil, false, false, nil
    md.texts = row and Sheet.texts(md.sheet, row) or {}
    for _, n in ipairs(md.sheet.head) do if n ~= 'key' and n ~= '' then md.texts[n] = md.texts[n] or '' end end
    ui.state.caret = {}
end

-- `target` = { props, key }: la propiedad del cartel que recibe la clave. mode: 'new' | 'edit' | 'pick'
function Editor.openTexts(target, mode)
    local md = { kind = 'texts', target = target, query = '', used = usedKeys(), signs = true }
    reload(md)
    if not md.sheet then return end
    local cur = target and target.props[target.key]
    if mode == 'new' or not cur then edit(md, Sheet.freeKey(md.sheet, E.model.path and E.model.path:match('([^/]+)%.json$') or E.model.name))
    else edit(md, cur) end
    E.modal = md
    if mode ~= 'pick' then ui.state.focus = 'txt_es' end
end

-- El campo de la propiedad en el panel derecho. Devuelve y, valor nuevo, ¿cambió?
function Editor.textKeyField(p, v, owner, x, y, w)
    local Lang = require 'src/core/Lang'
    ui.text('Texto del cartel', x, y + 2, th.text); y = y + 20
    if not Lang.has(v) then y = y + ui.hint('La clave «' .. v .. '» no está en la hoja de textos.', x, y, w, th.danger) + 6
    else
        local txt = v == 'tut.missing' and 'Este cartel todavía no tiene texto.' or Lang.get(v)
        local hgt = ui.textHeight(txt, w - 16) + 12
        ui.rect(x, y, w, hgt, th.bg, 4)
        ui.text(txt, x + 8, y + 6, v == 'tut.missing' and th.warn or th.text, ui.font, w - 16)
        y = y + hgt + 6
    end
    local target = { props = owner.props, key = p.key }
    local bw = (w - 12) / 3
    if ui.button('Nuevo', x, y, bw, 26, { font = ui.fontSm, tooltip = 'Escribir un texto nuevo para este cartel' }) then Editor.openTexts(target, 'new') end
    if ui.button('Editar', x + bw + 6, y, bw, 26, { font = ui.fontSm, disabled = v == 'tut.missing' or not Lang.has(v), tooltip = 'Cambiar este texto (en todos los carteles que lo usan)' }) then Editor.openTexts(target, 'edit') end
    if ui.button('Elegir…', x + 2 * (bw + 6), y, bw, 26, { font = ui.fontSm, tooltip = 'Usar un texto que ya existe' }) then Editor.openTexts(target, 'pick') end
    y = y + 32
    ui.text('Clave', x, y + 6, th.muted, ui.fontSm)
    local nv, ch = ui.textField('prop_' .. p.key, v, x + 44, y, w - 44, p.maxLen)
    return y + 32, nv, ch
end

local function apply(md, key)
    local t = md.target
    if t and t.props[t.key] ~= key then pushUndo(); t.props[t.key] = key; markDirty() end
end

local function saveText(md, use)
    if (md.texts.es or '') == '' then return msg('Falta el texto en español', 'warn') end
    if md.isNew and md.sheet.byKey[md.key] then return msg('La clave «' .. md.key .. '» ya existe: elige otra', 'warn') end
    -- (un texto que usan más sitios: se avisa una vez)
    local n = md.used[md.key] and #md.used[md.key] or 0
    if not md.isNew and n > 1 and md.asked ~= md.key then
        md.asked = md.key
        return msg('Lo usan ' .. n .. ' niveles: pulsa Guardar otra vez para cambiarlo en todos', 'warn')
    end
    local ok, err = Sheet.save(md.key, md.texts)
    if not ok then return msg(err, 'error') end
    reload(md)
    md.dirty, md.isNew = false, false
    msg('Texto guardado en la hoja: ' .. md.key)
    if use then apply(md, md.key); E.modal = nil; ui.state.focus = nil end
end

function Editor.drawTexts(md, x, y, w, h)
    ui.text('Textos de los carteles', x + 20, y + 14, th.text, ui.fontLg)
    if ui.button('Abrir la hoja', x + w - 260, y + 12, 120, 28, { font = ui.fontSm, tooltip = 'Abre assets/lang/translations.csv con tu programa de hojas de cálculo' }) then
        if not Sheet.openExternal() then msg('No se pudo abrir la hoja', 'error') end
    end
    if ui.button('Releer', x + w - 132, y + 12, 112, 28, { font = ui.fontSm, tooltip = 'Vuelve a leer la hoja, si la has cambiado fuera' }) then require('src/core/Lang').reload(); reload(md) end
    if not md.sheet then return end

    -- Izquierda: los que hay
    local lw = 330
    local lx, ly = x + 20, y + 52
    local q0 = md.query
    md.query = ui.textField('txt_search', md.query, lx, ly, lw, 40, 'Buscar por texto o por clave…')
    if md.query ~= q0 then ui.state.scroll['texts'] = 0 end
    ly = ly + 32
    local v, ch = ui.toggle('Solo los de carteles', md.signs, lx, ly, lw)
    if ch then md.signs = v; ui.state.scroll['texts'] = 0 end
    ly = ly + 30
    local TextUtil = require 'src/ui/TextUtil'
    local list = {}
    for _, r in ipairs(md.sheet.rows) do
        if r.key ~= '' and r.key:sub(1, 1) ~= '#' and (not md.signs or md.used[r.key] or r.key:match('^cartel%.') or r.key:match('^tut%.'))
           and TextUtil.matches(md.query, table.concat(r.cells, ' ')) then list[#list + 1] = r end
    end
    local rowH, areaH = 42, y + h - 60 - ly
    local yy = ui.beginScroll('texts', lx, ly, lw, areaH, #list * rowH)
    for i, r in ipairs(list) do
        local ry = yy + (i - 1) * rowH
        if ry + rowH >= ly and ry <= ly + areaH then
            local hov = ui.inside(lx, ry, lw - 14, rowH - 4)
            ui.rect(lx, ry, lw - 14, rowH - 4, r.key == md.key and th.accentDk or (hov and th.hover or th.panel2), 4)
            local t = Sheet.texts(md.sheet, r)
            ui.label(r.key, lx + 8, ry + 2, lw - 30, th.muted, 16)
            ui.label(((t.es or ''):gsub('\n', ' ')), lx + 8, ry + 18, lw - 30, th.text, 18)
            if hov and ui.state.pressed then
                ui.state.consumed = true
                if md.dirty and md.leave ~= r.key then md.leave = r.key; msg('Texto sin guardar: otro clic para descartarlo', 'warn')
                else md.leave = nil; edit(md, r.key) end
            end
        end
    end
    ui.endScroll()
    if #list == 0 then ui.text('Ninguno coincide.', lx + 4, ly + 4, th.muted) end

    -- Derecha: el que se escribe
    local ex, ew = lx + lw + 20, w - lw - 60
    local ey = y + 52
    ui.text(md.isNew and 'Texto nuevo' or 'Cambiar este texto', ex, ey + 4, th.accent)
    if not md.isNew and ui.button('Escribir uno nuevo', ex + ew - 150, ey, 150, 26, { font = ui.fontSm }) then
        if md.dirty and md.leave ~= '+' then md.leave = '+'; msg('Texto sin guardar: otro clic para descartarlo', 'warn')
        else md.leave = nil; edit(md, Sheet.freeKey(md.sheet, E.model.path and E.model.path:match('([^/]+)%.json$') or E.model.name)); ui.state.focus = 'txt_es' end
    end
    ey = ey + 34
    ui.text('Clave', ex, ey + 6, th.muted, ui.fontSm)
    if md.isNew then
        local k, kch = ui.textField('txt_key', md.key, ex + 60, ey, ew - 60, 60)
        if kch then md.key, md.dirty = k, true end
    else ui.text(md.key, ex + 60, ey + 5, th.text) end
    ey = ey + 34
    -- (una caja por idioma de la hoja: un idioma nuevo sale solo)
    local langs = {}
    for _, n in ipairs(md.sheet.head) do if n ~= 'key' and n ~= 'notes' and n ~= '' then langs[#langs + 1] = n end end
    local boxH = math.max(46, math.min(110, (y + h - 60 - ey - 100) / #langs - 24))
    for _, n in ipairs(langs) do
        ui.text((LANG_NAME[n] or n) .. ((n ~= 'es' and (md.texts[n] or '') == '') and '  (vacío: sale el español)' or ''), ex, ey, th.muted, ui.fontSm); ey = ey + 17
        if ui.state.focus == 'txt_' .. n then md.lastBox = n end
        local t, tch = ui.textArea('txt_' .. n, md.texts[n] or '', ex, ey, ew, boxH, 600)
        if tch then md.texts[n], md.dirty, md.escWarned = t, true, false end
        ey = ey + boxH + 7
    end
    ui.text('Botones del aparato del jugador (se ponen donde está el cursor)', ex, ey, th.muted, ui.fontSm); ey = ey + 17
    local bx = ex
    for _, k in ipairs(MARKS) do
        local s = '{' .. k .. '}'
        local bw = ui.fontSm:getWidth(s) + 12
        if ui.button(s, bx, ey, bw, 22, { font = ui.fontSm }) then
            local n = md.lastBox or 'es'
            md.texts[n] = ui.insertAt('txt_' .. n, md.texts[n] or '', s); md.dirty = true
        end
        bx = bx + bw + 4
    end
    ey = ey + 28
    local u = md.used[md.key]
    if u then ui.label('Lo usan: ' .. table.concat(u, ', '), ex, ey, ew, #u > 1 and th.warn or th.muted, 18) end

    local by = y + h - 46
    if E.msg and E.msgT > 0 then ui.label(E.msg, lx, by, lw + 10, (E.msgKind == 'warn' and th.warn) or (E.msgKind == 'error' and th.danger) or th.ok, 30) end
    if ui.button('Cerrar', x + w - 110, by, 90, 30) then
        if md.dirty and not md.escWarned then md.escWarned = true; msg('Texto sin guardar: Cerrar otra vez para descartarlo', 'warn') else E.modal = nil; ui.state.focus = nil end
    end
    if md.target then
        if md.dirty or md.isNew then
            if ui.button('Guardar y usar en el cartel', x + w - 320, by, 200, 30, { color = th.accentDk }) then saveText(md, true) end
        elseif ui.button('Usar en el cartel', x + w - 320, by, 200, 30, { color = th.accentDk }) then apply(md, md.key); E.modal = nil; ui.state.focus = nil end
    elseif ui.button('Guardar', x + w - 230, by, 110, 30, { color = th.accentDk, disabled = not md.dirty }) then saveText(md, false) end
end
end
