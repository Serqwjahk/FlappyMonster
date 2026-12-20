-- LAVA (0.5.315; el usuario: «pseudo sólida, como agua pero súper viscosa, y que se pueda nadar hacia afuera»). Un
-- fluido ESPESO, pero no un `liquid`: lo que busca agua (peces, ahogo, hielo, burbujas, corrientes…) no la ve. Solo el
-- jugador nada en ella (PlayerCollision: Level:lavaInBox → pa.liquid): se hunde despacio y cada salto es una BRAZADA
-- corta que se repite (`swim`: la siguiente, cuando la anterior se ha frenado). Quema mientras se está dentro
-- (PlayerAdventure:lavaBurn). Los enemigos que caen revientan (Entity:inLava).
return {
    name = 'lava', label = 'Lava', contact = 'kill', viscous = true,
    gravityMult = 0.2, jumpMult = 0.53, speedMult = 0.38, drag = 7, gpMult = 0.2,
    swim = -200,                                      -- (vy a partir de la cual se puede dar otra brazada)
    splashIn = 'lavaSplash', splashOut = 'lavaSplashOut',
    color = { 0.94, 0.42, 0.12 },
    debris = { { 0.94, 0.42, 0.12 }, { 1, 0.78, 0.28 }, { 0.78, 0.24, 0.09 } },
}
