-- src/fx/RectBatch.lua
-- MUCHOS dibujos pequeños de la MISMA imagen (o rectángulos lisos) en UNA llamada. En consola, sin JIT, lo que cuesta no es la
-- gráfica: es cada llamada a love.graphics.draw desde Lua (~2 500 instrucciones con el atlas de por medio). Apuntarlos en un
-- SpriteBatch cuesta la quinta parte. Sale lo mismo y en el mismo orden (docs/testing/performance.md § The budget).
-- Compensa a partir de unos 15 seguidos: el lote corta el del atlas (una llamada de dibujo más).
--   local B = RectBatch.new(img)      img nil = rectángulos lisos
--   B:begin(); B:color(r, g, b, a); B:rect(x, y, w, h) / B:add(quad, x, y, ...); B:draw()
local RectBatch = {}
RectBatch.__index = RectBatch

local white
function RectBatch.new(img, size)
    if not img then
        if not white then
            local d = love.image.newImageData(1, 1)
            d:setPixel(0, 0, 1, 1, 1, 1)
            white = love.graphics.newImage(d)
            white:setFilter('nearest', 'nearest')
        end
        img = white
    end
    return setmetatable({ batch = love.graphics.newSpriteBatch(img, size or 256, 'stream'), n = 0 }, RectBatch)
end
function RectBatch:begin() self.batch:clear(); self.n = 0 end
function RectBatch:color(r, g, b, a) self.batch:setColor(r, g, b, a or 1) end
function RectBatch:rect(x, y, w, h) self.batch:add(x, y, 0, w, h); self.n = self.n + 1 end
function RectBatch:add(...) self.batch:add(...); self.n = self.n + 1 end
function RectBatch:draw()
    if self.n == 0 then return end
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(self.batch)
end

return RectBatch
