-- A weapon also hits where it is drawn. FFA strikes whoever stands within 9 to 12 pixels of a weapon on both axes, while its picture is 16 long: the end of
-- the blade passes through people. Here the drawn pixels of the weapon count too, against the box of the target's own. What is only
-- so reached has to stand on the player's level, with open ground, water or air between them.
local AttackView = require("love.app.attack_view")
local SpriteGeometry = require("love.render.sprite_geometry")

local BladeReach = {}

local LEVEL = 0.5
-- How close together the way to the target is looked at, and how near to it that ends: the target may itself be what stands there.
local STEP, BEFORE = 1 / 4, 1 / 2

-- The pixels of a picture, and the box round them.
local inks = setmetatable({}, { __mode = "k" })
local function ink_of(pose)
    local ink = inks[pose]
    if ink then return ink end
    ink = { left = 16, right = -1, top = 16, bottom = -1 }
    SpriteGeometry.each_pixel(pose, function(x, y)
        ink[#ink + 1] = { x, y }
        ink.left, ink.right, ink.top, ink.bottom = math.min(ink.left, x), math.max(ink.right, x), math.min(ink.top, y), math.max(ink.bottom, y)
    end)
    inks[pose] = ink
    return ink
end

-- Whether a pixel of `blade` lies in the box of `body`, which stands `dx`, `dy` pixels from it.
function BladeReach.overlaps(blade, body, dx, dy)
    local box = ink_of(body)
    for _, pixel in ipairs(ink_of(blade)) do
        local x, y = pixel[1] - dx, pixel[2] - dy
        if x >= box.left and x <= box.right and y >= box.top and y <= box.bottom then return true end
    end
    return false
end

local function open_at(world, obstruction, probe)
    local floor = world:ground_at(probe)
    if floor then return math.abs(floor - probe.y) < LEVEL and not (obstruction and obstruction:blocks_step({ x = probe.x, y = floor, z = probe.z }, floor)) end
    local water = world.media and world.media[5]
    return water ~= nil and water:ground_at(probe) ~= nil
end

local function in_the_open(app, target)
    local from, to = app.simulation.position, target.position
    if to.y and math.abs(to.y - from.y) >= LEVEL then return false end
    local dx, dz = to.x - from.x, to.z - from.z
    local far = math.max(math.abs(dx), math.abs(dz))
    for along = STEP, far - BEFORE, STEP do
        if not open_at(app.world, app.prop_collision, { x = from.x + dx * along / far, y = from.y, z = from.z + dz * along / far }) then return false end
    end
    return true
end

-- Whether the weapon in `slot` touches a target with its picture; nil where only FFA's box counts.
function BladeReach.touch(app, slot)
    if app.attack_runtime.spell_attack or not app.settings:get("drawn_reach") then return nil end
    local pose = AttackView.pose(slot)
    if not pose then return nil end
    return function(target)
        if not target.pose or not target.position or target.out_of_view then return false end
        local dx, dy = (target.position.x - slot.current_position.x) * 16, (target.position.z - slot.current_position.z) * 16
        return math.abs(dx) < 16 and math.abs(dy) < 16 and BladeReach.overlaps(pose, target.pose, dx, dy) and in_the_open(app, target)
    end
end

return BladeReach
