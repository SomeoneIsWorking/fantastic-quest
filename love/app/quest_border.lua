-- Where the player would leave a quest area while that still cancels it (docs/plans/0287): the stretches of the area's edge one can
-- step over, and the ground before what leads to another place.
local RoomTouch = require("love.app.room_touch")
local Walkability = require("love.world.walkability")

local QuestBorder = {}

local ROOM_WIDTH, ROOM_DEPTH = 10, 8
local HALF, STEP = 0.5, 1 / 16
-- Doors open and tiles change while one looks on; the ways out are asked for again after so many seconds.
local FRESH = 0.25

-- A stretch: its middle on the edge, the way along it, the way back into the area, and half its length.
local function stretch(x, z, inward_x, inward_z, half)
    return { x = x, z = z, inward_x = inward_x, inward_z = inward_z, half = half }
end

-- The ways out of the room the player stands in, over the ground the player moves on now.
function QuestBorder.exits(app)
    local room, exits = app.room_session.active_room, {}
    local surface, obstruction = app.simulation:surface()
    local west, far = room.x * ROOM_WIDTH, room.z * ROOM_DEPTH
    local east, near = west + ROOM_WIDTH, far + ROOM_DEPTH
    local function passes(x, z, to_x, to_z)
        local floor = surface:floor_at({ x = x, z = z })
        return floor and Walkability.floor_for_step(surface, obstruction, { x = x, y = floor, z = z }, { x = to_x, z = to_z }) ~= nil
    end
    for at = HALF / 2, ROOM_WIDTH, HALF do
        if passes(west + at, far, west + at, far - STEP) then exits[#exits + 1] = stretch(west + at, far, 0, 1, HALF / 2) end
        if passes(west + at, near - STEP, west + at, near) then exits[#exits + 1] = stretch(west + at, near, 0, -1, HALF / 2) end
    end
    for at = HALF / 2, ROOM_DEPTH, HALF do
        if passes(west, far + at, west - STEP, far + at) then exits[#exits + 1] = stretch(west, far + at, 1, 0, HALF / 2) end
        if passes(east - STEP, far + at, east, far + at) then exits[#exits + 1] = stretch(east, far + at, -1, 0, HALF / 2) end
    end
    for _, touch in ipairs(app.room_session:record(room).touch_scripts or {}) do
        if RoomTouch.leads_away(app, room, touch) then
            local x, z = west + touch.x + HALF, far + touch.y + HALF
            for _, way in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
                if surface:floor_at({ x = x + way[1], z = z + way[2] }) then
                    exits[#exits + 1] = stretch(x + way[1] * HALF, z + way[2] * HALF, way[1], way[2], HALF)
                end
            end
        end
    end
    return exits
end

-- What the picture shows at `now`, in seconds: the ways out, or nil while leaving cancels nothing.
function QuestBorder.view(app, now)
    local session = app.room_session
    if not session or not session:quest_pending(app.boss_fight ~= nil) then
        app.quest_border = nil
        return nil
    end
    local border = app.quest_border
    if not border or border.area ~= session.current or now - border.asked >= FRESH or now < border.asked then
        border = { area = session.current, asked = now, exits = QuestBorder.exits(app) }
        app.quest_border = border
    end
    return border.exits
end

return QuestBorder
