-- The border of a quest area (plan 0287) in the shipping App: every area whose enemies' defeat does something shows its ways out while that waits, under
-- both settings of Enemies; an ordinary area shows none, and it is gone once the last enemy is.
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local QuestBorder = require("love.app.quest_border")
local RoomFlow = require("love.app.room_flow")
local RoomLoad = require("love.app.room_load")
local Scripts = require("love.assets.room_scripts")

local Selftest = {}

local ROOM_WIDTH, ROOM_DEPTH, ROOMS = 10, 8, 15

function Selftest.enter(app, map, room, at)
    local loaded = RoomLoad.place(app, { map = map, room_x = room.x, room_y = room.z,
        tile_x = math.floor((at.x - room.x * ROOM_WIDTH) * 2), tile_y = math.floor((at.z - room.z * ROOM_DEPTH) * 2) })
    if not loaded.ok then return loaded end
    local activated = RoomFlow.activate(app, true)
    if activated.ok then Activation.finish_story(app) end
    return activated
end

-- Opens the door the hero would have come through, which a jump into the area leaves shut. A side without a door has the number 2.
local WALL = 2
function Selftest.open_door(app)
    local doors = app.room_session.doors
    for index, kind in ipairs(doors and doors.bytes or {}) do
        if kind ~= WALL then
            app.room_session:install_room(app.room_session.active_room, 2 ^ (index - 1))
            app.quest_border = nil
            return
        end
    end
end

-- The ways out touch the area's edge or stand before a door in it, and lead back into it.
local function assert_ways(exits, room, where)
    local west, far = room.x * ROOM_WIDTH, room.z * ROOM_DEPTH
    for _, way in ipairs(exits) do
        assert(way.x >= west and way.x <= west + ROOM_WIDTH and way.z >= far and way.z <= far + ROOM_DEPTH, where .. " has a way out elsewhere")
        assert(math.abs(way.inward_x) + math.abs(way.inward_z) == 1)
    end
end

local function assert_first_quest(app)
    local room = { x = 13, z = 10 }
    local at = assert(Activation.floor_in(app.world_maps:entry(0).world, room.x, room.z))
    for _, returns in ipairs({ true, false }) do
        app.settings.values.enemy_returns = returns
        assert(Selftest.enter(app, 0, room, at).ok)
        local exits = QuestBorder.view(app, 0)
        assert(exits and #exits > 0, "the first quest shows no border")
        assert_ways(exits, room, "the first quest")
        assert(QuestBorder.view(app, 0.1) == exits, "the ways out are asked for every frame")
    end
    for _, target in ipairs(app.targets) do
        target.pending_damage, target.damage_timer, target.behavior_delay = 0x8000 + (target.current_hp or 0), 1, 1
    end
    app:update(App.FIXED_STEP_SECONDS)
    assert(QuestBorder.view(app, 10) == nil, "the border outlives the quest")
    Activation.finish_story(app)
end

-- Walking over the northern way out does leave, and the new area shows nothing.
local function assert_walk_out(app)
    local room = { x = 13, z = 10 }
    assert(Selftest.enter(app, 0, room, assert(Activation.floor_in(app.world_maps:entry(0).world, room.x, room.z))).ok)
    local north
    for _, way in ipairs(QuestBorder.view(app, 0)) do if way.inward_z == 1 then north = way end end
    local at = { x = north.x, z = north.z + 0.5 }
    at.y = assert(app.world:ground_at(at))
    assert(app.simulation:place(at))
    app.input:keypressed("up")
    for _ = 1, 60 do
        app:update(App.FIXED_STEP_SECONDS)
        if app.room_session.active_room.z ~= room.z then break end
    end
    app.input:keyreleased("up")
    assert(app.room_session.active_room.z == room.z - 1, "the border stands where nobody can leave")
    assert(QuestBorder.view(app, 20) == nil, "the border follows the hero out")
end

-- Every area of every built map; answers how many show the border, and names those that wait without one.
local function survey(app)
    local quests, shown, silent = 0, 0, {}
    for _, map in ipairs(app.world_maps:in_order()) do
        local world = app.world_maps:entry(map).world
        for z = 0, ROOMS do
            for x = 0, ROOMS do
                local at = Activation.floor_in(world, x, z)
                local scripts = app.room_session.scripts_by_map[map]
                local record = at and scripts and Scripts.record(scripts, { x = x, z = z })
                local story = record and record.all_enemies_defeated_story
                if story and Scripts.runs_story(story) then
                    quests = quests + 1
                    local entered = Selftest.enter(app, map, { x = x, z = z }, at)
                    local where = string.format("%02X(%d,%d)", map, x, z)
                    local exits = entered.ok and app.room_session.map == map and QuestBorder.view(app, quests) or nil
                    if exits and #exits == 0 then
                        Selftest.open_door(app)
                        exits = QuestBorder.view(app, quests)
                    end
                    if exits and #exits > 0 then
                        shown = shown + 1
                        assert_ways(exits, { x = x, z = z }, where)
                    else silent[#silent + 1] = where .. (entered.ok and (exits and " no way out" or " nothing waits") or " " .. tostring(entered.error)) end
                end
            end
        end
    end
    return quests, shown, silent
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    assert(QuestBorder.view(app, 0) == nil, "an ordinary area shows a border")
    local quests, shown, silent = survey(app)
    -- An islet only the boat leaves, an arena without a door and a tower whose stairs come after the fight have none, and seven wait for nobody yet.
    assert(quests == 33 and shown == 23, string.format("%d of %d quest areas show their ways out: %s", shown, quests, table.concat(silent, ", ")))
    assert_walk_out(app)
    assert_first_quest(app)
    print(string.format("quest border: %d of %d areas show their ways out", shown, quests))
    return true
end

return Selftest
