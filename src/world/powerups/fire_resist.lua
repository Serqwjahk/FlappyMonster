-- Power-up fire_resist (src/world/powerups/Powerups.lua): RESISTENCIA AL FUEGO: ni la lava ni el fuego (DamageSource.isFire)
-- hacen daño durante 20 s. Se coge en los niveles (`pickup = true`: items/powerup.lua; Aventura, también online).
-- Su efecto: src/player/PlayerAdventure.lua (fireResist, fireProof, lavaBurn).
return { id = 'fire_resist', modes = { 'adventure' }, duration = 20, pickup = true }
