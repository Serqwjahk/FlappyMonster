-- Power-up float (src/world/powerups/Powerups.lua): FLOTADOR: durante 20 s, tocar el fondo (lodo, arenas movedizas, nieve honda, mar
-- helado, mar) te hace rebotar hacia arriba en vez de cogerte. El borde vacío de abajo (el Valle, la cantera) no es un fondo.
-- Su efecto: src/world/systems/FlightMud.lua (Mud.catch).
return { id = 'float', modes = { 'flappy' }, duration = 20 }
