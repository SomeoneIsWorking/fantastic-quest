-- A companion through every open way between the rooms of a house, in the shipping App: whatever way it wanders for the first seconds
-- after the hero went through, at once or after a wait, it is in the hero's room and in the picture (issue 0291), and a song both rooms name plays on (issue 0290).
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local Diorama = require("love.render.diorama")
local Follower = require("love.app.follower")
local Playfield = require("love.game.playfield")
local RoomLoad = require("love.app.room_load")
local StoryOperations = require("love.app.story_operations")
local VisualEffects = require("love.game.room_story_visual_effects")
local Walkability = require("love.world.walkability")

local Selftest = {}

local THE_GIRL, KETTS_MANSION = 1, 0x02
local WAITS = { 200, 0 }
local WATCHED = 240
local WAYS = { { x = 1, z = 0, key = "right" }, { x = -1, z = 0, key = "left" }, { x = 0, z = 1, key = "down" }, { x = 0, z = -1, key = "up" } }

local songs_kept = 0

local function step(app, count)
    for _ = 1, count do app:update(App.FIXED_STEP_SECONDS) end
end

local function in_room(app, room)
    local active = app.room_session.active_room
    return active.x == room.x and active.z == room.z
end

-- A cell before an opening to the next room, or nil where a wall or a shut door is all along.
local function before_opening(app, room, way)
    local surface, obstruction = app.simulation:surface()
    for along = 0.5, 7.5, 0.5 do
        local x = way.x == 1 and room.x * 10 + 10 - 1 / 16 or way.x == -1 and room.x * 10 or room.x * 10 + along
        local z = way.z == 1 and room.z * 8 + 8 - 1 / 16 or way.z == -1 and room.z * 8 or room.z * 8 + along
        local floor = surface:floor_at({ x = x, z = z })
        local before = { x = x - way.x, z = z - way.z }
        before.y = surface:floor_at(before)
        if floor and before.y and Walkability.floor_for_step(surface, obstruction, { x = x, y = floor, z = z },
            { x = x + way.x / 16, z = z + way.z / 16 }) then return before end
    end
    return nil
end

local function assert_stays(app, room, name)
    for tick = 1, WATCHED do
        local companion = assert(Follower.current(app), name .. ": the companion is gone")
        local stands = Playfield.room_of(app.world, companion.position)
        assert(stands and stands.x == room.x and stands.z == room.z, name .. ": the companion walks back out, tick " .. tick)
        assert(Diorama.jump_anchors(app.world, companion, app.world:stage_at(app.simulation.position), app.room_art_runtime:current()),
            name .. ": the companion is not in the picture, tick " .. tick)
        step(app, 1)
    end
end

local function cross(app, map, room, way, seed)
    local next_room = { x = room.x + way.x, z = room.z + way.z }
    local world = app.world_maps:entry(map).world
    local floor = world:has_room(map, next_room) and Activation.floor_in(world, room.x, room.z)
    if not floor then return false end
    app.room_session.random.state0, app.room_session.random.state1 = seed * 37, seed * 91
    assert(RoomLoad.place(app, { map = map, room_x = room.x, room_y = room.z,
        tile_x = math.floor((floor.x - room.x * 10) * 2), tile_y = math.floor((floor.z - room.z * 8) * 2) }).ok)
    Activation.finish_story(app)
    local before = in_room(app, room) and before_opening(app, room, way)
    if not before then return false end
    app.simulation:place(before)
    Follower.enter_room(app)
    step(app, WAITS[seed])
    app.simulation:place(before)
    local sound = app.audio_session.sound
    local song, starts = sound.engine_song, sound.started_music_requests
    app.input:keypressed(way.key)
    for _ = 1, 60 do
        if in_room(app, next_room) then break end
        step(app, 1)
    end
    app.input:keyreleased(way.key)
    if not in_room(app, next_room) then return false end
    Activation.finish_story(app)
    assert_stays(app, next_room, string.format("map %02X (%d,%d) %s, try %d", map, room.x, room.z, way.key, seed))
    if sound.engine_song == song then songs_kept = songs_kept + 1 assert(sound.started_music_requests == starts, "the song that plays began anew in the next room") end
    return true
end

-- After the stairs from map 0D the girl can stop on the lower edge of the clearing, the line where the next picture begins.
local EDGE = { map = 0x01, x = 74.5, z = 16 }
local function assert_drawn_on_the_edge(app)
    local world = app.world_maps:entry(EDGE.map).world
    local stage = assert(world:stage_at({ x = EDGE.x, y = 0, z = EDGE.z - 1 }))
    for _, height in ipairs({ 0, 8 }) do
        assert(not stage.indoors and Diorama.jump_anchors(world, { position = { x = EDGE.x, y = 0, z = EDGE.z - height / 16 }, jump_height = height }, stage,
            app.room_art_runtime:current()), "who stands on the lower edge of a place outdoors is not in the picture")
    end
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    assert(StoryOperations.new(app, VisualEffects.new(), function() return { ok = true } end)
        :execute({ op = "give_follower", operand = THE_GIRL }).ok)
    local crossed = 0
    for _, record in pairs(app.room_session.scripts_by_map[KETTS_MANSION].rooms) do
        for _, way in ipairs(WAYS) do
            for seed = 1, #WAITS do if cross(app, KETTS_MANSION, record.room, way, seed) then crossed = crossed + 1 end end
        end
    end
    assert(crossed >= 60, "only " .. crossed .. " ways through the house were walked")
    assert(songs_kept >= 60, "no song went on from room to room")
    assert_drawn_on_the_edge(app)
    print("companion: with the hero through " .. crossed .. " ways of a house, and never back out")
    return true
end

return Selftest
