-- src/world/entities/base/EntityTypes.lua
-- Registro de TIPOS DE ENTIDAD (enemigos, NPCs...). Cada tipo es un archivo en
-- src/world/entities/types/ que devuelve su definición; se listan en
-- src/world/entities/Entities.lua.
--
-- Definición de un tipo:
--   name, label, category (ver EntityTypes.CATEGORIES)
--   description texto corto para el editor (paleta e inspector)
--   defaults    valores por defecto de las propiedades COMUNES para este tipo
--               (p. ej. { speed = 55, points = 10 })
--   props       propiedades EXTRA propias del tipo (mismo formato que Props)
--   editorCommon propiedades comunes que el editor sí enseña en un mecanismo, objeto o trampa (editorSchema)
--   hide        claves de propiedades comunes que no aplican a este tipo,
--               o 'all' (objetos: trampolines, directores... sin ninguna común)
--   variant     { group='trampoline', label='Arriba', groupLabel='Trampolín' }:
--               varias definiciones que son el MISMO objeto en distintas
--               versiones (direcciones...). El editor las muestra como una sola
--               ficha con un selector (y la tecla X las recorre).
--   class       clase (derivada de Entity) con su comportamiento y dibujo
--   editor      { sprite='assets/...png', scale=4, tint={...} } miniatura
--   pickup      coleccionable: { score=25 } / { lives=1 } (se recoge al tocarlo)
--   graded      false: coleccionable que NO cuenta para la nota del nivel (EntityTypes.graded)
--   checkpoint  true: al tocarlo pasa a ser el punto de reaparición del jugador
--   placement   'sub': se coloca en subceldas (como los pinchos); guarda `sub`
--   ceilingOnly true: solo se puede colocar justo debajo de un bloque sólido
--   inBlockOk   true: colocada dentro de un bloque no es un aviso (pez globo, zonas)
--   activatable true: se le pueden CONECTAR bloques ON/OFF (editor: capa
--               Bloques → Conectar). Tiene una propiedad `id` (si el tipo no la
--               declara, se añade sola) y en el juego pregunta
--               level:signal(id) (¿algún bloque conectado en ON?). Opcional
--               onLink(props): al conectarle un bloque en el editor (p. ej. la
--               inundación pasa a moverse con bloques ON/OFF). Ver flood.lua.
--   source      true: es una FUENTE: su casilla puede ser el origen de una conexión, como un Activador ON/OFF, y ella
--               decide si está encendida (Level:setSource; la placa de presión: types/mechanisms/plate.lua)
--   needsLink   (con activatable) true o function(props): sin ningún Activador conectado es un aviso del editor
--               (la Puerta: types/mechanisms/door.lua)
--   flappyOnly  true: solo en niveles Flappy ("flappy": true; docs/design/flappy-prequel.md): el editor no lo ofrece en
--               los demás y Model:validate da un error si un nivel normal lo usa (como los tiles con flappyOnly)
--
-- RASGOS de clase (campos de la clase, no de la definición):
--   reflectable true: un jugador que VUELA (`pa.flight`) SUBIENDO (`pa.vy < 0`) que la toca la DEVUELVE: Interactions
--               llama a `e:onReflect(pa)` (en vez de su `interact` de siempre) si `e:canReflect()` (opcional) lo permite.
--               La bomba luminosa del Redcóptero (types/traps/glowbomb.lua).
--
-- En el nivel, cada colocación es:
--   { type='crabby', col=10, row=2, props={ attach='ceiling', ... } }
-- Solo se guardan las propiedades que difieren del valor por defecto.

local Props = require 'src/world/entities/base/Props'
local IceEncase           -- (solo dibujo: el bloque de hielo de lo congelado)
local StunRing            -- (solo dibujo: el corro de estrellitas de aturdido, por detrás y por delante)

local Edge
local EntityTypes = { byName = {}, list = {}, variants = {} }

-- EL CENTRO DE LO QUE SE VE de una entidad (px desde su x, y): alrededor de él gira la despedida (dead_fling). Se dibuja
-- una vez en un lienzo aparte, tal cual se despide pero sin girar, y se mide la caja de lo que no es transparente; se guarda por tipo, aspecto, lado y
-- boca abajo (lo que cambia el dibujo). Sin lienzos (el servidor no dibuja): su x, y. `draw(self, camX, camY)` = su dibujo.
local PIVOT_PX, pivots, pivotCanvas, measuring = 640, {}, nil, false
function EntityTypes.spinPivot(self, draw)
    local p = self.props or {}
    local key = table.concat({ self.typeName or '?', tostring(p.skin or self.skin or ''), tostring(p.variant or ''),
                               (self.facing or 1) < 0 and 'L' or 'R', self.flipped and 'F' or '' }, '|')
    local c = pivots[key]
    if c then return c[1], c[2] end
    if measuring or not draw or not (love.graphics and love.graphics.newCanvas) then return 0, 0 end    -- (midiendo ya: sin anidar)
    measuring = true
    pivotCanvas = pivotCanvas or love.graphics.newCanvas(PIVOT_PX, PIVOT_PX)
    local h = PIVOT_PX / 2
    local st, dt = self.state, self.deadTimer
    love.graphics.push('all')
    love.graphics.setCanvas(pivotCanvas)
    love.graphics.clear(0, 0, 0, 0)
    love.graphics.origin()
    love.graphics.setScissor()
    self.deadTimer = 0                                         -- (su dibujo de la despedida, aún sin girar)
    local ok = pcall(draw, self, self.x - h, self.y - h)
    self.state, self.deadTimer = st, dt
    love.graphics.pop()
    measuring = false
    local x0, y0, x1, y1
    if ok then
        local img = pivotCanvas:newImageData()
        for y = 0, PIVOT_PX - 1, 2 do
            for x = 0, PIVOT_PX - 1, 2 do
                local _, _, _, a = img:getPixel(x, y)
                if a > 0.1 then
                    if not x0 or x < x0 then x0 = x end
                    if not x1 or x > x1 then x1 = x end
                    if not y0 then y0 = y end
                    y1 = y
                end
            end
        end
        img:release()
    end
    c = x0 and { (x0 + x1) / 2 - h, (y0 + y1) / 2 - h } or { 0, 0 }
    pivots[key] = c
    return c[1], c[2]
end

-- Categorías de la paleta del editor, en este orden (una categoría nueva que
-- no esté aquí sale al final). `description` = ayuda al pasar el ratón.
EntityTypes.CATEGORIES = {
    { id = 'Enemigos',   description = 'Criaturas que se mueven y hacen daño. Casi todas se pueden pisotear.' },
    { id = 'Jefes',      description = 'Colócalos dentro de una zona de jefe.' },
    { id = 'Trampas',    description = 'Peligros del escenario.' },
    { id = 'Mecanismos', description = 'Objetos que cambian el nivel: trampolines, agua...' },
    { id = 'Objetos',    description = 'Coleccionables y puntos de control.' },
    { id = 'Directores', description = 'Invisibles en la partida: controlan a otros objetos.' },
    { id = 'Flappy',     description = 'Solo en niveles Flappy: carga de aleteo, flappies enjaulados.' },
}

-- Orden de los grupos de propiedades COMUNES en el inspector. Los grupos
-- propios de un tipo (p. ej. 'Mortero', 'Inundación') van antes que estos.
EntityTypes.COMMON_GROUPS = { 'Movimiento', 'Comportamiento', 'Combate', 'Caída desde el techo', 'Reaparición', 'Espejo' }

local function opts(...)
    local o = {}
    for _, pair in ipairs({...}) do o[#o+1] = { value = pair[1], label = pair[2] } end
    return o
end

-- Propiedades que toda entidad tiene (y el editor muestra), salvo que el tipo
-- las oculte con `hide`. Los tipos cambian sus valores por defecto con
-- `defaults`. Añadir aquí una propiedad la da a TODAS las entidades.
-- La MENTE DEL ESPEJO (docs/design/mente-del-espejo.md): las rarezas de los enemigos y trampas (OddMinds) y su tamaño
EntityTypes.MIRROR = {
    { key='odd', kind='enum', label='Rareza', group='Espejo', default='none',
      options=opts({'none','Ninguna (las comunes del nivel, si las hay)'}, {'plain','Ninguna, ni las comunes'},
                   {'rewind','Disco rayado: repite y salta atrás'},
                   {'watch','No lo mires: se para si lo miras'}, {'stutter','Fotogramas perdidos: se mueve a saltos'},
                   {'backwards','Anda hacia atrás: mira al otro lado'},
                   {'wrongmem','Recuerdo equivocado: a ratos parece otro enemigo'}),
      help='La Mente del Espejo: cómo actúa "raro". Disco rayado: cada pocos segundos vuelve, con un chasquido, adonde '
        .. 'estaba. No lo mires: solo se mueve cuando el jugador le da la espalda. Fotogramas perdidos: se queda clavado '
        .. 'un instante y recupera de golpe. Anda hacia atrás: va hacia un lado mirando al otro. Recuerdo equivocado: '
        .. 'un instante, se ve como otro enemigo del nivel. En un nivel de la Mente del Espejo casi todos los enemigos y '
        .. 'trampas ya tienen fotogramas perdidos y recuerdo equivocado sin ponerlo; "Ninguna, ni las comunes" lo quita.' },
    { key='scale', kind='number', label='Tamaño (×)', group='Espejo', default=1, min=0.5, max=2.5, step=0.1,
      help='Un recuerdo del tamaño equivocado: el dibujo y la caja de golpes crecen o encogen juntos' },
}
-- y el de los coleccionables: un RECUERDO FALSO se deshace en estática al tocarlo (no da nada)
EntityTypes.MIRROR_FAKE = { key='fake', kind='bool', label='Recuerdo falso', group='Espejo', default=false,
    help='Al tocarlo se deshace en estática y no da nada (la Mente del Espejo)' }

-- SIEMPRE DESPIERTO (2026-12-18, el usuario: «que ciertos objetos importantes permanezcan activos independientemente de
-- la distancia»): lo colocado duerme hasta que un jugador se acerca (Sim.stepEntities); con esto, nunca. Lo conectado a
-- un Activador ya lo está solo (Entity:alwaysAwake)
EntityTypes.AWAKE = { key='awake', kind='bool', label='Siempre despierto', group='Nivel', default=false,
    help='Funciona desde el principio del nivel esté donde esté el jugador (si no, espera dormido a que se acerque). '
      .. 'Lo conectado a un Activador ON/OFF ya lo está siempre' }

EntityTypes.COMMON = {
    { key='movement', kind='enum', label='Movimiento', group='Movimiento', default='walk',
      options=opts({'walk','Camina'}, {'fly','Vuela'}, {'static','Quieto'}) },
    { key='attach', kind='enum', label='Superficie', group='Movimiento', default='floor',
      options=opts({'floor','Suelo'}, {'ceiling','Techo (boca abajo)'}),
      showIf=function(p) return p.movement == 'walk' end },
    { key='speed', kind='number', label='Velocidad (px/s)', group='Movimiento', default=50,
      min=0, max=600, step=5, help='El jugador anda a 240 px/s',
      showIf=function(p) return p.movement ~= 'static' end },
    { key='startDir', kind='enum', label='Dirección inicial', group='Movimiento', default='right',
      options=opts({'right','Derecha'}, {'left','Izquierda'}) },
    { key='patrol', kind='patrol', label='Ruta con límites', group='Movimiento',
      help='Columnas entre las que se mueve. Desactívalo para que no tenga límites.',
      default=function(d) return { left = (d.col or 1) - 3, right = (d.col or 1) + 3 } end,
      showIf=function(p) return p.movement ~= 'static' and not (p.movement == 'fly' and p.flyMode == 'free') end },
    { key='turnAtEdges', kind='bool', label='Gira en los bordes', group='Movimiento', default=true,
      help='Da la vuelta antes de caer por un borde',
      showIf=function(p) return p.movement == 'walk' end },
    { key='flyMode', kind='enum', label='Vuelo', group='Movimiento', default='route',
      options=opts({'route','Ruta (va y viene)'}, {'free','Libre'}),
      help='Libre: recorre toda su zona por donde quepa (rodea plataformas, sale de huecos y esquinas) y se '
        .. 'acerca a los jugadores; no usa la ruta',
      showIf=function(p) return p.movement == 'fly' end },
    { key='flyRange', kind='int', label='Vuelo libre: radio (casillas)', group='Movimiento', default=6,
      min=2, max=40, step=1, help='Hasta dónde se aleja de su sitio en cada dirección',
      showIf=function(p) return p.movement == 'fly' and p.flyMode == 'free' end },
    { key='bobAmp', kind='number', label='Oscilación vertical (px)', group='Movimiento', default=16,
      min=0, max=200, step=2, help='Cuánto sube y baja al volar',
      showIf=function(p) return p.movement == 'fly' and p.flyMode ~= 'free' end },
    { key='pauses', kind='bool', label='Hace pausas', group='Comportamiento', default=true,
      help='De vez en cuando se para un momento' },
    -- (0.5.190, el usuario: «casi todos los enemigos matan al tocarlos; eso está muy OP incluso para Xtra extremo» → por
    -- defecto quitan 1; lo que un nivel puso a mano — «Mata», «Nada» — se queda)
    { key='onTouch', kind='enum', label='Al tocarlo', group='Combate', default='hurt',
      options=opts({'kill','Mata'}, {'hurt','Quita 1 de vida'}, {'none','Nada (neutral)'}) },
    { key='stompable', kind='bool', label='Se puede pisotear', group='Combate', default=true },
    { key='points', kind='int', label='Puntos al pisotearlo', group='Combate', default=10,
      min=0, max=9999, step=5, showIf=function(p) return p.stompable end },
    { key='dropOnSight', kind='bool', label='Cae al ver a un jugador', group='Caída desde el techo', default=false,
      help='Desde el techo: al ver a un jugador debajo tiembla y cae (luego sigue en el suelo)',
      showIf=function(p) return p.movement == 'walk' and p.attach == 'ceiling' end },
    { key='detectRange', kind='int', label='Alcance (casillas)', group='Caída desde el techo', default=6,
      min=1, max=30, step=1, help='Hasta cuántas casillas por debajo ve a los jugadores',
      showIf=function(p) return p.dropOnSight and p.movement == 'walk' and p.attach == 'ceiling' end },
    { key='respawn', kind='number', label='Reaparece tras (s)', group='Reaparición', default=0,
      min=0, max=120, step=1, help='0 = no reaparece. Si muere, vuelve a su sitio pasado ese tiempo' },
}

-- Orden de una categoría en la paleta (las desconocidas al final)
function EntityTypes.categoryOrder(id)
    for i, c in ipairs(EntityTypes.CATEGORIES) do if c.id == id then return i, c end end
    return #EntityTypes.CATEGORIES + 1, nil
end

-- Lo que el EDITOR enseña de un tipo. Las propiedades comunes (moverse, hacer daño, pisotearse…) son de los ENEMIGOS: un
-- mecanismo, un objeto o una trampa que no dice nada (`hide`) no las usa, y enseñarlas confundía (el usuario,
-- 2026-12-24: «todas las entidades tienen las mismas configuraciones de entidad genérica… cuando el objeto no puede
-- hacer nada de eso»). Solo cambia lo que se VE: el esquema y los niveles guardados siguen iguales. Un tipo de esas
-- categorías que sí use alguna la nombra en `editorCommon = { 'speed', … }`.
local NO_COMMON = { Mecanismos = true, Objetos = true, Trampas = true, Directores = true }
function EntityTypes.editorSchema(t)
    if t._editorSchema then return t._editorSchema end
    local show = {}
    for _, k in ipairs(t.editorCommon or {}) do show[k] = true end
    local out = {}
    for _, p in ipairs(t.schema) do
        if not (p.common and t.hide == nil and NO_COMMON[t.category] and not show[p.key]) then out[#out + 1] = p end
    end
    t._editorSchema = out
    return out
end

-- Variantes hermanas de un tipo (lista de nombres) o nil
function EntityTypes.variantsOf(name)
    local t = EntityTypes.byName[name]
    return t and t.variant and EntityTypes.variants[t.variant.group] or nil
end

-- Categorías que llevan el borde de contraste si el tipo no dice nada (src/fx/Edge.lua): lo que es un personaje
EntityTypes.EDGE_DEFAULT = { Enemigos = true, Jefes = true, Objetos = true }
local autoEdge = setmetatable({}, { __mode = 'k' })     -- (clases a las que se les puso el de su categoría)

function EntityTypes.register(def)
    assert(type(def) == 'table' and type(def.name) == 'string', "entidad sin nombre")
    assert(not EntityTypes.byName[def.name], "entidad duplicada: " .. def.name)
    assert(def.class, "entidad " .. def.name .. " sin class")
    local t = {}
    for k, v in pairs(def) do t[k] = v end
    t.label    = t.label or t.name
    t.category = t.category or 'Enemigos'
    -- EL BORDE de contraste (src/fx/Edge.lua): por categoría (EDGE_DEFAULT); un tipo lo cambia con `edge = true / false`
    -- (en su definición o en su clase). `edgeOwn` = lo que dijo el tipo (nil: el de su categoría)
    local cls0 = t.class
    local own = t.edge
    if own == nil and not autoEdge[cls0] then own = rawget(cls0, 'edge') end
    t.edgeOwn = own
    if own == nil then own = EntityTypes.EDGE_DEFAULT[t.category] == true; autoEdge[cls0] = true end
    rawset(cls0, 'edge', own)
    if rawget(cls0, 'edgeThin') == nil then rawset(cls0, 'edgeThin', true) end      -- (modo simple: 1 px, no el del jugador)
    -- LEJOS DE LA PANTALLA no se dibuja (SceneLayers): enemigos y objetos, que se dibujan alrededor de su sitio, y las trampas y
    -- mecanismos que lo dicen (`near = true`: todo lo suyo a menos de SceneLayers.FAR de su x, y). Los demás no (cables,
    -- inundaciones, rayos… llegan lejos). `drawsFar = true`: siempre se dibuja. Lo vigila `run.sh perf SCENES=lejos`
    rawset(cls0, 'cullDraw', (t.near or t.category == 'Enemigos' or t.category == 'Objetos') and not t.boss and not t.drawsFar)
    -- Sonidos suyos que además son RUIDO (lo oyen los Crabbies lúgubres): `noises = { sonido = casillas }`
    if t.noises then require('src/world/systems/Noise').register(t.noises) end

    -- Esquema final: comunes (con defaults del tipo) + propios
    local hide = {}
    if t.hide == 'all' then
        for _, p in ipairs(EntityTypes.COMMON) do hide[p.key] = true end
    else
        for _, k in ipairs(t.hide or {}) do hide[k] = true end
    end
    t.schema = {}
    for _, p in ipairs(EntityTypes.COMMON) do
        if not hide[p.key] then
            local c = {}
            for k, v in pairs(p) do c[k] = v end
            c.common = true
            if t.defaults and t.defaults[p.key] ~= nil then c.default = t.defaults[p.key] end
            table.insert(t.schema, c)
        end
    end
    for _, p in ipairs(t.props or {}) do table.insert(t.schema, p) end
    -- (la ISLA: aspecto por isla — `isleArt` — o familia de tipos — Isles.FAMILIES —: src/world/level/Isles.lua)
    local isleP = require('src/world/level/Isles').schemaFor(t)
    if isleP then table.insert(t.schema, isleP) end
    -- (la MENTE DEL ESPEJO — docs/design/mente-del-espejo.md, src/world/systems/OddMinds.lua —: rarezas que cualquier
    --  enemigo o trampa puede llevar, y el recuerdo falso de los coleccionables; el resto de tipos no las tienen)
    if (t.category == 'Enemigos' or t.category == 'Trampas') and not t.boss then
        for _, p in ipairs(EntityTypes.MIRROR) do
            -- (`noScale`: lo que dibuja partes LEJOS de su caja — el fuego del mortero, la cola del escorpión — no ofrece
            --  tamaño: escalado alrededor de su centro, esas partes saldrían disparadas; mechanics espejo_escala lo busca)
            if not (p.key == 'scale' and t.noScale) then table.insert(t.schema, p) end
        end
    end
    if t.pickup then table.insert(t.schema, EntityTypes.MIRROR_FAKE) end
    -- (SIEMPRE DESPIERTO, todos los tipos que duermen: lo importante de un nivel no espera a que llegue el jugador)
    if not (t.awake or t.boss or t.beat or t.category == 'Directores') then table.insert(t.schema, EntityTypes.AWAKE) end
    if t.activatable then
        local has = false
        for _, p in ipairs(t.schema) do if p.key == 'id' then has = true end end
        if not has then
            table.insert(t.schema, { key='id', kind='int', label='Número (id)', group='Conexión', default=1,
                                     min=1, max=99, step=1, help='Los bloques ON/OFF se conectan a este número' })
        end
        -- (2026-12-18, el usuario: un interruptor importante ENSEÑA lo que cambia — src/ui/Showcase.lua —)
        table.insert(t.schema, { key='reveal', kind='bool', label='Mostrar al activarse', group='Conexión', default=false,
            help='Cuando un jugador pulsa su Activador y esto no se ve en pantalla, la cámara va un momento a enseñarlo '
              .. '(la primera vez). Para lo importante: un Activador debería mover una sola cosa o un grupo con un mismo fin' })
    end

    -- Agrupar por `group` para el editor: primero los grupos propios del tipo
    -- (lo que lo define: 'Mortero', 'Inundación'...), luego los comunes en su
    -- orden fijo (las propiedades propias de un grupo común van con él)
    local isCommon = {}
    for i, g in ipairs(EntityTypes.COMMON_GROUPS) do isCommon[g] = i end
    local own, byGroup = {}, {}
    for _, p in ipairs(t.schema) do
        local g = p.group or 'General'
        if not byGroup[g] then
            byGroup[g] = {}
            if not isCommon[g] then own[#own+1] = g end
        end
        table.insert(byGroup[g], p)
    end
    t.schema, t.groups = {}, {}
    local function add(g) if byGroup[g] then t.groups[#t.groups+1] = g; for _, p in ipairs(byGroup[g]) do table.insert(t.schema, p) end end end
    for _, g in ipairs(own) do add(g) end
    for _, g in ipairs(EntityTypes.COMMON_GROUPS) do add(g) end

    -- Variantes (el mismo objeto en varias versiones: direcciones...)
    if t.variant then
        local g = t.variant.group
        EntityTypes.variants[g] = EntityTypes.variants[g] or {}
        table.insert(EntityTypes.variants[g], t.name)
    end

    t.class.def = t

    -- Dibujo común para todos: invisible esperando reaparecer, animación de
    -- aparición con partículas y temblor antes de caer (funciona igual online:
    -- solo depende de state/deadTimer, que viajan en el snapshot).
    local cls = t.class
    -- (rawget: una subclase con su PROPIO render — semilla, bola de nieve, Mega Crabby de hielo — también se envuelve; si
    -- llama al de su base, el borde no se repite: Edge.draw del mismo dueño dentro de sí mismo dibuja sin copias)
    if rawget(cls, 'render') and not rawget(cls, '_wrappedRender') then
        local drawBody = cls.render
        local shifted = function(dx, dy, self, camX, camY) drawBody(self, camX - dx, camY - dy) end
        local draw = function(self, camX, camY)
            if self.state ~= 'frozen' then EntityTypes.drawWings(self, camX, camY) end   -- (detrás del cuerpo)
            -- EL BORDE de contraste (rasgo `edge`, src/fx/Edge.lua): en modo simple, sus copias alrededor; en modo
            -- shader, la escena ya lo dibuja en el lienzo de los personajes
            -- (lo que da luz propia — el Saltarín de cueva con su farol — no: él es la fuente de luz)
            Edge = Edge or require 'src/fx/Edge'
            if self.edge and self.state ~= 'frozen' and not Edge.selfLit(self) then
                Edge.draw(self, self.x, self.y, shifted, self, camX, camY)
            else
                drawBody(self, camX, camY)
            end
        end
        cls._wrappedRender = true
        cls.render = function(self, camX, camY)
            local st = self.state
            if st == 'gone' then return end
            -- (sus PROYECTILES — `renderShots` —: aparte, encima y nunca dentro de un giro del cuerpo; también reventada)
            if self.renderShots then self:renderShots(camX, camY) end
            if st == 'dead_burst' then return end                       -- (reventada: solo quedan los pedazos)
            if st == 'dead_fling' then
                -- Despedida girando (le rompieron el bloque de debajo, una explosión…): alrededor del CENTRO DE LO QUE SE VE
                -- (el usuario, 2026-12-20: giraban alrededor de un punto lejano — los pies, o el hueco entre el cuerpo y
                -- su proyectil —). Ese centro se mide una vez por tipo y aspecto (EntityTypes.spinPivot)
                local t = self.deadTimer or 0
                local ox, oy = EntityTypes.spinPivot(self, draw)
                local sx, sy = math.floor(self.x + ox - camX + 0.5), math.floor(self.y + oy - camY + 0.5)
                love.graphics.push()
                love.graphics.translate(sx, sy)
                love.graphics.rotate((self.facing or 1) * t * 13)
                love.graphics.translate(-sx, -sy)
                draw(self, camX, camY)
                love.graphics.pop()
                love.graphics.setColor(1, 1, 1, 1)
                return
            end
            if st == 'spawning' then
                local k  = math.min(1, (self.deadTimer or 0) / 0.7)
                local sx = self.x - camX
                local sy = self.y - camY
                love.graphics.push()
                love.graphics.translate(sx, sy)
                love.graphics.scale(0.2 + 0.8 * k, 0.2 + 0.8 * k)
                love.graphics.translate(-sx, -sy)
                draw(self, camX, camY)
                love.graphics.pop()
                -- partículas convergiendo
                for i = 0, 11 do
                    local a = i / 12 * math.pi * 2 + k * 4
                    local r = (1 - k) * 60 + 6
                    love.graphics.setColor(1, 1, 1, 1 - k * 0.8)
                    love.graphics.rectangle('fill', math.floor(sx + math.cos(a) * r) - 2,
                                            math.floor(sy + math.sin(a) * r) - 2, 4, 4)
                end
                love.graphics.setColor(1, 1, 1, 1)
                return
            end
            if st == 'stunned' and not self.ownStunLook then
                -- Aturdida: se tambalea con estrellitas girando sobre la cabeza (rasgo `ownStunLook`: el tipo dibuja
                -- su propio aturdimiento — p. ej. El Groove, cuyo render pinta también cosas lejos de él)
                local k  = math.max(0, 1 - (self.deadTimer or 0) / 1.2)
                local sx = self.x - camX
                local sy = self.y - camY
                -- (el corro da la vuelta a la cabeza: las de DETRÁS antes del cuerpo, las de DELANTE después)
                StunRing = StunRing or require 'src/fx/StunRing'
                local hy = self.flipped and (sy + (self.sprH or 40) / 2 + 10) or (sy - (self.sprH or 40) / 2 - 8)
                local function stars(part)
                    for _, p in ipairs(StunRing.points(3, 6, part)) do
                        local x = math.floor(sx + p.x * 18)
                        local y = math.floor(hy + p.y * 5)
                        local s = p.back and 2 or 3
                        love.graphics.setColor(1, 0.9, 0.3, p.back and 0.7 or 1)
                        love.graphics.rectangle('fill', x - s, y - 1, 2 * s, 2)
                        love.graphics.rectangle('fill', x - 1, y - s, 2, 2 * s)
                    end
                end
                local cr, cg, cb, ca = love.graphics.getColor()
                stars('back')
                love.graphics.setColor(cr, cg, cb, ca)
                love.graphics.push()
                love.graphics.translate(sx, sy)
                love.graphics.rotate(math.sin((self.deadTimer or 0) * 18) * 0.18 * k)
                love.graphics.translate(-sx, -sy)
                draw(self, camX, camY)
                love.graphics.pop()
                stars('front')
                love.graphics.setColor(1, 1, 1, 1)
                return
            end
            if st == 'frozen' then
                -- Congelada: el cuerpo quieto, teñido de azul, dentro de un bloque de hielo
                -- (deadTimer = lo que le queda: parpadea al final)
                IceEncase = IceEncase or require 'src/fx/IceEncase'
                IceEncase.tinted(function() draw(self, camX, camY) end)
                local b = self:getOuterBounds()
                IceEncase.draw(b.x - camX, b.y - camY, b.w, b.h, love.timer.getTime(), self.deadTimer)
                return
            end
            if st == 'drop_shake' then
                love.graphics.push()
                love.graphics.translate(math.floor(math.sin((self.deadTimer or 0) * 70) * 3), 0)
                draw(self, camX, camY)
                love.graphics.pop()
                return
            end
            draw(self, camX, camY)
        end
    end
    EntityTypes.byName[t.name] = t
    table.insert(EntityTypes.list, t)
    return t
end

-- ── Alas de los voladores ────────────────────────────────────────────────────
-- Toda entidad con movimiento 'fly' lleva un ala a cada lado, DETRÁS del
-- sprite: assets/images/enemies/wings/wings-Sheet.png (ala IZQUIERDA, 2 cuadros de
-- 9x13 de aleteo, unida al cuerpo por su borde derecho); la derecha es la misma
-- espejada. Se colocan SIMÉTRICAS respecto a lo que se VE: la caja de píxeles
-- visibles del sprite del tipo (editor.sprite, medida una vez), con su lado y su
-- vuelta; sin sprite, la hitbox exterior. Solo dibujo.
local wingStrip
local visCache = {}

-- Caja visible del sprite del tipo, en píxeles de arte: {x0, x1, y0, y1, iw, ih} o false
local function visibleBox(def)
    local path = def and def.editor and def.editor.sprite
    if not path then return false end
    local fw = def.editor.frameW                                   -- (hoja de cuadros: solo el primero)
    if visCache[path] == nil then
        local ok, data = pcall(love.image.newImageData, path)
        if not ok then visCache[path] = false; return false end
        local iw, ih = data:getDimensions()
        if fw then iw = math.min(iw, fw) end
        local x0, x1, y0, y1 = iw, -1, ih, -1
        for y = 0, ih - 1 do
            for x = 0, iw - 1 do
                local _, _, _, a = data:getPixel(x, y)
                if a > 0 then
                    if x < x0 then x0 = x end
                    if x > x1 then x1 = x end
                    if y < y0 then y0 = y end
                    if y > y1 then y1 = y end
                end
            end
        end
        visCache[path] = (x1 >= 0) and { x0 = x0, x1 = x1, y0 = y0, y1 = y1, iw = iw, ih = ih } or false
    end
    return visCache[path]
end

function EntityTypes.drawWings(e, camX, camY)
    if not (e.props and e.props.movement == 'fly') or e.state == 'dead' then return end
    if e.noWings then return end                    -- (vuela por sí mismo — el Soplón es una nube —: sin alas)
    wingStrip = wingStrip or require('src/fx/Anim').clip('enemies/wings', 'wings')
    -- Cuerpo visible (centro x, arriba y alto en px de mundo)
    local cxw, top, bw, bh
    local vb = e.sprW and e.sprH and visibleBox(e.def or (e.class and e.class.def))
    if vb then
        local k = e.sprW / vb.iw                                 -- px de mundo por píxel de arte
        local facing = (e.facing or 1) < 0 and -1 or 1
        local mid = ((vb.x0 + vb.x1 + 1) / 2 - vb.iw / 2) * k     -- (dibujado centrado en e.x)
        cxw = e.x + mid * facing
        bw, bh = (vb.x1 - vb.x0 + 1) * k, (vb.y1 - vb.y0 + 1) * (e.sprH / vb.ih)
        -- (dibujado apoyado abajo: los pies en e.y + sprH/2)
        top = e.y + e.sprH / 2 - (vb.ih - vb.y0) * (e.sprH / vb.ih)
        if e.flipped then top = 2 * e.y - (top + bh) end
    else
        bw, bh = e.outerW or e.sprW or 40, e.outerH or e.sprH or 40
        cxw, top = e.x, e.y - bh / 2
    end
    local s = math.max(1, math.floor(bh * 0.7 / wingStrip.h + 0.5))    -- escala entera (pixel art)
    local half = wingStrip.w * s / 2
    -- Raíz del ala: un poco dentro del cuerpo (queda tapada), en su mitad alta
    local rootX = math.floor(bw * 0.42)
    local cy = math.floor(top + bh * (e.flipped and 0.68 or 0.32) - camY)
    local cx = math.floor(cxw - camX)
    -- Aleteo (desfasado por entidad para que no vayan todas a la vez)
    local wt = love.timer.getTime() + (e.home and e.home.x or 0) * 0.013      -- (animación `wings`, a su ritmo)
    local sy = e.flipped and -s or s
    love.graphics.setColor(1, 1, 1, 1)
    wingStrip:play(wt, cx - rootX - half, cy, 0, s, sy)      -- izquierda
    wingStrip:play(wt, cx + rootX + half, cy, 0, -s, sy)     -- derecha (espejada)
end

function EntityTypes.get(name)
    return EntityTypes.byName[name]
end

-- ¿Cogerlo cuenta para la nota del nivel? (lo coleccionable, salvo lo que diga `graded = false`: las motas de magia)
function EntityTypes.graded(name)
    local def = EntityTypes.byName[name]
    return def ~= nil and def.pickup ~= nil and def.graded ~= false
end

-- Quita un tipo del registro (solo herramientas: el editor de enemigos vuelve a registrar el que está editando)
function EntityTypes.unregister(name)
    if not EntityTypes.byName[name] then return end
    EntityTypes.byName[name] = nil
    for i = #EntityTypes.list, 1, -1 do
        if EntityTypes.list[i].name == name then table.remove(EntityTypes.list, i) end
    end
end

-- Convierte una colocación del nivel (formato nuevo o antiguo) en
-- { type, col, row, props = <valores resueltos> }. nil si el tipo no existe.
function EntityTypes.normalize(data)
    local t = EntityTypes.byName[data.type]
    if not t then return nil end
    local raw = {}
    for k, v in pairs(data.props or {}) do raw[k] = v end
    -- Formato antiguo: leftBound/rightBound/flipped en la raíz
    if raw.patrol == nil and data.leftBound and data.rightBound then
        raw.patrol = { left = data.leftBound, right = data.rightBound }
    end
    if raw.attach == nil and data.flipped then raw.attach = 'ceiling' end
    local base = { type = data.type, col = math.floor(tonumber(data.col) or 1),
                   row = math.floor(tonumber(data.row) or 1) }
    if t.placement == 'sub' then
        local sub = math.floor(tonumber(data.sub) or 1)
        base.sub = (sub >= 1 and sub <= 4) and sub or 1
    end
    base.props = Props.resolve(t.schema, raw, base)
    return base
end

-- Forma compacta para guardar: solo props distintas del default.
function EntityTypes.serialize(e)
    local t = EntityTypes.byName[e.type]
    local out = { type = e.type, col = e.col, row = e.row, sub = e.sub }
    out.props = t and Props.diff(t.schema, e.props, e) or nil
    return out
end

return EntityTypes
