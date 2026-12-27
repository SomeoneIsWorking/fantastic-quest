-- The border of a quest area that leaving would cancel (docs/plans/0287): dashes of light running along the ground where one can step
-- out, over a glow that fades into the area. It lies under all figures and is clearer the nearer the hero comes.
local Shaders = require("love.render.shaders")
local WorldMeshGpu = require("love.render.world_mesh_gpu")

local QuestBorder = {}
QuestBorder.__index = QuestBorder

-- How far the glow reaches into the area, how high it lies over the ground, and the step in the ground it still runs over.
QuestBorder.REACH, QuestBorder.LIFT = 0.875, 3 / 16
local ROWS, STEEP = 4, 0.75

local SOURCE = Shaders.later([[
#ifdef VERTEX
extern mat4 authored_projection;
varying vec2 stands_at;
vec4 position(mat4 transform_projection, vec4 vertex_position)
{
    stands_at = vertex_position.xz;
    return authored_projection * vec4(vertex_position.xyz, 1.0);
}
#endif
#ifdef PIXEL
extern vec3 pale;
extern vec3 glow;
extern vec3 ink;
extern vec2 hero;
extern float clock;
extern float reach;
varying vec2 stands_at;
vec4 effect(vec4 color, Image texture, vec2 along, vec2 screen_coords)
{
    // In the pixels of the ground's pictures: `along` runs by the edge and into the area.
    vec2 pixel = floor(along * 16.0);
    float near = 1.0 - smoothstep(1.5, 5.0, distance(stands_at, hero));
    float dash = mod(pixel.x + floor(clock * 6.0), 12.0);
    float lit = mix(0.7, 1.0, near);
    if (pixel.y >= 1.0 && pixel.y < 5.0 && dash < 9.0) {
        bool rim = pixel.y < 2.0 || pixel.y >= 4.0 || dash < 1.0 || dash >= 8.0;
        return vec4(rim ? ink : pale, lit);
    }
    float fade = 1.0 - along.y / reach;
    return vec4(glow, fade * fade * mix(0.35, 0.7, near));
}
#endif
]])

function QuestBorder.new()
    return setmetatable({ shader = Shaders.of(SOURCE), mesh = nil, exits = nil, stage = nil }, QuestBorder)
end

-- Triangles of { x, y, z, along, inward } for the ways out. `ground(position)` answers where a point of the ground is shown, or nil.
function QuestBorder.vertices(exits, ground)
    local vertices = {}
    for _, exit in ipairs(exits) do
        local along_x, along_z = math.abs(exit.inward_z), math.abs(exit.inward_x)
        local edges = {}
        for side = -1, 1, 2 do
            local points = {}
            for row = 0, ROWS do
                local inward = math.max(1 / 32, QuestBorder.REACH * row / ROWS)
                local x, z = exit.x + along_x * exit.half * side * 0.98, exit.z + along_z * exit.half * side * 0.98
                local shown = ground({ x = x + exit.inward_x * inward, z = z + exit.inward_z * inward })
                if not shown then break end
                points[row] = { shown.x + along_x * exit.half * side * 0.02, shown.y + QuestBorder.LIFT, shown.z,
                    exit.x * along_x + exit.z * along_z + exit.half * side, QuestBorder.REACH * row / ROWS }
            end
            edges[side] = points
        end
        for row = 1, ROWS do
            local a, b, c, d = edges[-1][row - 1], edges[1][row - 1], edges[1][row], edges[-1][row]
            if not (a and b and c and d) or math.max(a[2], b[2], c[2], d[2]) - math.min(a[2], b[2], c[2], d[2]) > STEEP then break end
            for _, corner in ipairs({ a, b, c, a, c, d }) do vertices[#vertices + 1] = corner end
        end
    end
    return vertices
end

-- `ramp` gives the light's four colours, `hero` where the player is shown.
function QuestBorder:draw(exits, stage, ground, projection, ramp, hero, now)
    if exits ~= self.exits or stage ~= self.stage then
        if self.mesh then self.mesh:release() end
        local vertices = QuestBorder.vertices(exits, ground)
        self.exits, self.stage = exits, stage
        self.mesh = #vertices > 0 and love.graphics.newMesh(WorldMeshGpu.vertex_format(true), vertices, "triangles", "static") or nil
    end
    if not self.mesh then return end
    local shader = self.shader
    shader:send("authored_projection", projection.matrix)
    shader:send("pale", { ramp[1][1], ramp[1][2], ramp[1][3] })
    shader:send("glow", { ramp[2][1], ramp[2][2], ramp[2][3] })
    shader:send("ink", { ramp[4][1], ramp[4][2], ramp[4][3] })
    shader:send("hero", { hero.x, hero.z })
    shader:send("clock", now % 1024)
    shader:send("reach", QuestBorder.REACH)
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.setDepthMode("lequal", false)
    love.graphics.setShader(shader)
    love.graphics.draw(self.mesh)
    love.graphics.setShader()
    love.graphics.setDepthMode()
end

function QuestBorder:release()
    if self.mesh then self.mesh:release() end
    self.mesh, self.exits, self.stage = nil, nil, nil
end

return QuestBorder
