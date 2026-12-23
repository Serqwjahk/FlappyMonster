-- Power-up full_charge (src/world/powerups/Powerups.lua): CARGA PLENA: llena el ataque especial en el acto (en una pelea de jefe, hasta 3).
-- Las jaulas y los muros agrietados solo cuentan la carga recogida en la etapa. Su efecto: PlayerPowerups (usePowerup, chargeRoom) y
-- PlayerFlight (ownCharge).
return { id = 'full_charge', modes = { 'flappy' } }
