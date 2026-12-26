-- Who chases the hero from room to room while a story has him run. FFA's rooms keep nobody, so its Dark Lord stands still in the first
-- picture and is made anew in the last one, and the hero runs through the two between them alone. Here the chaser is seen on the hero's
-- heels all the way: a figure without a record, which nothing in the game can touch, until the story makes the real one again.
local NpcActor = require("love.game.npc_actor")

local Pursuit = {}
Pursuit.__index = Pursuit

-- Where a chase begins: the scroll out of a room of a map, and the actor who gives chase (script $0535, before the falls).
Pursuit.CHASES = { { map = 0x01, x = 2, z = 6, operation = "scroll_right", actor_id = 0x42 } }
-- How far behind the hero's steps he stays, in cells: he then comes to stand where script $0536 makes him.
Pursuit.GAP = 3.5
-- A little faster than the hero, in cells a tick, for the ground the hero won at the start.
Pursuit.SPEED = 1.25 / 16
-- So long may no script run before the chase is off, in ticks.
Pursuit.PATIENCE = 60

local function apart(one, other) return math.abs(one.x - other.x) + math.abs(one.z - other.z) end

function Pursuit.begin(app, location, operation)
    for _, chase in ipairs(Pursuit.CHASES) do
        if location.map == chase.map and location.room.x == chase.x and location.room.z == chase.z and operation == chase.operation then
            for _, entry in ipairs(app.actors or {}) do
                if entry.actor_id == chase.actor_id and entry.active ~= false then
                    app.pursuit = Pursuit.new(app, entry)
                    entry.out_of_view = true
                    return
                end
            end
        end
    end
end

function Pursuit.new(app, chaser)
    local figure = {}
    for key, value in pairs(chaser) do figure[key] = value end
    local at = chaser.position
    figure.position, figure.out_of_view = { x = at.x, y = at.y, z = at.z }, nil
    local actor = NpcActor.new(figure, app.world, app.random_state, app.behavior_table)
    -- `trail` is where the hero has been and the chaser has yet to go.
    return setmetatable({ map = app.room_session.location.map, figure = figure, actor = actor, trail = {}, walked = 0, idle = 0 }, Pursuit)
end

local function made_anew(app, actor_id)
    for _, entry in ipairs(app.actors or {}) do
        if entry.actor_id == actor_id and entry.active ~= false and not entry.out_of_view then return true end
    end
    return false
end

-- How far the chaser has to go to where the hero is.
function Pursuit:distance()
    local far, last = 0, self.figure.position
    for _, point in ipairs(self.trail) do far, last = far + apart(last, point), point end
    return far
end

function Pursuit:_walk(far)
    local figure = self.figure
    while far > 0 and self.trail[1] do
        local at, to = figure.position, self.trail[1]
        local left = apart(at, to)
        if left > 0 then
            local part = math.min(1, far / left)
            local dx, dz = to.x - at.x, to.z - at.z
            figure.direction = math.abs(dx) > math.abs(dz) and (dx > 0 and 1 or 2) or (dz > 0 and 8 or 4)
            figure.position = { x = at.x + dx * part, y = to.y, z = at.z + dz * part }
            self.walked, far = self.walked + left * part, far - left * part
        end
        if left == 0 or apart(figure.position, to) < 1e-6 then table.remove(self.trail, 1) end
    end
    figure.y = figure.position.y
end

-- Every tick, a script's too.
function Pursuit:tick(app)
    local story = app.room_story_session
    self.idle = story and story:is_active() and 0 or self.idle + 1
    if app.room_session:offstage() or app.room_session.location.map ~= self.map or self.idle > Pursuit.PATIENCE or made_anew(app, self.figure.actor_id) then
        app.pursuit = nil
        return
    end
    local hero = app.simulation.position
    local last = self.trail[#self.trail] or self.figure.position
    if apart(last, hero) > 0 then self.trail[#self.trail + 1] = { x = hero.x, y = hero.y, z = hero.z } end
    local before = self.walked
    self:_walk(math.min(Pursuit.SPEED, self:distance() - Pursuit.GAP))
    -- The two pictures of a walk change by the pixels gone; the action is a step forward.
    local posed = self.actor:step_pose(4, { x = self.walked > before and math.floor(self.walked * 16) or 0, y = 0 })
    assert(posed.ok, posed.error)
end

return Pursuit
