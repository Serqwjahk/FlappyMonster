-- src/editor/EditorHud.lua
-- PARTE de src/editor/Editor.lua: lo que flota sobre el mapa — la línea de ayuda (qué hace cada botón AHORA) y el
-- minimapa (clic o arrastrar: ir ahí; N lo oculta) —. La barra rápida está con la paleta (EditorPalette.lua).
local ui = require 'src/editor/ui'

return function(E, P)
local TT, ET, Codec, th, Editor, T = P.TT, P.ET, P.Codec, P.th, P.Editor, P.T
local Brush = P.Brush

-- ── Línea de ayuda ────────────────────────────────────────────────────────────
local function hintText()
    if E.paste then return 'Clic: pegar  ·  Mayús + clic: pegar varias veces  ·  Esc: cancelar' end
    local tool, pick = E.tool, E.pick
    if tool == 'select' then
        if #E.sel == 0 then return 'Clic: elegir  ·  Arrastrar: elegir varias  ·  Clic derecho: borrar' end
        return 'Arrastrar o flechas: mover  ·  Mayús + clic: añadir  ·  Ctrl+D: duplicar  ·  Supr: eliminar'
    elseif tool == 'link' then
        return E.Sel.switch() and 'Clic en un objeto o en Bloques ON/OFF: conectar o desconectar  ·  Clic en otro Activador: cambiar'
            or 'Clic en el Activador ON/OFF que quieres conectar'
    elseif tool == 'erase' then return 'Clic o arrastrar: borrar lo de más arriba (al arrastrar, solo cosas de la misma clase)'
    elseif tool == 'pick' then return 'Clic: copiar lo que hay ahí, con sus ajustes' end
    local out = { ({ brush = 'Clic: poner', rect = 'Arrastrar: llenar un rectángulo', line = 'Arrastrar: trazar una línea', fill = 'Clic: rellenar la zona' })[tool]
                  .. ' ' .. Brush.label(), 'Clic derecho: borrar' }
    if pick.kind == 'zone' then out = { 'Arrastrar: crear una zona de jefe (clic = una pantalla)' } end
    if pick.kind == 'spike' or (pick.kind == 'entity' and ET.variantsOf(pick.id)) then out[#out + 1] = 'X: girar' end
    if Brush.canMini() then out[#out + 1] = 'M: ' .. (E.mini and 'entero' or 'mini') end
    if Brush.canFake() then out[#out + 1] = 'T: ' .. (E.fake and 'de verdad' or 'falso') end
    return table.concat(out, '  ·  ')
end
function Editor.drawHints()
    local cx, cy, cw = P.canvasRect()
    local s = hintText()
    local w = math.min(cw - 16, ui.fontSm:getWidth(s) + 20)
    ui.rect(cx + 8, cy + 8, w, 22, { th.panel[1], th.panel[2], th.panel[3], 0.88 }, 5)
    ui.label(s, cx + 18, cy + 8, w - 16, th.text, 22)
end

-- ── Minimapa ──────────────────────────────────────────────────────────────────
-- Color de un bloque: la media de su dibujo (una vez por tipo)
local avg = {}
local function colorOf(id)
    if avg[id] == nil then
        local d = TT.get(id)
        avg[id] = false
        if d.id ~= TILE_EMPTY then
            local cv = love.graphics.newCanvas(16, 16)
            love.graphics.push('all')
            love.graphics.reset()
            love.graphics.setCanvas(cv); love.graphics.clear(0, 0, 0, 0)
            P.drawTileThumb(d, 0, 0, 16)
            love.graphics.pop()
            local data, r, g, b, n = cv:newImageData(), 0, 0, 0, 0
            for y = 0, 15 do for x = 0, 15 do
                local pr, pg, pb, pa = data:getPixel(x, y)
                if pa > 0.3 then r, g, b, n = r + pr, g + pg, b + pb, n + 1 end
            end end
            cv:release()
            if n > 0 then avg[id] = { r / n, g / n, b / n } end
        end
    end
    return avg[id]
end

local map, mapW, mapH
local function rebuildMap()
    local m = E.model
    local data = love.image.newImageData(m.width, m.height)
    for r = 1, m.height do
        for c = 1, m.width do
            local raw = m.tiles[r][c]
            local id = Codec.id(raw)
            local col = id ~= TILE_WATER and colorOf(id) or nil
            local water = id == TILE_WATER or Codec.isWaterlogged(raw)
            if col then data:setPixel(c - 1, r - 1, col[1], col[2], col[3], 1)
            elseif Codec.hasSpikes(raw) then data:setPixel(c - 1, r - 1, 0.9, 0.9, 0.95, 1)
            elseif water then data:setPixel(c - 1, r - 1, 0.15, 0.4, 0.8, 0.8)
            else
                local bg = Codec.id(m.bgTiles[r][c])
                local bcol = bg ~= TILE_EMPTY and colorOf(bg)
                if bcol then data:setPixel(c - 1, r - 1, bcol[1] * 0.4, bcol[2] * 0.4, bcol[3] * 0.4, 1) end
            end
        end
    end
    if map and mapW == m.width and mapH == m.height then map:replacePixels(data)
    else
        if map then map:release() end
        map, mapW, mapH = love.graphics.newImage(data), m.width, m.height
        map:setFilter('nearest', 'nearest')
    end
    E.mapDirty = false
end

local CAT_COLOR = { Enemigos = { 1, 0.4, 0.4 }, Jefes = { 1, 0.2, 0.6 }, Trampas = { 1, 0.6, 0.2 }, Mecanismos = { 0.4, 0.8, 1 }, Objetos = { 1, 0.9, 0.3 } }
function Editor.drawMinimap()
    E.hudMinimap = nil
    if not E.minimap or not E.model then return end
    if E.mapDirty or not map then rebuildMap() end
    local cx, cy, cw, ch = P.canvasRect()
    local k = math.min(200 / mapW, 90 / mapH)
    local w, h = math.max(8, mapW * k), math.max(8, mapH * k)
    local x, y = math.floor(cx + cw - w - 14), math.floor(cy + 40)            -- (bajo la línea de ayuda)
    E.hudMinimap = { x - 4, y - 4, w + 8, h + 8 }
    ui.rect(x - 4, y - 4, w + 8, h + 8, { th.panel[1], th.panel[2], th.panel[3], 0.92 }, 5)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(map, x, y, 0, w / mapW, h / mapH)
    for _, e in ipairs(E.model.entities) do
        local c = CAT_COLOR[ET.get(e.type).category] or th.text
        love.graphics.setColor(c)
        love.graphics.rectangle('fill', x + (e.col - 0.5) * w / mapW - 1, y + (e.row - 0.5) * h / mapH - 1, 2, 2)
    end
    local ps = E.model.playerStart
    love.graphics.setColor(th.ok)
    love.graphics.rectangle('fill', x + (ps[1] - 0.5) * w / mapW - 2, y + (ps[2] - 0.5) * h / mapH - 2, 4, 4)
    -- La vista
    local t = T()
    local vx0, vy0 = math.max(0, E.camX / t), math.max(0, E.camY / t)
    local vx1, vy1 = math.min(mapW, (E.camX + cw / E.zoom) / t), math.min(mapH, (E.camY + ch / E.zoom) / t)
    if vx1 > vx0 and vy1 > vy0 then
        love.graphics.setColor(1, 1, 1, 0.9)
        love.graphics.rectangle('line', x + vx0 * w / mapW, y + vy0 * h / mapH, (vx1 - vx0) * w / mapW, (vy1 - vy0) * h / mapH)
    end
    local st = ui.state
    if ui.inside(x - 4, y - 4, w + 8, h + 8) then
        ui.tooltip('Clic: ir ahí  ·  N: ocultar el minimapa')
        if st.pressed then st.active = 'minimap'; st.consumed = true end
    end
    if st.active == 'minimap' and st.down then Editor.centerOn((st.mx - x) / w * mapW + 0.5, (st.my - y) / h * mapH + 0.5) end
end
end
