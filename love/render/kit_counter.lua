-- The counter of the shops and houses (love/render/kit_things.lua), which joins the pieces beside it.
local Paint = require("love.render.kit_paint")

local LAYER, chance, scaled, plate, lie = Paint.LAYER, Paint.chance, Paint.scaled, Paint.plate, Paint.lie

-- A trader's counter: thick boards over a panelled front.
return function(self, x, z, cell_x, cell_z)
    local function joined(dx, dz) return self:kind(cell_x + dx, cell_z + dz) == "counter" end
    local a, b = joined(-1, 0) and x or x + 0.04, joined(1, 0) and x + 1 or x + 0.96
    local c, d = joined(0, -1) and z or z + 0.12, joined(0, 1) and z + 1 or z + 0.9
    local light, front = self:light(x + 0.5, 0.75, z + 0.5), self:light(x + 0.5, 0.4, z + 1.2)
    lie(self, "wood", 3, light, a, b, c, d, 0.72)
    -- The boards run the length of the counter. Round a corner the shorter arm's end on the first long one.
    local arm = (d == z + 1 or c == z) and a ~= x and b ~= x + 1
    local far = arm and d or c == z and z + 0.12 or c
    local function board_light(line, index) return scaled(light, 0.93 + 0.14 * chance(line, index, 151)) end
    if not arm then
        for board = 0, 3 do
            local z0, z1, lit = far + (d - far) * board / 4 + 0.015, far + (d - far) * (board + 1) / 4 - 0.015, board_light(z, board)
            local x0, x1 = a + (a == x and 0 or 0.02), b - (b == x + 1 and 0 or 0.02)
            lie(self, "wood", 1, lit, x0, x1, z0, z1, 0.72 + LAYER)
            lie(self, "wood", 0, lit, x0, x1, z0, z0 + 0.03, 0.72 + LAYER * 2)
        end
    end
    if far > c then
        local left, right = x + 0.04, x + 0.96
        for board = 0, 3 do
            local x0, x1, lit = left + (right - left) * board / 4 + 0.015, left + (right - left) * (board + 1) / 4 - 0.015, board_light(x, board)
            local z0, z1 = c == z and c or c + 0.02, far == z + 1 and far or far - 0.015
            lie(self, "wood", 1, lit, x0, x1, z0, z1, 0.72 + LAYER)
            lie(self, "wood", 0, lit, x0, x0 + 0.03, z0, z1, 0.72 + LAYER * 2)
        end
    end
    if d == z + 1 then return end
    plate(self, "wood", 3, front, a, 0, b, 0.72, d)
    plate(self, "wood", 1, front, a, 0.62, b, 0.7, d + LAYER)
    plate(self, "wood", 2, front, a + 0.05, 0.08, b - 0.05, 0.56, d + LAYER)
    plate(self, "wood", 3, front, a + 0.13, 0.15, b - 0.13, 0.49, d + LAYER * 2)
    plate(self, "wood", 2, scaled(front, 1.1), a + 0.15, 0.15, b - 0.13, 0.47, d + LAYER * 3)
end
