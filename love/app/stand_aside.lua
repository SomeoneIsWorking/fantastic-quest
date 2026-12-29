-- Half a cell aside is where the hero really goes: FFA lets him walk half in a wall, his picture is pushed clear of it, and once he has
-- passed along it his place follows his picture, a line of the 8 px grid farther. Against the wall itself he may press on, for doors and signs ask how close he comes.
local Diorama = require("love.render.diorama")
local LiveTiles = require("love.app.live_tiles")
local PlayerForm = require("love.game.player_form")
local RoomFlow = require("love.app.room_flow")
local RoomTouch = require("love.app.room_touch")
local Slide = require("love.game.object_slide")

local StandAside = {}

local LINE = 8 / 16
local NEAR = 6 / 16

-- Where the picture has him by the grid's lines from his place, on the ways that do not go against where he faces.
function StandAside.wanted(world, player, art)
    local position, facing = player.position, player.facing
    local stage = art and world.stage_at and world:stage_at(position)
    -- Outdoors he cannot step that far into anything (StageSides.half_off).
    if not stage or not stage.indoors then return 0, 0 end
    local anchor, ground = Diorama.hero_anchors(world, player, stage, art)
    local own = anchor and not anchor.doorway and not anchor.climbing and not anchor.flying and Diorama.sprite_anchor(world, position, stage)
    if not own then return 0, 0 end
    local function line(shift, against)
        if math.abs(shift) < NEAR or shift * against > 0 then return 0 end
        return shift > 0 and LINE or -LINE
    end
    return line(ground.x - own.x, facing == "west" and 1 or facing == "east" and -1 or 0),
        line(ground.z - own.z, facing == "north" and 1 or facing == "south" and -1 or 0)
end

-- After a step that has come to a line of the grid. Answers whether he was moved.
function StandAside.after_move(app, stepped)
    local simulation = app.simulation
    if not stepped or simulation.stride or simulation.slide or simulation.form ~= PlayerForm.NORMAL or RoomFlow.script_running(app) then return false end
    local before = simulation.position
    local x, z = StandAside.wanted(app.world, simulation, app.room_art_runtime:current())
    if x == 0 and z == 0 or not simulation:sidle(x, z) then return false end
    -- Not onto a tile that does something, nor one that carries him: he steps on those himself.
    local source = app.world:source_pixel_position(simulation.position)
    local carried = source and Slide.way(source, nil, simulation.facing, LiveTiles.words(app))
    local touched = RoomTouch.after_move(app, before)
    if not carried and touched.ok and not touched.touch and not touched.closed then return true end
    simulation:sidle_back(before)
    return false
end

return StandAside
