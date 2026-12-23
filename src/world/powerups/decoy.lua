-- Power-up decoy (src/world/powerups/Powerups.lua): SEÑUELO: durante 8 s, o hasta que le den, un muñeco de nieve que se parece a ti se
-- queda donde estabas y las máquinas (focos, torretas, jefes) van a por él. Uno a la vez.
-- Su efecto: src/world/systems/Decoy.lua; lo ponen y lo llevan PlayerPowerups.
return { id = 'decoy', modes = { 'flappy' }, duration = 8 }
