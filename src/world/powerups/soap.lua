-- Power-up soap (src/world/powerups/Powerups.lua): JABÓN: durante 20 s lo que AGARRA suelta al primer aleteo: el fondo (lodo, arenas
-- movedizas, nieve honda), la resina, la nieve encima y las plastas de barro. Las burbujas de gas no: llevan, no agarran.
-- Su efecto: PlayerAdventure:lathered (src/player/PlayerPowerups.lua); lo preguntan FlightMud, resin y PlayerFlight.
return { id = 'soap', modes = { 'flappy' }, duration = 20 }
