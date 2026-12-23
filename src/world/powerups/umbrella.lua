-- Power-up umbrella (src/world/powerups/Powerups.lua): PARAGUAS: durante 15 s lo que cae de ARRIBA resbala: nieve, troncos, arena,
-- plastas de barro. Una bomba rebota en él y lo cierra. Los pilares, las sierras y lo que viene de lado, no.
-- Su efecto: PlayerAdventure:umbrellaSheds (src/player/PlayerPowerups.lua); lo preguntan base/Dropper, systems/Push, glowbomb y swampspit.
return { id = 'umbrella', modes = { 'flappy' }, duration = 15 }
