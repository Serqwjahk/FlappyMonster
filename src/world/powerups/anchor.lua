-- Power-up anchor (src/world/powerups/Powerups.lua): ANCLA: durante 15 s el VIENTO no lo mueve, ni para mal ni para bien; lo que
-- aspira o sopla un jefe, la mitad. La arena que cae y las burbujas de gas no son viento.
-- Su efecto: src/world/systems/Push.lua (Push.anchored) y src/player/PlayerFlight.lua (el tirón de los jefes).
return { id = 'anchor', modes = { 'flappy' }, duration = 15 }
