-- Power-up racket (src/world/powerups/Powerups.lua): RAQUETA: durante 12 s, cualquier disparo de máquina se devuelve dándole al SUBIR.
-- Caer encima de uno sigue doliendo. A un jefe, un disparo normal devuelto le quita 1, cuando se le puede hacer daño.
-- Su efecto: src/world/systems/Racket.lua; lo preguntan los disparos (swampspit y los que lo extienden, netshot) y base/Dropper.
return { id = 'racket', modes = { 'flappy' }, duration = 12 }
