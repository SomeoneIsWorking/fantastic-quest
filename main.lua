local App = require("love.app")
local Input = require("love.input")
local Launcher = require("love.app.launcher")
local Pace = require("love.app.pace")
local RenderCapture = require("love.app.render_capture")
local Moment = require("love.app.moment")
local SessionLifecycle = require("love.app.session_lifecycle")

local app
local engine_smoke = false
local capture = nil
local self_trial = nil
-- Whether the player has left the game on a phone: it stands still until they are back, and the engine has silenced it already.
local away = false

local function has_argument(arguments, wanted)
    if type(arguments) ~= "table" then
        return false
    end
    for _, argument in ipairs(arguments) do
        if argument == wanted then
            return true
        end
    end
    return false
end

local function argument_value(arguments, wanted)
    if type(arguments) ~= "table" then
        return nil
    end
    for index = 1, #arguments - 1 do
        if arguments[index] == wanted then
            return arguments[index + 1]
        end
    end
    return nil
end

function love.load(arguments)
    engine_smoke = has_argument(arguments, "--engine-smoke")
    capture = RenderCapture.from_arguments(arguments)
    -- A maintainer's hand at the keys (tools/live_play.py); the shipped game has no tools folder.
    if has_argument(arguments, "--live") then capture = require("tools.story.live").from_arguments(arguments) end
    if has_argument(arguments, "--film") then capture = require("tools.story.film").from_arguments(arguments) end
    if has_argument(arguments, "--album") then capture = require("tools.story.album").from_arguments(arguments) end
    if has_argument(arguments, "--teaser") then capture = require("tools.story.teaser").from_arguments(arguments) end
    if capture then
        require("love.render.stage_workshop").patient = true
        assert(love._hidden, "scene capture runs only in the fork's --hidden mode")
        app = capture:stage()
        return
    end
    Launcher.bring_saves(love.filesystem)
    app = App.new(nil, arguments)
    if Launcher.pad then app.glass.on_pad, app.glass.pad_type = true, Launcher.pad end
    app:load()
    app.options_menu.update:start(app.settings)
    -- Only a phone ends a game its player has merely left.
    if love.system.getOS() == "Android" then
        app.moment = Moment.of_engine(app)
        require("love.app.report_shelf").share(app.bug_report.FOLDER)
        if app.rom_ready and not app.error_message then
            local _, problem = app.moment:take(function()
                local begun = SessionLifecycle.start_new_game(app)
                return begun.ok, begun.error
            end, function()
                SessionLifecycle.clear(app)
                SessionLifecycle.open_title(app)
            end)
            if problem then print("the moment the player left could not be taken up: " .. problem) end
        end
    end
    Pace.open()
    if has_argument(arguments, "--self-trial") then self_trial = require("love.app.self_trial").new(app) end
    if has_argument(arguments, "--update-trial") then self_trial = require("love.app.self_trial").new(app, "update") end
    if has_argument(arguments, "--probe") then
        local engine_probe = require("love.probe")
        local raw_port = argument_value(arguments, "--probe-port")
        local requested_port = raw_port == nil and 0 or tonumber(raw_port)
        assert(requested_port, "probe port must be an integer between 0 and 65535")
        assert(requested_port >= 0 and requested_port <= 65535,
            "probe port must be between 0 and 65535")
        assert(engine_probe.start(requested_port), "could not start the LÖVE probe server")
        local ProbeController = require("love.app.probe")
        local probe_controller = ProbeController.new(engine_probe)
        app:attach_control(probe_controller)
        probe_controller:publish(app)
    end
end

function love.update(delta_seconds)
    -- A captured scene is held at the tick its route stopped on.
    if capture then
        if capture.update then capture:update() end
        -- A sheet of several scenes goes on to its next one.
        app = capture.next_app or app
        return
    end
    if away then return end
    Pace.count(delta_seconds, app:resting())
    app:update(delta_seconds)
    if app.moment then app.moment:played() end
    if self_trial then self_trial:update() end
    if engine_smoke and love._headless then
        if app.rom_bytes then require("love.game.engine_chip_selftest").run(app.rom_bytes) end
        love.event.quit((app.error_message or (app.rom_path and not app.rom_ready)) and 1 or 0)
    end
end

function love.draw()
    app:draw()
    if not capture then Pace.hold() app.options_menu.update:drawn() end
    if capture then
        capture:after_draw()
    elseif engine_smoke then
        love.event.quit((app.error_message or (app.rom_path and not app.rom_ready)) and 1 or 0)
    end
end

function love.keypressed(key)
    -- Android's own way back.
    if key == "appback" then key = "escape" elseif not app.bug_report:on_glass() then app.glass:rest() end
    app.glass.on_pad = false
    app:keypressed(key)
end

function love.keyreleased(key)
    app.input:keyreleased(key == "appback" and "escape" or key)
end

-- A controller plays by the keys its buttons stand for (love/input.lua).
function love.gamepadpressed(joystick, button)
    app.glass:rest()
    app.glass:at_pad(joystick)
    app:keypressed(Input.pad_key(button))
end

function love.gamepadreleased(_, button)
    app.input:keyreleased(Input.pad_key(button))
end

function love.gamepadaxis(joystick, axis, value)
    if math.abs(value) > 0.5 then app.glass:at_pad(joystick) end
    app.input:stick(axis, value)
end

function love.touchpressed(id, x, y) app.glass:pressed(id, x, y) end
function love.touchmoved(id, x, y) app.glass:moved(id, x, y) end
function love.touchreleased(id) app.glass:released(id) end

-- The first screen has one thing to click, and the form of a bug report its lines; the game itself has none.
function love.mousepressed(x, y, _, is_touch)
    if is_touch then return end
    if not app.rom_ready then app.rom_setup:open_picker() else app.bug_report:touch(x, y) end
end

function love.textinput(text)
    app:textinput(text)
end

function love.focus(here)
    if not app or love.system.getOS() ~= "Android" then return end
    away = not here
    if not app.moment then return end
    if here then app.moment:forget() return end
    app.glass:let_go()
    local kept, problem = app.moment:keep()
    if problem then print("the moment could not be kept: " .. problem) end
    return kept
end

function love.filedropped(file)
    app:filedropped(file)
end

function love.quit()
    if app then app:release() end
end
