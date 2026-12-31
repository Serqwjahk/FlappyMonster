-- (cada CASE con sus partidas: se pueden lanzar varios a la vez)
function love.conf(t) t.identity = "fm_test_flappy_finale" .. (os.getenv("CASE") or ""):gsub("%W", "_"); t.window.width = 1280; t.window.height = 720; t.window.resizable = true; require('src/core/TestWindow').conf(t) end
