-- PILAR de los niveles Flappy (docs/design/flappy-prequel.md): las columnas huecas del Valle de los Pilares, las
-- "tuberías" del Flappy de siempre. SOLO para niveles Flappy (`flappyOnly`: el editor no lo ofrece en los demás y
-- level_check falla si aparece en uno). No es sólido: tocarlo con la hitbox interna quita 1 de vida (material
-- 'hurtful') y la invulnerabilidad del golpe deja ATRAVESARLO (la regla del diseño). La boca se pone sola en la cara
-- que da al aire (arriba o abajo). Arte: tools/art/world/make_flappy_pillars.py.
local BODY = { image = 'assets/images/world/tiles/pillar.png' }
local CAP  = { image = 'assets/images/world/tiles/pillar_cap.png' }
-- En el Pantano (nivel con lodo) los pilares son TRONCOS (tools/art/world/make_flappy_swamp.py)
local SWAMP_BODY = 'assets/images/world/tiles/pillar_swamp.png'
local SWAMP_CAP  = 'assets/images/world/tiles/pillar_swamp_cap.png'
-- En el Desierto (arenas movedizas), COLUMNAS en ruinas (tools/art/world/make_flappy_desert.py)
local DESERT_BODY = 'assets/images/world/tiles/pillar_desert.png'
local DESERT_CAP  = 'assets/images/world/tiles/pillar_desert_cap.png'
-- En la Taiga (nieve honda), PINOS: la boca de arriba lleva nieve, así que la de abajo es otra (tools/art/world/make_flappy_taiga.py)
local TAIGA_BODY  = 'assets/images/world/tiles/pillar_taiga.png'
local TAIGA_CAP   = 'assets/images/world/tiles/pillar_taiga_cap.png'
local TAIGA_UNDER = 'assets/images/world/tiles/pillar_taiga_under.png'
-- En la Tundra (mar helado), HIELO (tools/art/world/make_flappy_tundra.py)
local TUNDRA_BODY  = 'assets/images/world/tiles/pillar_tundra.png'
local TUNDRA_CAP   = 'assets/images/world/tiles/pillar_tundra_cap.png'
local TUNDRA_UNDER = 'assets/images/world/tiles/pillar_tundra_under.png'
-- En el Océano (mar), ROCA de mar con percebes y algas (tools/art/world/make_flappy_ocean.py)
local OCEAN_BODY  = 'assets/images/world/tiles/pillar_ocean.png'
local OCEAN_CAP   = 'assets/images/world/tiles/pillar_ocean_cap.png'
local OCEAN_UNDER = 'assets/images/world/tiles/pillar_ocean_under.png'
local imgs = {}
local function img(path)
    if imgs[path] == nil then
        local ok, im = pcall(love.graphics.newImage, path)
        imgs[path] = ok and im or false
        if ok then im:setFilter('nearest', 'nearest') end
    end
    return imgs[path]
end

-- ¿Cerrado por ese lado (dr = -1 arriba, 1 abajo)? Otro pilar, algo sólido o el borde del mapa: sin boca
local function closed(ctx, dr)
    local lv = ctx.level
    if not (lv and ctx.col and ctx.row) then return dr > 0 end   -- (miniatura del editor: boca arriba)
    local r = ctx.row + dr
    if r < 1 or r > lv.tileH then return true end                -- (el borde: también sin suelo debajo, openBottom)
    local n = lv:getDef(ctx.col, r)
    return n == nil or n.name == 'pillar' or n.collision == 'solid'
end

-- La piedra de los pilares de ese nivel (el espejismo la usa: traps/mirage.lua) → cuerpo, boca, boca de abajo si es otra (rutas)
local function art(level)
    local mud = level and level.mud
    if mud == 'sea' then return OCEAN_BODY, OCEAN_CAP, OCEAN_UNDER end
    if mud == 'ice' then return TUNDRA_BODY, TUNDRA_CAP, TUNDRA_UNDER end
    if mud == 'snow' then return TAIGA_BODY, TAIGA_CAP, TAIGA_UNDER end
    if mud == 'sand' then return DESERT_BODY, DESERT_CAP elseif mud then return SWAMP_BODY, SWAMP_CAP end
    return BODY.image, CAP.image
end

return {
    bodyImage = function(level) return img((art(level))) end,
    id = 59, name = 'pillar', label = 'Pilar (Flappy)', category = 'Flappy',
    flappyOnly = true,
    collision = 'none', material = 'hurtful', enemySolid = true,
    hitbox = { x = 2 / 16, y = 0, w = 12 / 16, h = 1 },
    editorColor = { 0.1, 0.1, 0.16 },
    texture = BODY,
    draw = function(t, ctx)
        local up, down = not closed(ctx, -1), not closed(ctx, 1)
        local body, cap, under = art(ctx.level)
        local hang = down and not up                           -- (boca abajo)
        local im = img(hang and under or (up or down) and cap or body)
        if not im then return end
        local s = ctx.size / im:getHeight()
        love.graphics.setColor(1, 1, 1, 1)
        if not hang or under then
            love.graphics.draw(im, ctx.x, ctx.y, 0, s, s)
        else                                                   -- (boca abajo: la misma imagen volteada)
            love.graphics.draw(im, ctx.x, ctx.y + ctx.size, 0, s, -s)
        end
    end,
}
