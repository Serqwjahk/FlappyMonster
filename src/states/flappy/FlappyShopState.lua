-- src/states/flappy/FlappyShopState.lua
-- La TIENDA de una zona de la campaña Flappy (docs/design/powerups.md § Shops on the world maps; docs/gameplay/
-- flappy-campaign.md § Shop): lo que vende (src/flappy/Shops.lua: el ESPECIAL de la zona y dos que rotan con cada etapa
-- terminada), con el MONEDERO y el inventario. Lo que no se puede
-- pagar, apagado. Comprar pide confirmación (COMPRAR / CANCELAR) y gasta el monedero con FlappyRun.buy (se guarda ya);
-- inventario lleno o 3 de ese tipo: se rechaza con un aviso y no se gasta.
-- UNA ESCENA (el usuario, 2026-12-22: antes salían la música y el fondo de los menús): se está DENTRO del puesto del
-- mercader — el mismo en todas las zonas, con su música (`flappy_shop`); por la ventana se ve el fondo del mapa de la
-- zona —, él detrás del mostrador y los artículos encima, cada uno con su etiqueta. El mercader HABLA en un bocadillo, letra a
-- letra, que le sale de la boca: saluda (distinto si acaba de aparecer en otra zona o si ha cambiado el género), cuenta qué
-- hace lo elegido con su coletilla, comenta las compras y, si se le habla (o se tarda), cuenta cosas: LINES
-- (textos `shop.*` de assets/lang/translations.csv; añadir una frase = una fila más y su número aquí). Cada tres charlas, un
-- capítulo de SU HISTORIA (shop.story.<n>, en orden; hasta dónde va, en la partida: `shopStory`).
--   ← → (o ↑ ↓) elegir — a la izquierda del primero está ÉL (sel = 0) — · ENTER comprar / charlar (con una frase a medias,
--   en él: la acaba) · ATRÁS al mapa · tocar un artículo: elegirlo (el elegido: comprar), tocarlo a él: charlar
--   args = { zone = índice de la zona (src/flappy/Zones.lua), selected = artículo elegido al entrar }
-- Arte: assets/images/flappy/shop/ (tools/art/ui/make_flappy_shop.py): el cuarto a ×6, centrado; en 960 de ancho se ven sus
-- 160 px del medio. Se abre desde el mapa de la zona (FlappyMapState) y vuelve a él, con la tienda elegida.
local BaseState     = require 'src/core/BaseState'
local CornerButtons = require 'src/ui/CornerButtons'
local MenuKit       = require 'src/ui/menu/MenuKit'
local MenuList      = require 'src/ui/menu/MenuList'
local MenuAnim      = require 'src/ui/menu/MenuAnim'
local Transition    = require 'src/ui/menu/Transition'
local FlappyRun     = require 'src/flappy/FlappyRun'
local Shops         = require 'src/flappy/Shops'
local Zones         = require 'src/flappy/Zones'
local Powerups      = require 'src/world/powerups/Powerups'
local utf8          = require 'utf8'
local L = require 'src/core/Lang'

local FlappyShopState = BaseState:new()

-- ── Lo que dice ─────────────────────────────────────────────────────────────
-- talk = para todas las zonas; zone[id] = además, en esa. En orden barajado, sin repetir hasta contarlas todas
-- done = además, en esa zona, vencido su jefe · moved = saludo si la última tienda visitada fue la de otra zona · new = si el
-- género ha rotado desde la última visita · pitch = coletillas de cada artículo
local LINES = { hello = 10, moved = 6, new = 4, thanks = 10, poor = 5, talk = 44, story = 10, pitch = 2,
                zone = { valle = 12, pantano = 14 }, done = { valle = 3, pantano = 3 } }
local TALK_CPS = 42                      -- letras por segundo
local VOICE_EVERY = 0.085                -- s entre sílabas de su voz
local DESC_AFTER = 2.5                   -- s tras el saludo: cuenta qué hace lo elegido
local CHAT_AFTER = 14                    -- s sin tocar nada: cuenta algo él solo
local POSE_T = 1.6                       -- s que se queda contento o apenado
local decks = {}                         -- lo que queda en cada baraja de frases (mientras dure el juego)
local chats = 0                          -- charlas pedidas (cada 3, un capítulo de su historia)

-- La siguiente de una baraja (`fill()` → todas sus claves): en orden barajado, sin repetir hasta contarlas todas
local function nextOf(name, fill)
    local deck = decks[name]
    if not deck or #deck == 0 then
        deck = fill()
        for i = #deck, 2, -1 do local j = math.random(i); deck[i], deck[j] = deck[j], deck[i] end
        decks[name] = deck
    end
    return table.remove(deck)
end
-- `prefix`1 … `prefix`n (en `out`, si se da)
local function keys(prefix, n, out)
    out = out or {}
    for i = 1, n or 0 do out[#out + 1] = prefix .. i end
    return out
end
local function one(prefix, n) return nextOf(prefix, function() return keys(prefix, n) end) end

-- ── Medidas (px de pantalla; el cuarto, a ×6 y centrado) ────────────────────
local S = 6
local ROOM_W, COUNTER_Y = 288, 456       -- px de arte de ancho; dónde empieza el mostrador
local MAP_S = 4                          -- el fondo del mapa, por la ventana
local HIM_DX, HIM_Y, HIM_W = -360, 282, 180   -- el mercader: su centro respecto al de la pantalla, su y, su lado
local ICON_S = 12                        -- iconos de 12x12, al grano del cuerpo del mercader (el doble que el cuarto): se tienen que ver
local ITEM_BOTTOM = 474                  -- dónde se posan, en su cojín
local STAND_Y = 462                      -- el cojín (24x6 ×6), en el tablero
local TAG_Y, TAG_H = 516, 132
local BUB_BOTTOM, BUB_PAD, BUB_MIN = 312, 20, 150   -- el bocadillo: crece hacia arriba desde ahí; ancho mínimo
local TAIL_W, TAIL_S = 26, 4             -- la punta (26x15): de su esquina de abajo a la izquierda a la boca
local POP_T = 0.14                       -- s que tarda en salirle de la boca
local START_T = 0.35                     -- s tras entrar: empieza a hablar (se está abriendo el iris)
local INK = { 0.23, 0.14, 0.1 }
local NOTICE_T = 2.5                     -- s que se ve el aviso de una compra

local art, icons, iconQ, iconGap, himQ, nineQ
local function loadArt()
    if art then return end
    local function img(p) local i = love.graphics.newImage(p); i:setFilter('nearest', 'nearest'); return i end
    art = {}
    for _, n in ipairs({ 'room', 'counter', 'merchant-Sheet', 'sack', 'bubble', 'bubble_tail', 'tag', 'stand', 'halo' }) do
        art[n] = img('assets/images/flappy/shop/' .. n .. '.png')
    end
    himQ = {}
    for i = 1, 6 do himQ[i] = love.graphics.newQuad((i - 1) * 30, 0, 30, 30, art['merchant-Sheet']:getDimensions()) end
    nineQ = {}
    for r = 0, 2 do for c = 0, 2 do nineQ[#nineQ + 1] = love.graphics.newQuad(c * 8, r * 8, 8, 8, 24, 24) end end
    icons = img('assets/images/ui/powerups/icons-Sheet.png')
    iconQ, iconGap = {}, {}
    local data = love.image.newImageData('assets/images/ui/powerups/icons-Sheet.png')
    for i = 1, icons:getWidth() / 12 do
        iconQ[i] = love.graphics.newQuad((i - 1) * 12, 0, 12, 12, icons:getDimensions())
        -- (filas vacías debajo del dibujo: para posarlo en su cojín, no en el aire)
        local gap = 0
        for y = 11, 0, -1 do
            local any = false
            for x = 0, 11 do if select(4, data:getPixel((i - 1) * 12 + x, y)) > 0 then any = true end end
            if any then gap = 11 - y; break end
        end
        iconGap[i] = gap
    end
end

-- Un panel de 24x24 a ×4 estirado por piezas de 8 (el bocadillo, la etiqueta)
local function panel(im, x, y, w, h, a)
    local e = 32
    local xs, ws = { x, x + e, x + w - e }, { 4, (w - 2 * e) / 8, 4 }
    local ys, hs = { y, y + e, y + h - e }, { 4, (h - 2 * e) / 8, 4 }
    love.graphics.setColor(1, 1, 1, a or 1)
    for r = 1, 3 do for c = 1, 3 do love.graphics.draw(im, nineQ[(r - 1) * 3 + c], xs[c], ys[r], 0, ws[c], hs[r]) end end
end

function FlappyShopState:enter(args)
    args = args or {}
    self.zone = args.zone or (FlappyRun.data and FlappyRun.data.world) or 1
    local d = FlappyRun.data
    local turn = d and d.shopTurn or 0
    self.items = Shops.forZone(self.zone, turn)
    self.sel = math.max(1, math.min(#self.items, args.selected or 1))
    self.confirm = nil                   -- (la ventana de COMPRAR / CANCELAR abierta: { sel })
    self.notice, self.noticeT, self.noticeOk = nil, 0, false
    self.N = #self.items + 4             -- rótulo, monedero, él, una por artículo, pie
    self.anim = MenuAnim.new({ n = self.N })
    self.t, self.idleT, self.voiceT, self.pose, self.poseT = 0, 0, 0, nil, 0
    local Z = Zones.get(self.zone)
    self.zoneId = Z and Z.id
    self.view = Z and Z.map and Z.map.art and ('assets/images/flappy/map/' .. Z.map.art .. '_bg.png') or nil
    if self.view then self.view = love.graphics.newImage(self.view); self.view:setFilter('nearest', 'nearest') end
    Sound.playMusic('flappy_shop')
    Sound.play('shopBell')
    -- el saludo: la primera vez que se entra en esta partida, el suyo; luego, si viene de otra zona, si hay género nuevo o normal
    local hello = 'shop.hello.first'
    if d then
        local z = self.zoneId or '?'
        d.shopSeen = d.shopSeen or {}
        if d.shopMet then
            if d.shopLast and d.shopLast ~= z then hello = one('shop.hello.moved.', LINES.moved)
            elseif d.shopSeen[z] and d.shopSeen[z] ~= turn then hello = one('shop.hello.new.', LINES.new)
            else hello = one('shop.hello.', LINES.hello) end
        end
        if not d.shopMet or d.shopLast ~= z or d.shopSeen[z] ~= turn then
            d.shopMet, d.shopLast, d.shopSeen[z] = true, z, turn
            FlappyRun.save()
        end
    end
    self:_speak(hello)
    self.descT = DESC_AFTER
end

-- ── El mercader habla ───────────────────────────────────────────────────────
-- (key = clave de idioma o { claves } seguidas; args = lo que va dentro)
function FlappyShopState:_lineText(key, args)
    if type(key) == 'string' then return L(key, args or {}) end
    local out = {}
    for i, k in ipairs(key) do
        out[i] = L(k, args or {})
        if i < #key and not out[i]:find('[%.!%?]$') then out[i] = out[i] .. '.' end      -- (las descripciones van sin punto)
    end
    return table.concat(out, ' ')
end
function FlappyShopState:_speak(key, args, pose)
    local text = self:_lineText(key, args)
    self.speech = { key = key, text = text, n = utf8.len(text) or #text, shown = 0, t = 0 }
    self.idleT, self.descT, self.voiceT = 0, nil, 0
    self.pose, self.poseT = pose, pose and POSE_T or 0
end
function FlappyShopState:_talking() return self.speech ~= nil and self.speech.shown < self.speech.n end
function FlappyShopState:_describe()
    local it = self.items[self.sel]
    if it then self:_speak({ 'powerup.' .. it.id .. '.desc', one('shop.pitch.' .. it.id .. '.', LINES.pitch) }, nil, 'show') end
end
-- Cuenta algo: la siguiente de la baraja de la zona (vencido su jefe, con lo que tiene que decir de eso) o, si se lo han pedido
-- (`asked`), cada tres charlas el capítulo siguiente de su historia
function FlappyShopState:_chat(asked)
    local d = FlappyRun.data
    if asked then
        chats = chats + 1
        local told = d and d.shopStory or 0
        if d and chats % 3 == 2 and told < LINES.story then
            d.shopStory = told + 1
            FlappyRun.save()
            return self:_speak('shop.story.' .. d.shopStory)
        end
    end
    local Z, id = Zones.get(self.zone), self.zoneId or '?'
    local won = Z and Z.boss and FlappyRun.isDone(Z.boss) and LINES.done[id] or 0
    self:_speak(nextOf('talk.' .. id .. won, function()
        return keys('shop.talk.' .. id .. '.done.', won, keys('shop.talk.' .. id .. '.', LINES.zone[id], keys('shop.talk.', LINES.talk)))
    end))
end
-- Todo lo que puede decir en cualquier zona (claves, o { claves } seguidas): para comprobar que cabe
function FlappyShopState:allLines()
    local out = { 'shop.hello.first', 'shop.full', 'shop.type_full' }
    keys('shop.hello.', LINES.hello, out); keys('shop.hello.moved.', LINES.moved, out); keys('shop.hello.new.', LINES.new, out)
    keys('shop.poor.', LINES.poor, out); keys('shop.talk.', LINES.talk, out); keys('shop.story.', LINES.story, out)
    for z, n in pairs(LINES.zone) do keys('shop.talk.' .. z .. '.', n, out) end
    for z, n in pairs(LINES.done) do keys('shop.talk.' .. z .. '.done.', n, out) end
    for i = 1, LINES.thanks do out[#out + 1] = { 'shop.bought', 'shop.thanks.' .. i } end
    for _, p in ipairs(Powerups.forMode('flappy')) do
        for i = 1, LINES.pitch do out[#out + 1] = { 'powerup.' .. p.id .. '.desc', 'shop.pitch.' .. p.id .. '.' .. i } end
    end
    return out
end

function FlappyShopState:_wallet() return (FlappyRun.data and FlappyRun.data.wallet) or 0 end
function FlappyShopState:_owned(id) return (FlappyRun.data and FlappyRun.data.inventory and FlappyRun.data.inventory[id]) or 0 end
function FlappyShopState:_affordable(i) local it = self.items[i]; return it ~= nil and self:_wallet() >= it.price end

-- Geometría (al dibujar: WINDOW_W cambia): los artículos en fila sobre el mostrador, a la derecha del mercader. Cada
-- `card` (lo que se toca) va del artículo al final de su etiqueta
function FlappyShopState:_layout()
    local n = math.max(1, #self.items)
    local cx = math.floor(WINDOW_W / 2)
    local x0, x1 = cx - 236, cx + math.min(cx - 28, 580)
    local gap = 16
    local cw = math.min(250, math.floor((x1 - x0 - gap * (n - 1)) / n))
    local left = math.floor(x0 + (x1 - x0 - cw * n - gap * (n - 1)) / 2)
    local cards = {}
    for i = 1, #self.items do
        cards[i] = { x = left + (i - 1) * (cw + gap), y = ITEM_BOTTOM - 12 * ICON_S, w = cw, h = TAG_Y + TAG_H - ITEM_BOTTOM + 12 * ICON_S }
    end
    return { cx = cx, x0 = x0, x1 = x1, cards = cards, mouth = { x = cx + HIM_DX, y = HIM_Y + 96 },
             him = { x = cx + HIM_DX - 70, y = HIM_Y + 6, w = 140, h = COUNTER_Y - HIM_Y - 6 },
             purse = { x = cx + HIM_DX - 112, y = TAG_Y, w = 224, h = 92 } }
end
-- El bocadillo de un texto entero (no crece al ir saliendo las letras): tan ancho como lo que dice, posado siempre a la misma
-- altura, y su punta (`tip`) junto a la boca
function FlappyShopState:_bubble(text)
    local Ly = self:_layout()
    local x0 = Ly.cx + HIM_DX + 108
    local _, lines = FONT_MED:getWrap(text, Ly.x1 - x0 - 2 * BUB_PAD - 8)
    local tw = 0
    for _, line in ipairs(lines) do tw = math.max(tw, FONT_MED:getWidth(line)) end
    local lh = FONT_MED:getHeight() + 8
    local h = math.max(68, #lines * lh - 8 + 2 * BUB_PAD)
    return { x = x0, y = BUB_BOTTOM - h, w = math.max(BUB_MIN, math.ceil((tw + 2 * BUB_PAD + 8) / 4) * 4), h = h, lines = lines, lh = lh,
             tip = { x = Ly.mouth.x + 44, y = BUB_BOTTOM + 14 * TAIL_S - 4 } }
end

-- (el aviso de una compra, que además lo dice él: contento o apenado)
function FlappyShopState:_say(key, ok, args)
    self.notice, self.noticeT, self.noticeOk = L(key, args), NOTICE_T, ok
    self:_speak(ok and { key, one('shop.thanks.', LINES.thanks) } or key, args, ok and 'happy' or 'sad')
end

function FlappyShopState:_pick(k)
    if k == self.sel then return end
    self.sel = k
    Sound.play('select', 0.94 + 0.05 * k)
    if k == 0 then self.idleT = 0 else self:_describe() end
end
function FlappyShopState:_move(d) self:_pick((self.sel + d) % (#self.items + 1)) end

-- Hablarle: si está a medias, acaba la frase; si no, cuenta otra cosa
function FlappyShopState:_talk()
    if self:_talking() then self.speech.shown, self.speech.t = self.speech.n, POP_T; self.idleT = 0; return end
    self:_chat(true)
end

-- ENTER / tocar la elegida: sin puntos o sin sitio se avisa ya (no hay nada que confirmar); si no, la confirmación
function FlappyShopState:_try()
    if self.sel == 0 then return self:_talk() end
    local it = self.items[self.sel]
    if not it then return end
    local name = L('powerup.' .. it.id)
    if not self:_affordable(self.sel) then Sound.play('headBump'); return self:_say(one('shop.poor.', LINES.poor), false) end
    if FlappyRun.inventoryCount() >= FlappyRun.MAX_TOTAL then Sound.play('headBump'); return self:_say('shop.full', false, { m = FlappyRun.MAX_TOTAL }) end
    if self:_owned(it.id) >= FlappyRun.MAX_TYPE then Sound.play('headBump'); return self:_say('shop.type_full', false, { name = name, m = FlappyRun.MAX_TYPE }) end
    Sound.play('select')
    self.confirm = { sel = 1 }
end

function FlappyShopState:_buy()
    local it = self.items[self.sel]
    self.confirm = nil
    if not it then return end
    local r = FlappyRun.buy(it.id, it.price)
    local name = L('powerup.' .. it.id)
    if r == 'ok' then
        Sound.play('collect')
        self:_say('shop.bought', true, { name = name })
    else
        Sound.play('headBump')
        self:_say(r == 'poor' and one('shop.poor.', LINES.poor) or 'shop.' .. r, false, { name = name, m = (r == 'full') and FlappyRun.MAX_TOTAL or FlappyRun.MAX_TYPE })
    end
end

function FlappyShopState:_choose(i)
    if i == 1 then return self:_buy() end
    Sound.play('select', 0.85)
    self.confirm = nil
end

function FlappyShopState:_back()
    Sound.play('select', 0.85)
    local h = self:_layout().him
    Transition.go('flappy_map', { world = self.zone, shop = true }, h.x + h.w / 2, h.y + h.h / 2, { music = true })   -- (con la tienda elegida)
end
-- (el iris se abre desde él: src/ui/menu/Transition.lua)
function FlappyShopState:transitionPoint()
    local h = self:_layout().him
    return h.x + h.w / 2, h.y + h.h / 2
end

-- La frase que sale letra a letra, con su voz; luego, lo elegido o una charla si se tarda
function FlappyShopState:_updateSpeech(dt)
    local sp = self.speech
    if self.t < START_T then return end
    sp.t = sp.t + dt
    if sp.t < POP_T then return end
    if self:_talking() then
        sp.shown = math.min(sp.n, sp.shown + TALK_CPS * dt)
        self.voiceT = self.voiceT - dt
        if self.voiceT <= 0 then
            self.voiceT = VOICE_EVERY
            Sound.play('merchantTalk', 0.86 + math.random() * 0.34, 0.6)
        end
        return
    end
    self.poseT = math.max(0, self.poseT - dt)
    self.idleT = self.idleT + dt
    if self.confirm then return end
    if self.descT and self.idleT >= self.descT then return self:_describe() end
    if self.idleT >= CHAT_AFTER then self:_chat() end
end

function FlappyShopState:update(dt)
    self.t = self.t + dt
    self.anim:update(dt)
    if self.noticeT > 0 then self.noticeT = math.max(0, self.noticeT - dt) end
    if self.anim:busy() then return end
    self:_updateSpeech(dt)
    if self.confirm then
        if Input.pressed('back') then return self:_choose(2) end
        if Input.pressed('nav_up') or Input.pressed('nav_down') then
            self.confirm.sel = 3 - self.confirm.sel
            Sound.play('select')
        end
        if Input.pressed('confirm') then return self:_choose(self.confirm.sel) end
        return
    end
    if Input.pressed('nav_left') or Input.pressed('nav_up') then self:_move(-1) end
    if Input.pressed('nav_right') or Input.pressed('nav_down') then self:_move(1) end
    if Input.pressed('confirm') then return self:_try() end
    if Input.pressed('back') then return self:_back() end
end

-- ── Dibujo ──────────────────────────────────────────────────────────────────
-- El mercader: 1 quieto · 2 parpadea · 3 habla · 4 enseña · 5 contento · 6 apenado
function FlappyShopState:_himFrame()
    if self:_talking() then
        if self.pose == 'happy' or self.pose == 'sad' then return self.pose == 'happy' and 5 or 6 end
        return (math.floor(self.t * 8) % 2 == 0) and 3 or (self.pose == 'show' and 4 or 1)
    end
    if self.poseT > 0 then return self.pose == 'happy' and 5 or (self.pose == 'sad' and 6 or 4) end
    return (self.t % 3.4 < 0.14) and 2 or 1
end

function FlappyShopState:_drawRoom(Ly)
    local x = Ly.cx - ROOM_W * S / 2
    love.graphics.setColor(1, 1, 1, 1)
    if self.view then                                           -- por la ventana, el mapa de la zona
        local vw = self.view:getWidth() * MAP_S
        self.viewQ = self.viewQ or love.graphics.newQuad(math.floor((self.view:getWidth() - 50) / 2), 62, 50, 50, self.view:getDimensions())
        love.graphics.draw(self.view, self.viewQ, Ly.cx + HIM_DX - 100, 101, 0, MAP_S, MAP_S)
    end
    -- (pantallas más anchas que el cuarto: sus bordes, repetidos)
    if x > 0 then
        for _, d in ipairs({ -ROOM_W * S, ROOM_W * S }) do
            love.graphics.draw(art.room, x + d, 0, 0, S, S); love.graphics.draw(art.counter, x + d, COUNTER_Y, 0, S, S)
        end
    end
    love.graphics.draw(art.room, x, 0, 0, S, S)
    -- él, detrás del mostrador (bota un poco al hablar)
    local bob = (self:_talking() and math.floor(self.t * 8) % 2 == 0) and -S or 0
    if self:_himFrame() == 5 then bob = (math.floor(self.t * 6) % 2 == 0) and -S or 0 end
    love.graphics.draw(art['merchant-Sheet'], himQ[self:_himFrame()], Ly.cx + HIM_DX - HIM_W / 2, HIM_Y + bob, 0, S, S)
    love.graphics.draw(art.counter, x, COUNTER_Y, 0, S, S)
    love.graphics.draw(art.sack, Ly.cx + HIM_DX - 118, 400, 0, S, S)
end

function FlappyShopState:_drawBubble()
    local sp = self.speech
    if not sp or self.t < START_T then return end
    if sp.lang ~= L.current() or sp.w ~= WINDOW_W or not sp.box then sp.box, sp.lang, sp.w = self:_bubble(sp.text), L.current(), WINDOW_W end
    local b, a = sp.box, 1
    -- (le sale de la boca: crece desde la punta, a saltos)
    local k = math.min(1, sp.t / POP_T)
    if k < 1 then k = 0.35 + 0.65 * math.floor(k * 3) / 3 end
    local w, h = math.max(64, math.floor(b.w * k / 4) * 4), math.max(64, math.floor(b.h * k / 4) * 4)
    panel(art.bubble, b.x, b.y + b.h - h, w, h, a)
    love.graphics.draw(art.bubble_tail, b.tip.x, b.y + b.h - 4, 0, TAIL_S, TAIL_S)
    if k < 1 then return end
    love.graphics.setFont(FONT_MED)
    love.graphics.setColor(INK[1], INK[2], INK[3], a)
    local left = math.floor(sp.shown)
    local ty = b.y + math.floor((b.h - #b.lines * b.lh + 8) / 2)
    for i, line in ipairs(b.lines) do
        if left <= 0 then break end
        local n = utf8.len(line) or #line
        local shown = left >= n and line or line:sub(1, (utf8.offset(line, left + 1) or #line + 1) - 1)
        love.graphics.print(shown, b.x + BUB_PAD + 4, ty + (i - 1) * b.lh)
        left = left - n
    end
    love.graphics.setColor(1, 1, 1, 1)
end

function FlappyShopState:render()
    loadArt()
    local Ly = self:_layout()
    self:_drawRoom(Ly)
    local t = love.timer.getTime()
    MenuList.header(L('shop.title'), 'yellow', self.anim, 1, 5)
    -- el monedero y el inventario, en el frente del mostrador, bajo él
    local _, oy, ia = self.anim:slide(2, 0, 200, 0, 200)
    local P = Ly.purse
    panel(art.tag, P.x, P.y + oy, P.w, P.h, ia)
    MenuKit.text(FONT_SMALL, L('shop.wallet_label'), P.x + 16, P.y + oy + 16, P.w - 32, 'left', { 0.95, 0.88, 0.74 }, ia)
    MenuKit.text(FONT_MED, L('shop.price', { n = self:_wallet() }), P.x + 16, P.y + oy + 32, P.w - 32, 'left', { 1, 0.86, 0.36 }, ia)
    MenuKit.text(FONT_SMALL, L('shop.bag', { n = FlappyRun.inventoryCount(), m = FlappyRun.MAX_TOTAL }), P.x + 16, P.y + oy + 62, P.w - 32,
                 'left', { 0.95, 0.88, 0.74 }, ia)
    -- los artículos: el icono sobre el tablero y su etiqueta en el frente
    for i, c in ipairs(Ly.cards) do
        local it = self.items[i]
        local _, dy, a = self.anim:slide(3 + i, 0, 240, 0, 240)
        local on, can = i == self.sel, self:_affordable(i)
        local def = Powerups.get(it.id)
        local is = 12 * ICON_S
        local hop = on and ((math.floor(t * 3) % 2 == 0) and -2 * S or -S) or 0
        local mid = c.x + math.floor(c.w / 2)
        local ix, iy = mid - is / 2, ITEM_BOTTOM - is
        love.graphics.setColor(1, 1, 1, a * (on and 1 or 0.55) * (can and 1 or 0.6))     -- (la luz de detrás: la elegida, más)
        love.graphics.draw(art.halo, mid - 15 * S, iy + is / 2 - 11 * S, 0, S, S)
        love.graphics.setColor(1, 1, 1, a)
        love.graphics.draw(art.stand, mid - 12 * S, STAND_Y, 0, S, S)
        local k = can and 1 or 0.62
        love.graphics.setColor(k, k, k, a)
        local n = def and def.icon or 1
        love.graphics.draw(icons, iconQ[n], ix, iy + iconGap[n] * ICON_S + hop, 0, ICON_S, ICON_S)
        local ty = TAG_Y + dy
        panel(art.tag, c.x, ty, c.w, TAG_H, a)
        if on then                                                              -- (la elegida: filo dorado)
            love.graphics.setColor(1, 0.86, 0.36, a)
            love.graphics.rectangle('fill', c.x + 4, ty, c.w - 8, 4); love.graphics.rectangle('fill', c.x + 4, ty + TAG_H - 4, c.w - 8, 4)
            love.graphics.rectangle('fill', c.x, ty + 4, 4, TAG_H - 8); love.graphics.rectangle('fill', c.x + c.w - 4, ty + 4, 4, TAG_H - 8)
        end
        local name = L('powerup.' .. it.id)
        local _, nl = FONT_MED:getWrap(name, c.w - 24)
        MenuKit.text(FONT_MED, name, c.x + 12, ty + (#nl > 1 and 14 or 24), c.w - 24, 'center', can and { 1, 1, 1 } or { 0.66, 0.62, 0.6 }, a)
        MenuKit.text(FONT_MED, L('shop.price', { n = it.price }), c.x + 8, ty + 62, c.w - 16, 'center', can and { 1, 0.86, 0.36 } or { 1, 0.5, 0.42 }, a)
        if it.special then                                                       -- (el de esta tienda: una chapa en el borde de su etiqueta)
            local word = L('shop.special')
            local ww = FONT_SMALL:getWidth(word) + 20
            local wx = mid - math.floor(ww / 2)
            love.graphics.setColor(0.17, 0.1, 0.06, a); love.graphics.rectangle('fill', wx - 4, ty - 14, ww + 8, 24)
            love.graphics.setColor(1, 0.8, 0.3, a); love.graphics.rectangle('fill', wx, ty - 10, ww, 16)
            love.graphics.setFont(FONT_SMALL); love.graphics.setColor(INK[1], INK[2], INK[3], a)
            love.graphics.print(word, wx + 10, ty - 10 + math.floor((16 - FONT_SMALL:getHeight()) / 2) + 1)
        end
        local owned = self:_owned(it.id)
        MenuKit.text(FONT_SMALL, L('shop.owned', { n = owned, m = FlappyRun.MAX_TYPE }), c.x + 8, ty + 98, c.w - 16, 'center',
                     owned >= FlappyRun.MAX_TYPE and { 1, 0.65, 0.5 } or { 0.95, 0.88, 0.74 }, a)
    end
    if self.sel == 0 and not self.confirm then                                  -- (él, elegido: el cursor a su lado)
        MenuKit.marker(Ly.him.x, Ly.him.y, Ly.him.w, Ly.him.h, t, 1)
    end
    self:_drawBubble()
    MenuList.footer(nil, self.anim, self.N, L(self.sel == 0 and 'shop.hint_talk' or 'shop.hint',
        { lr = Input.label('nav_left') .. Input.label('nav_right'), ok = Input.label('confirm'), back = Input.label('back') }))
    CornerButtons.drawBack(self.backHover)
    local it = self.items[self.sel]
    if self.confirm and it then
        MenuKit.optionsWindow(L('powerup.' .. it.id), { L('shop.buy'), L('shop.cancel') }, { 'green', 'grey' }, self.confirm.sel, 1,
                              { note = L('shop.confirm', { n = it.price, w = self:_wallet() }) })
    end
end

-- ── Ratón y táctil ──────────────────────────────────────────────────────────
local CONFIRM_O = { note = true }        -- (la ventana lleva nota: la misma geometría que al dibujarla)

function FlappyShopState:_cardAt(x, y)
    for i, c in ipairs(self:_layout().cards) do
        if x >= c.x and x <= c.x + c.w and y >= c.y and y <= c.y + c.h then return i end
    end
end

function FlappyShopState:mousemoved(x, y)
    if self.confirm then
        local i = MenuKit.optionAt(2, x, y, CONFIRM_O)
        if i and i ~= self.confirm.sel then self.confirm.sel = i; Sound.play('select') end
        return
    end
    self.backHover = CornerButtons.hitBack(x, y)
end

function FlappyShopState:touchpressed(id, x, y)
    if self.anim:busy() then return end
    if self.confirm then
        local i = MenuKit.optionAt(2, x, y, CONFIRM_O)
        if i then return self:_choose(i) end
        local P = MenuKit.optionsLayout(2, CONFIRM_O)
        if x < P.x or x > P.x + P.w or y < P.y or y > P.y + P.h then self:_choose(2) end     -- (fuera de la ventana: cancelar)
        return
    end
    if CornerButtons.hitBack(x, y) then return self:_back() end
    local h = self:_layout().him
    if x >= h.x and x <= h.x + h.w and y >= h.y and y <= h.y + h.h then
        self.sel = 0
        return self:_talk()
    end
    local k = self:_cardAt(x, y)
    if not k then return end
    if k == self.sel then return self:_try() end
    self:_pick(k)
end

return FlappyShopState
