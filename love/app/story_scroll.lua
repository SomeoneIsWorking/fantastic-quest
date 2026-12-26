-- A script's room scroll, $E8-$EB (scrollRoom 01:44D8 at 4 pixels a tick): the picture slides to the
-- neighbour, or to the room $EF SetNextRoom named, with the player carried to the edge it comes in at.
-- No entry or exit script runs; the script that scrolled goes on in the new room.
local PlayerPlacement = require("love.app.player_placement")
local Pursuit = require("love.app.pursuit")
local RoomLoad = require("love.app.room_load")

local StoryScroll = {}
StoryScroll.__index = StoryScroll

StoryScroll.PIXELS_PER_TICK = 4
-- wScrollPixelCounter runs the room's 160 or 128 pixels.
StoryScroll.DIRECTIONS = {
    scroll_left = { x = -1, z = 0, facing = "west", ticks = 40 },
    scroll_right = { x = 1, z = 0, facing = "east", ticks = 40 },
    scroll_down = { x = 0, z = 1, facing = "south", ticks = 32 },
    scroll_up = { x = 0, z = -1, facing = "north", ticks = 32 },
}
StoryScroll.EDGE = { west = 152, east = 8, north = 128, south = 16 }

local function failure(message)
    return { ok = false, error = message }
end

function StoryScroll.new(app, rebind)
    return setmetatable({ app = app, rebind = rebind, active = nil }, StoryScroll)
end

-- $EF 00:0E7F, wNextRoomOverride: the next scroll's target, consumed by it (01:4562) whether a script
-- scrolls or the player walks out (love/app/room_flow.lua).
function StoryScroll:set_next_room(x, z)
    self.app.next_room = { x = x, z = z }
    return { ok = true }
end

function StoryScroll:start(operation)
    local direction = StoryScroll.DIRECTIONS[operation]
    if self.active then return failure("a room scroll is already running") end
    local location = self.app.room_session.location
    local room = self.app.next_room or { x = location.room.x + direction.x, z = location.room.z + direction.z }
    if room.x < 0 or room.z < 0 then return failure(operation .. " leaves the map") end
    self.app.simulation:face(direction.facing)
    self.active = { direction = direction, room = room, map = location.map, elapsed = 0, ticks = direction.ticks }
    self:_join(location.room)
    self.app.next_room = nil
    Pursuit.begin(self.app, location, operation)
    return { ok = true, complete = false }
end

-- Outdoors the two rooms are one land, so the player walks over to the edge it comes in at, at its own pace or in the
-- time the slide would take, and the camera with it. Down one long fall the next picture begins where this one ended.
function StoryScroll:_join(from)
    local active, app, simulation = self.active, self.app, self.app.simulation
    local stage = not app.room_session:offstage() and app.world:stage_at(simulation.position)
    if not stage or stage.indoors or simulation.out_of_view then return end
    local room = active.room
    if stage.passes and room.x == from.x and room.z == from.z then
        active.ticks, active.fallen = 1, (stage.fallen or 0) + 1
        return
    end
    if room.x ~= from.x + active.direction.x or room.z ~= from.z + active.direction.z or not stage:has_room(room.x, room.z) then return end
    local to = PlayerPlacement.locate(app.world, room, self:_landing())
    if not to then return end
    local at = simulation.position
    local far = math.max(math.abs(to.x - at.x), math.abs(to.z - at.z)) * 16
    active.walk = { stage = stage, from = at, to = to }
    active.ticks = math.max(1, math.min(active.ticks, math.ceil(far / simulation.speed)))
end

-- The room-local source pixels the player comes in at.
function StoryScroll:_landing()
    local active, app = self.active, self.app
    local source = app.world:source_pixel_position(app.simulation.position) or { x = 80, y = 64 }
    local edge = StoryScroll.EDGE[active.direction.facing]
    if active.direction.x ~= 0 then source.x = edge else source.y = edge end
    -- Someone a script put outside the picture stays outside it.
    if app.simulation.out_of_view then source.x = 168 end
    return source
end

local function walk_over(simulation, walk, along)
    local from, to = walk.from, walk.to
    local x, z = from.x + (to.x - from.x) * along, from.z + (to.z - from.z) * along
    for _, y in ipairs(along < 0.5 and { from.y, to.y } or { to.y, from.y }) do
        local at = { x = x, y = y, z = z }
        if walk.stage:covers(at) and walk.stage:lift(at) then
            simulation.position, simulation.walking, simulation.tick_count = at, true, simulation.tick_count + 1
            return
        end
    end
end

-- Elsewhere the slide is a held picture and then the new room.
function StoryScroll:tick()
    local active, app = self.active, self.app
    if not active then return failure("no room scroll is running") end
    active.elapsed = active.elapsed + 1
    if active.elapsed < active.ticks then
        if active.walk then walk_over(app.simulation, active.walk, active.elapsed / active.ticks) end
        return { ok = true, complete = false }
    end
    if active.walk then app.simulation.position = active.walk.from end
    local source = self:_landing()
    self.active = nil
    local entered = RoomLoad.enter(app, { map = active.map, room = active.room, fallen = active.fallen }, source)
    if not entered.ok then return entered end
    local bound = self.rebind(entered.current)
    if not bound.ok then return bound end
    return { ok = true, complete = true, location = entered.location }
end

return StoryScroll
