-- A thing with depth and a flat figure never run through each other, wherever the figure's feet are, and neither moves in the picture.
local CameraLean = require("love.app.camera_lean")
local Projection = require("love.render.projection")
local StandingDepth = require("love.render.standing_depth")

local Selftest = {}

local SLOT, DROP = StandingDepth.SLOT, Projection.FORWARD[2] / Projection.FORWARD[3]

local function vertex(x, y, z) return { x, y, z, 0, 0, 1, 1, 1, 1 } end

-- An upright box, all six sides, two triangles each.
local function box(vertices, x0, x1, y0, y1, z0, z1)
    local function side(a, b, c, d) for _, corner in ipairs({ a, b, c, a, c, d }) do vertices[#vertices + 1] = vertex(unpack(corner)) end end
    for _, z in ipairs({ z0, z1 }) do side({ x0, y0, z }, { x1, y0, z }, { x1, y1, z }, { x0, y1, z }) end
    for _, x in ipairs({ x0, x1 }) do side({ x, y0, z0 }, { x, y0, z1 }, { x, y1, z1 }, { x, y1, z0 }) end
    for _, y in ipairs({ y0, y1 }) do side({ x0, y, z0 }, { x1, y, z0 }, { x1, y, z1 }, { x0, y, z1 }) end
end

-- How far south a vertex counts, and the height that has there: the same place of the picture.
local function counted(point)
    local south = point[SLOT] or 0
    return point[2] + south * DROP, point[3] + south
end

-- Whether a triangle has something well above the feet on both sides of a figure's sheet.
local function crosses(vertices, at, feet, line)
    local before, behind = false, false
    for corner = at, at + 2 do
        local y, z = counted(vertices[corner])
        if y > feet + 0.3 then before, behind = before or z > line + 1e-6, behind or z < line - 1e-6 end
    end
    return before and behind
end

function Selftest.run()
    for _, ground in ipairs({ 0, 1, 2.5 }) do
        for _, size in ipairs({ { 0.1, 1.3 }, { 0.3, 0.8 }, { 0.48, 3 } }) do
            local half, high = size[1], size[2]
            local vertices, line = { vertex(0, 0, 0), vertex(1, 0, 0), vertex(1, 0, 1) }, 7 + StandingDepth.LINE
            local untouched, first = #vertices, #vertices + 1
            box(vertices, 4.5 - half, 4.5 + half, ground, ground + high, 7.5 - half, 7.5 + half)
            StandingDepth.stand(vertices, first, ground, line)
            for at = 1, untouched do assert(not vertices[at][SLOT], "what came before the thing keeps its depth") end
            assert((#vertices - untouched) % 3 == 0, "cut triangles stay whole")
            for at = first, #vertices do
                local point = vertices[at]
                assert(point[1] >= 4.5 - half - 1e-6 and point[1] <= 4.5 + half + 1e-6 and point[2] >= ground - 1e-6 and point[2] <= ground + high + 1e-6
                    and point[3] >= 7.5 - half - 1e-6 and point[3] <= 7.5 + half + 1e-6, "the thing keeps its shape")
            end
            for step = -48, 48 do
                local anchor = StandingDepth.settle({ x = 4.5, y = ground, z = 7.5 + step / 48 })
                for at = first, #vertices, 3 do
                    assert(not crosses(vertices, at, anchor.y, anchor.z), string.format("a figure at %.3f runs through a thing %.2f wide", anchor.z, half * 2))
                end
            end
        end
    end
    -- However the camera leans, a table hides the floor behind it: no point of it counts as farther off than the floor seen at the same place.
    for _, high in ipairs({ 0.42, 0.74 }) do
        local vertices = {}
        box(vertices, 4, 5, 1, 1 + high, 7, 8)
        StandingDepth.stand(vertices, 1, 1, 7 + StandingDepth.LINE)
        for _, yaw in ipairs({ -CameraLean.YAW, 0, CameraLean.YAW }) do
            for _, pitch in ipairs({ -CameraLean.PITCH, 0, CameraLean.PITCH }) do
                local seen = Projection.new({ x = 4.5, y = 1, z = 7 }, 1600, 1000, 100, nil, { yaw = yaw, pitch = pitch })
                for _, point in ipairs(vertices) do
                    local far = (point[2] - 1) / seen.toward[2]
                    local floor = { x = point[1] - seen.toward[1] * far, y = 1, z = point[3] - seen.toward[3] * far }
                    local depth = seen:depth({ x = point[1], y = point[2], z = point[3] })
                        + ((point[SLOT] or 0) + (point[StandingDepth.LAID] or 0) * seen.steeper) * seen.southward
                    assert(point[2] == 1 and not point[SLOT] or depth < seen:depth(floor), string.format("the floor shows through a table %.2f high", high))
                end
            end
        end
    end
    -- Feet settle on the next line toward the camera, at the same place of the picture, and what is held stays over its bearer.
    for step = 0, 40 do
        local anchor = { x = 3, y = 1, z = 5 + step / 37, climbing = true }
        local settled = StandingDepth.settle(anchor)
        assert(settled.z >= anchor.z - 1 / 256 and settled.z < anchor.z + 1 / 16 + 1e-9 and settled.climbing, "feet settle by less than a pixel")
        assert(math.abs(settled.y - anchor.y - (settled.z - anchor.z) * DROP) < 1e-9, "a settled figure keeps its place in the picture")
        local held = StandingDepth.settle({ x = 3, y = 1, z = anchor.z + 1 / 32, over = 1 / 32 })
        assert(math.abs(held.z - settled.z - 1 / 32) < 1e-9, "what is held lies over its bearer")
    end
    return true
end

return Selftest
