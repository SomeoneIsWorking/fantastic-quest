-- How a story moves the hero through the shipping App: script $0531's slow words can be hurried, the Dark Lord stays on his heels through
-- the rooms script $0535 scrolls, script $02C4 lets him down Glaive's wall, and script $0536 drops him down one long fall. Nowhere on
-- the way does he, or the camera that follows him, jump.
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local Pursuit = require("love.app.pursuit")
local RoomFlow = require("love.app.room_flow")
local RoomLoad = require("love.app.room_load")
local Scripts = require("love.assets.room_scripts")

local Selftest = {}

local DARK_LORD = 0x42
-- Two pixels a tick at the most, as under $88 SetFastMovement.
local STRIDE = 2 / 16 + 1e-6

local function step(app) app:update(App.FIXED_STEP_SECONDS) end

local function arrive(filesystem, rom, map, room_x, room_z, tile_x, tile_y)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    assert(RoomLoad.place(app, { map = map, room_x = room_x, room_y = room_z, tile_x = tile_x, tile_y = tile_y }).ok)
    Activation.finish_story(app)
    return app
end

local function begin(app, script, trigger)
    local story = assert(Scripts.story_for_index(app.rom_bytes, script))
    local started = RoomFlow.start_story(app, app.room_session.current, story, trigger)
    assert(started.ok, started.error)
end

-- A tick of the chase under a script that still runs.
local function give_chase(app)
    app.pursuit.idle = 0
    app.pursuit:tick(app)
end

local function shown(app)
    local position = app.simulation.position
    return app.world:stage_at(position):lift(position)
end

-- The ticks until the story comes to its second place, with A pressed every `every` ticks or never.
local function words(filesystem, rom, every)
    local app = Activation.new_session(filesystem, rom)
    Activation.finish_story(app)
    begin(app, 0x0531)
    for tick = 1, 3000 do
        if every and tick % every == 0 then app.input:keypressed("z") else app.input:keyreleased("z") end
        step(app)
        if app.room_session.location.map == 0x0F then return tick end
    end
    error("the opening's words never end")
end

local function assert_words(filesystem, rom)
    local slow, held, pressed = words(filesystem, rom), words(filesystem, rom, 1), words(filesystem, rom, 12)
    assert(slow > 350, "nobody pressed, and the opening's words did not take their time: " .. slow)
    assert(held > slow - 100, "a button held all along skips the opening's words")
    assert(pressed < 170, "the opening's words cannot be hurried: " .. pressed)
    return slow, pressed
end

local function assert_chase(filesystem, rom)
    local app = arrive(filesystem, rom, 0x01, 2, 6, 18, 12)
    local hero = app.simulation.position
    local created = app.room_npc_lifecycle:add_source_actor(app.room_session.npcs, { kind = "source_npc", actor_id = DARK_LORD,
        position = { x = hero.x - 3, y = hero.y, z = hero.z }, direction = "east", direction_index = 0, initial_direction = 1 })
    assert(created.ok, created.error)
    assert(app.npc_runtime:attach_actor(created.entry).ok)
    -- The script from its first scroll on is what script $0535 does after the two of them have spoken.
    local events = require("love.app.room_story_bootstrap").start(app, app.room_session.current,
        assert(Scripts.story_for_index(app.rom_bytes, 0x0535)), { east = 0, west = 1, north = 2, south = 3 }).events
    local rooms = 0
    for _, scroll in ipairs({ { "scroll_right", "right", 56 }, { "scroll_down", "down", 40 }, { "scroll_left" } }) do
        assert(events:execute({ op = scroll[1] }).ok)
        local from, ticks = app.room_session.location.room, 0
        repeat
            local last, chaser = shown(app), app.pursuit and app.pursuit.figure.position
            local done = events:tick_host()
            assert(done.ok, done.error)
            if app.pursuit then give_chase(app) end
            local now, chased = shown(app), app.pursuit and app.pursuit.figure.position
            assert(math.abs(now.x - last.x) + math.abs(now.z - last.z) <= STRIDE, scroll[1] .. ": the hero jumps from room to room")
            assert(chased and chased.x and app.pursuit.figure.pose, scroll[1] .. ": nobody chases the hero")
            assert(not chaser or math.abs(chased.x - chaser.x) + math.abs(chased.z - chaser.z) <= STRIDE, scroll[1] .. ": the Dark Lord jumps")
            ticks = ticks + 1
        until done.complete or ticks > 64
        local room = app.room_session.location.room
        assert(ticks <= 40 and (room.x ~= from.x or room.z ~= from.z), scroll[1] .. " takes too long")
        rooms = rooms + 1
        for _ = 1, scroll[3] or 0 do
            app.simulation:tick({ [scroll[2]] = true })
            give_chase(app)
            assert(app.pursuit:distance() >= Pursuit.GAP - 1e-6, "the Dark Lord runs into the hero")
        end
    end
    for _ = 0, Pursuit.PATIENCE do if app.pursuit then app.pursuit:tick(app) end end
    assert(not app.pursuit, "the chase outlives its story")
    return rooms
end

-- Runs the story and answers how far the hero came down while `there(app)`, which he does without a jump and never upward.
local function falls(app, there)
    local down, last, seen = 0, nil, 0
    for tick = 1, 4000 do
        if not app.room_story_session or not app.room_story_session:is_active() then break end
        if tick % 30 == 0 then app.input:keypressed("z") elseif tick % 30 == 5 then app.input:keyreleased("z") end
        step(app)
        local now = there(app) and shown(app) or nil
        if now and last then
            assert(now.y <= last.y + 1e-6, string.format("the falling hero is thrown back up from %.2f to %.2f", last.y, now.y))
            assert(last.y - now.y <= 2 * STRIDE, string.format("the falling hero jumps from %.2f to %.2f", last.y, now.y))
            down = down + last.y - now.y
        end
        if now then seen = seen + 1 end
        last = now
    end
    app.input:keyreleased("z")
    assert(seen > 0, "the story never drops the hero")
    return down
end

local function assert_falls(filesystem, rom)
    local app = arrive(filesystem, rom, 0x01, 2, 7, 18, 7)
    begin(app, 0x0536)
    local long = falls(app, function() return app.room_session.location.map == 0x0E end)
    assert(math.abs(long - 28) < 1.1, "the great fall is not one long fall but " .. long)
    assert(app.room_session.location.map == 0x00, "the hero does not come to by the water")
    app = arrive(filesystem, rom, 0x01, 3, 5, 8, 8)
    begin(app, 0x02C4)
    local wall = falls(app, function() return app.room_session.location.room.z == 6 end)
    assert(math.abs(wall - 4) < 1e-6, "the hero does not come down the whole of Glaive's wall but " .. wall)
    -- Nobody climbs back up it.
    app.input:keypressed("up")
    for _ = 1, 90 do step(app) end
    app.input:keyreleased("up")
    assert(app.simulation.position.y == 0, "the hero climbs Glaive's wall")
    return long, wall
end

-- In play Escape opens the menu where one saves; under a script it opens the options.
local function assert_escape(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    step(app)
    app:keypressed("escape")
    step(app)
    local menu = app.player_menu
    assert(menu:is_open() and menu:entries()[menu.cursor].operation == "options" and not app.options_menu:is_open(), "Escape in play leads to no saving")
    app:keypressed("escape")
    step(app)
    assert(menu:is_open() and menu.at_tabs, "Escape in the list goes back to the pages")
    app:keypressed("escape")
    step(app)
    assert(not menu:is_open() and not app.options_menu:is_open(), "Escape does not close the menu")
    begin(app, 0x0531)
    app:keypressed("escape")
    assert(app.options_menu:is_open() and not menu:is_open(), "Escape under a script opens no options")
end

function Selftest.run(filesystem, rom)
    assert_escape(filesystem, rom)
    local slow, pressed = assert_words(filesystem, rom)
    local rooms = assert_chase(filesystem, rom)
    local long, wall = assert_falls(filesystem, rom)
    print(string.format("story motion: the opening's words take %d ticks, or %d hurried; the Dark Lord gives chase through %d rooms; the hero "
        .. "falls %.1f down the great fall and %.1f down Glaive's wall without a jump", slow, pressed, rooms, long, wall))
    return true
end

return Selftest
