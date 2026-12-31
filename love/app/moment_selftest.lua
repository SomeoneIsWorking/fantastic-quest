-- A game that a phone ended in the background goes on where the player left it: the same place and life, the same scene and words, and
-- played on alike it comes to the same end. One it cannot go back to starts at the title.
local App = require("love.app")
local Moment = require("love.app.moment")
local SessionLifecycle = require("love.app.session_lifecycle")

local Selftest = {}

local function memory()
    local files = {}
    return { files = files, read = function(_, path) return files[path] end, remove = function(_, path) files[path] = nil end,
        write = function(_, path, bytes) files[path] = bytes return true end }
end

-- What the player has before them.
local function seen(app)
    local bag = {}
    for _, item in ipairs(app.player_menu:entries()) do bag[#bag + 1] = item.id .. "x" .. item.amount end
    local at, words = app.simulation.position, app.message_controller:view()
    return table.concat({ app.world_map, at.x, at.y, at.z, app.simulation.facing, app.player_vitals.current_hp, app.audio_session.song or "",
        words.active and words.text or "", app.boss_fight and app.boss_fight.runtime.hp or "", table.concat(bag, ","), #app.targets }, " ")
end

-- Presses keys for so many steps, the same ones each time.
local function play(app, steps)
    local held
    for index = 1, steps do
        if index % 20 == 1 then
            if held then app.input:keyreleased(held) end
            held = ({ "z", "right", "z", "down", "left", "z", "up" })[math.floor(index / 20) % 7 + 1]
            app.input:keypressed(held)
        elseif index % 20 == 15 and held then
            app.input:keyreleased(held)
            held = nil
        end
        app:update(App.FIXED_STEP_SECONDS)
    end
    if held then app.input:keyreleased(held) end
    app.input:settle()
end

function Selftest.run(filesystem, rom)
    local storage = memory()
    local function open(version)
        local app = App.new(filesystem)
        app:load(rom)
        assert(app.rom_ready and not app.error_message, app.error_message)
        -- The engine holds the game it calls.
        package.loaded["love.selftest_engine"] = { update = function() app:update(0) end }
        app.moment = Moment.new(app, version or "1", storage)
        return app
    end
    local function take(app)
        return app.moment:take(function() return SessionLifecycle.start_new_game(app).ok end, function()
            SessionLifecycle.clear(app)
            SessionLifecycle.open_title(app)
        end)
    end
    local app = open()
    app.moment:keep()
    assert(not next(storage.files), "leaving at the title kept a game that had not begun")
    app.input:keypressed("z")
    app:advance_title_screen()
    app.input:keyreleased("z")
    assert(app.inventory:give_item(29).ok)
    -- The hero is left as somebody speaks, in the fight that follows, and later on.
    for _, steps in ipairs({ 400, 100, 900 }) do
        play(app, steps)
        assert(app.moment:keep())
        local kept, before = storage.files[Moment.PATH], seen(app)
        local back = open()
        local taken, problem = take(back)
        assert(taken, problem)
        assert(seen(back) == before, "left at " .. before .. ", came back to " .. seen(back))
        play(back, 300)
        play(app, 300)
        assert(seen(back) == seen(app), "played on to " .. seen(app) .. ", after coming back to " .. seen(back))
        storage.files[Moment.PATH] = kept
    end
    -- After an update, or with half a file, the game starts as ever.
    local whole = storage.files[Moment.PATH]
    for _, case in ipairs({ { "2", whole }, { "1", whole:sub(1, #whole / 2) }, { "1", (whole:gsub("@%d+;", "@999999;")) } }) do
        storage.files[Moment.PATH], storage.files[Moment.TRIES] = case[2], nil
        local other = open(case[1])
        assert(not take(other) and other.title_screen:is_active() and not other.simulation, "a moment that cannot be read kept the title away")
        assert(not storage.files[Moment.PATH], "a moment that cannot be read stayed")
    end
    -- Quitting from the menu ends the game for good, though the phone says afterwards that it was left.
    assert(app.moment:keep())
    app.moment:quit()
    app.moment:keep()
    assert(not storage.files[Moment.PATH], "a game quit from its menu came back")
    package.loaded["love.selftest_engine"] = nil
    return true
end

return Selftest
