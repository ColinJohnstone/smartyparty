function love.conf(t)
  t.identity = "know-it-alps"                    -- the old name, so saves on a computer carry over
  t.window.title = require("name").full
  t.window.width, t.window.height = 1920, 1080   -- full HD; Options has a 720p setting
  t.window.resizable = true
  t.window.msaa = 4
  t.modules.physics = false
  t.modules.video = false
end
