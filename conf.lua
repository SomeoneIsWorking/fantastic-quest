local Launcher = require("love.app.launcher")

function love.conf(t)
    Launcher.hear(love.system, love.filesystem)
    -- The folder of the saves keeps the name it had before the game was called Fantastic Quest.
    t.identity = Launcher.IDENTITY
    t.version = "12.0"
    t.window.title = "Fantastic Quest"
    t.window.icon = "packaging/icons/icon-256.png"
    t.window.width = 1280
    t.window.height = 720
    t.window.vsync = 1
    t.window.depth = true
    -- On a phone the frame is counted in its own pixels, so that FFA's stay square.
    local phone = love._os == "Android" or love._os == "iOS"
    -- A window that can change its size lets a phone stand it upright; one that cannot stays as wide as it is made.
    t.window.resizable = not phone
    t.highdpi, t.window.usedpiscale, t.window.fullscreen = phone, not phone, phone or Launcher.fills_screen
    -- A hidden run is a maintainer or test run and stays silent.
    t.modules.audio = not love._hidden
end
