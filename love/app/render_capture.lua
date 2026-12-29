-- Maintainer scene capture for the fork's --hidden mode: stages a named scene through the shipping App
-- along the routes the App selftests walk, draws it and writes one PNG. tools/capture_scene.py drives it.
local Input = require("love.input")
local RomSource = require("love.assets.rom_source")
local Settings = require("love.app.settings")
local CameraLean = require("love.app.camera_lean")

local RenderCapture = {}
RenderCapture.__index = RenderCapture

-- Frames drawn before the capture, so first-use GPU uploads have settled.
RenderCapture.SETTLE_FRAMES = 2
-- The picture of a part of the world, and the dark gap between the pictures of a sheet, in pixels.
local WHOLE, GAP = { 1920, 1440 }, 8

local function new_game(rom)
    local Activation = require("love.app.room_story_activation_selftest")
    local app = Activation.new_session(nil, rom)
    Activation.finish_story(app)
    return app
end

-- A level gained, `ticks` on, with the attack button pressed now and then.
local function level_up(ticks)
    return function(rom)
        local app = new_game(rom)
        app.progression.experience = app.level_up.thresholds[app.progression.level + 1]
        for tick = 1, ticks do
            local press = tick % 40 == 0 and app.level_up.phase ~= "select"
            if press then app.input:keypressed("z") end
            app:update(1 / 60)
            if press then app.input:keyreleased("z") end
        end
        assert(app.level_up:is_active(), "the level is not shown")
        return app
    end
end

local function topple(rom)
    return (require("love.app.room_touch_selftest").walk_into_topple(nil, rom))
end

local function topple_inn(rom)
    local app = topple(rom)
    require("love.app.topple_interiors_selftest").enter_house(app, rom, 1)
    return app
end

local function cave(rom)
    return (require("love.app.cave_route_selftest").walk_into_cave(nil, rom))
end

-- The hand-designed hillside, the player standing at a picture cell of it.
local function hillside(cell_x, cell_row, facing)
    return function(rom)
        local app = new_game(rom)
        local position = { x = cell_x + 0.5, z = cell_row + 0.5 }
        position.y = assert(app.world:floor_at(position), "the capture's place has no ground")
        assert(app.simulation:place(position))
        app.simulation.facing = facing or "south"
        return app
    end
end

-- Bogard's house, entered through the hut's door; `ticks` more are walked north toward the shutter.
local function bogards_house(ticks)
    return function(rom)
        local app = hillside(67, 36, "north")(rom)
        local function walk(count)
            app.input:keypressed("up")
            for _ = 1, count do app:update(app.FIXED_STEP_SECONDS) end
            app.input:keyreleased("up")
        end
        walk(100)
        assert(app.room_session.location.map == 0x06, "the hut's door does not lead to Bogard's house")
        walk(ticks)
        return app
    end
end

-- A place on another guest map, entered as its room loads do.
local function visit(map, cell_x, cell_row)
    return function(rom)
        local app = new_game(rom)
        local room = { x = math.floor(cell_x / 10), z = math.floor(cell_row / 8) }
        local loaded = require("love.app.room_load").place(app, { map = map, room_x = room.x, room_y = room.z,
            tile_x = (cell_x - room.x * 10) * 2, tile_y = (cell_row - room.z * 8) * 2 })
        assert(loaded.ok, loaded.error)
        app.simulation.facing = "south"
        return app
    end
end

-- The player on one pixel of a guest map, which must be a place a step leads to: a picture of what cannot be proves nothing.
-- With `walks` it holds the arrow key that way from then on, for a sheet of moments.
local KEYS = { north = "up", south = "down", west = "left", east = "right" }
-- One of the eight ways: the keys that are held for it. Towards one between two he looks once they are.
local function press_way(app, facing)
    for name, key in pairs(KEYS) do
        if facing:find(name, 1, true) then app.input:keypressed(key) end
    end
end
local function spot(map, pixel_x, pixel_z, facing, walks)
    return function(rom)
        local at = { x = pixel_x / 16, z = pixel_z / 16 }
        local app = visit(map, math.floor(at.x), math.floor(at.z))(rom)
        local world, reached = app.world, false
        at.y = assert(world:floor_at(at), "the spot has no ground")
        for _, step in ipairs({ { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } }) do
            local from = { x = at.x + step[1] / 16, z = at.z + step[2] / 16 }
            from.y = world:floor_at(from)
            reached = reached or from.y and world:floor_for_step(from, at) and not (world.steps_half_off and world:steps_half_off(from, at))
        end
        assert(reached, "nobody can step to the spot")
        assert(app.simulation:place(at))
        app.simulation.facing = KEYS[facing] and facing or facing:sub(1, 5)
        if walks then press_way(app, facing); app.scene_walks = true end
        return app
    end
end

-- The player `ticks` into a walk from a spot, through a puddle say.
local function wade(map, pixel_x, pixel_z, facing, ticks)
    return function(rom)
        local app = spot(map, pixel_x, pixel_z, facing, true)(rom)
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        return app
    end
end

-- A part of the hand-designed world in one picture, `width` cells across.
local function wide(cell_x, cell_row, width, map)
    return function(rom)
        local app = (map and visit(map, cell_x, cell_row) or hillside(cell_x, cell_row))(rom)
        local centre = app.world:stage_at(app.simulation.position):lift(app.simulation.position)
        app.whole_view = { x = centre.x, y = centre.y, z = centre.z, width = width }
        return app
    end
end

local function place(map, cell_x, cell_row, width)
    return width and wide(cell_x, cell_row, width, map) or visit(map, cell_x, cell_row)
end

-- One of the 21 bosses, `ticks` after it was put into the New Game room, or after its last blow there.
local function boss(boss_id, ticks, falling)
    return function(rom)
        local app = new_game(rom)
        local spawned = require("love.app.boss_fight").spawn(app, boss_id)
        assert(spawned.ok, spawned.error)
        app.player_hurt = require("love.app.room_story_activation_selftest").unharmed(app).player_hurt
        if falling then
            for _ = 1, 150 do app:update(app.FIXED_STEP_SECONDS) end
            local runtime = app.boss_fight.runtime
            runtime.hp = 1
            runtime:hit(50)
            app.casting = true
        end
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        return app
    end
end

-- The hero `ticks` after something struck them from the east.
local function hurt(ticks)
    return function(rom)
        local app = new_game(rom)
        for _ = 1, 30 do app:update(app.FIXED_STEP_SECONDS) end
        local at = app.simulation.position
        require("love.app.player_contact").wound(app, { damage = 1 }, { x = at.x + 1, y = at.y, z = at.z }, 2)
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        return app
    end
end

-- `ticks` into the ending, every message answered at once.
local function ending(ticks)
    return function(rom)
        local app, Ending = new_game(rom), require("love.app.ending_selftest")
        Ending.begin(app, rom)
        for tick = 1, ticks do Ending.step(app, tick) end
        return app
    end
end

-- One of the 16 weapons, `ticks` after the attack button; from 101 on, a spell. With a way between two he first walks that way.
local function attack(id, ticks, facing)
    return function(rom)
        local app = new_game(rom)
        app.player_combat.weapon_id = id
        local key = id > 100 and "v" or "z"
        if id > 100 then
            app.inventory.equipped_magic_id, app.player_mana.current_mana = 0x80 + id - 100, 99
        end
        app.simulation.facing = "east"
        if facing then
            app = spot(0, 864, 848, facing, true)(rom)
            app.player_combat.weapon_id = id
            for _ = 1, 12 do app:update(app.FIXED_STEP_SECONDS) end
        end
        app.input:keypressed(key)
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        return app
    end
end

-- The sword turning round the player, `ticks` after the button.
local function spin(ticks)
    return function(rom)
        local app = spot(0, 864, 848, "south")(rom)
        app.player_combat.weapon_id = 1
        app.will_charge.charge = require("love.game.will_charge").MAX_CHARGE
        app.input:keypressed("z")
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        app.casting = true
        return app
    end
end

-- A spell, 1 to 8, `ticks` after the button, at an enemy three cells before the player on open ground.
local function spell(id, ticks)
    return function(rom)
        local app = new_game(rom)
        local at = app.simulation.position
        local home = { x = at.x + 1, z = at.z + 3 }
        home.y = assert(app.world:floor_at(home), "nothing to cast from there")
        assert(app.simulation:place(home))
        -- The room comes with its own creatures, and ends what was cast before.
        for _ = 1, 20 do app:update(app.FIXED_STEP_SECONDS) end
        app.simulation.facing, app.player_effects.npc_status.sleep_remaining_ticks = "west", 6000
        app.inventory.equipped_magic_id, app.player_mana.current_mana = 0x80 + id, 99
        local foe
        for _, target in ipairs(app.targets) do
            if target.active ~= false and (target.current_hp or 0) > 0 then foe = target end
        end
        assert(foe, "nobody here to cast at")
        foe.current_hp, foe.stats = 9999, setmetatable({ immunity_mask = 0 }, { __index = foe.stats })
        app.input:keypressed("v")
        for _ = 1, ticks do
            foe.position = { x = home.x - 3, y = home.y, z = home.z }
            app:update(app.FIXED_STEP_SECONDS)
        end
        app.casting = true
        return app
    end
end

-- A creature the sword fells, `ticks` after the swing began.
local function fall(ticks)
    return function(rom)
        local app = new_game(rom)
        local at = app.simulation.position
        assert(app.simulation:place({ x = at.x + 1, y = at.y, z = at.z + 3 }))
        for _ = 1, 20 do app:update(app.FIXED_STEP_SECONDS) end
        app.simulation.facing = "west"
        local foe = assert(app.targets[#app.targets], "nobody here to fell")
        local stands = app.simulation.position
        foe.current_hp, foe.position = 1, { x = stands.x - 1.25, y = stands.y, z = stands.z }
        app.input:keypressed("z")
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        app.casting = true
        return app
    end
end

-- The player riding at a picture cell of the overworld; the boat stands on its water.
local function riding(form, cell_x, cell_row)
    return function(rom)
        local app = new_game(rom)
        app.simulation.form = form
        local position = { x = cell_x + 0.5, z = cell_row + 1 }
        position.y = assert(app.simulation:surface():floor_at(position), "nothing to ride on there")
        assert(app.simulation:place(position))
        app:update(app.FIXED_STEP_SECONDS)
        return app
    end
end

-- The chocobo `ticks` into a swim from a picture cell, or at rest with nowhere to go.
local function swim(cell_x, cell_row, facing, ticks)
    return function(rom)
        local app = riding("chocoboat", cell_x, cell_row)(rom)
        if facing ~= "rest" then press_way(app, facing) app.scene_walks = true end
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        return app
    end
end

-- Four things on the item buttons, one of them used up and a spell too dear.
local function bound_buttons(rom)
    local app = hillside(72, 41)(rom)
    local BoundButtons = require("love.game.bound_buttons")
    for _, id in ipairs({ 0x1D, 0x1D, 0x0B, 0x17 }) do assert(app.inventory:give_item(id).ok) end
    for id = 1, 8 do assert(app.inventory:give_magic(id).added) end
    for index, thing in ipairs({ { "item", 0x17 }, { "item", 0x1D }, { "spell", 1 }, { "item", 0x0D } }) do
        BoundButtons.put(app.inventory, index, thing[1], thing[2])
    end
    return app
end

-- A quest area with its enemies still there and the hero a few steps from the middle one of its ways out.
local function quest(map, room_x, room_z)
    return function(rom)
        local app, Quest = new_game(rom), require("love.app.quest_border_selftest")
        local world, room = app.world_maps:entry(map).world, { x = room_x, z = room_z }
        local entered = Quest.enter(app, map, room, assert(require("love.app.room_story_activation_selftest").floor_in(world, room_x, room_z)))
        assert(entered.ok, entered.error)
        Quest.open_door(app)
        local exits = require("love.app.quest_border").view(app, -1)
        local way = assert(exits and exits[math.ceil(#exits / 2)], "nothing waits here, or nobody can leave")
        for back = 24, 4, -1 do
            local at = { x = way.x + way.inward_x * back / 16, z = way.z + way.inward_z * back / 16 }
            at.y = app.world:ground_at(at)
            if at.y and app.simulation:place(at) then break end
        end
        app.quest_border = nil
        return app
    end
end

local function wheel(key)
    return function(rom)
        local app = hillside(77, 46)(rom)
        for _, id in ipairs({ 2, 3, 4, 7 }) do assert(app.inventory:give_equipment(id).added) end
        for id = 1, 8 do assert(app.inventory:give_magic(id).added) end
        app.input:keypressed(key)
        app:update(app.FIXED_STEP_SECONDS)
        app.input:keypressed("right")
        app:update(app.FIXED_STEP_SECONDS)
        return app
    end
end

-- What the chest with the Dragon armour says to a hero in Bronze, up to the window that begins with `words` (docs/plans/0195).
local function better_gear(words)
    return function(rom)
        local app = new_game(rom)
        app.touched_object_id = assert(app.room_npc_lifecycle:collision_targets()[1], "nothing here to be a chest").object_id
        local story = assert(require("love.assets.room_scripts").story_for_index(rom, 0x432))
        assert(require("love.app.room_flow").start_story(app, app.room_session.current, story, { player_facing = 0, collision_flags = 0xC9 }).ok)
        for tick = 1, 1200 do
            local view = app.message_controller:view()
            if view.awaiting_input and view.text:find("^" .. words) then return app end
            if tick % 20 == 0 then app.input:keypressed("z") elseif tick % 20 == 4 then app.input:keyreleased("z") end
            app:update(app.FIXED_STEP_SECONDS)
        end
        error("the chest does not say " .. words)
    end
end

local function locked_door(rom)
    local app = place(0x09, 7, 11)(rom)
    assert(app.inventory:give_item(0x1F).added)
    app.input:keypressed("right")
    for _ = 1, 400 do
        app:update(app.FIXED_STEP_SECONDS)
        if app.message_controller:is_active() then app.input:keyreleased("right") end
        if app.message_controller:view().choice then return app end
    end
    error("the locked door asks nothing")
end

-- The cave the eight round the desert's palms opens (docs/issues/0209), before and after.
local function desert_cave(open)
    return function(rom)
        local app = place(0x00, 26, 99, 12)(rom)
        if open then
            local changed = require("love.game.room_tile_mutation").apply(app.room_art_runtime, app.map_collision.metatile_attributes, app.world,
                { x = 2, z = 12 }, { x = 7, y = 1, tile = 0x4C })
            assert(changed.ok, changed.error)
        end
        return app
    end
end

-- 09(3,2)'s secret wall, shut or broken by the Mattock (docs/issues/0200).
local function secret_wall(broken)
    return function(rom)
        local app = place(0x09, 32, 19)(rom)
        assert(require("love.app.room_flow").activate(app, true).ok)
        require("love.app.room_story_activation_selftest").finish_story(app)
        assert(app.inventory:give_item(0x3E))
        local function hold(key, ticks)
            app.input:keypressed(key)
            for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
            app.input:keyreleased(key)
        end
        hold("left", 40)
        if broken then hold("s", 90) end
        return app
    end
end

RenderCapture.SCENES = {
    ["hill-whole"] = wide(77, 41, 34),
    ["hill-hut"] = hillside(68, 36),
    ["hill-landing"] = hillside(70, 43),
    ["hill-ledges"] = hillside(74, 34),
    ["hill-east"] = hillside(82, 42),
    ["hill-meadow"] = hillside(77, 46),
    ["hill-woods"] = hillside(68, 46),
    ["hill-lake"] = hillside(66, 30, "north"),
    ["hill-desert"] = hillside(83, 37),
    ["hill-stairs"] = hillside(65, 27, "north"),
    ["hill-south-exit"] = hillside(77, 49, "north"),
    ["meadow-bridge"] = hillside(84, 52),
    ["meadow-wood"] = hillside(66, 51),
    ["meadow-field"] = hillside(84, 58),
    ["meadow-pond"] = hillside(85, 61),
    ["meadow-lake"] = hillside(64, 59),
    ["hill-vine"] = hillside(68, 39, "north"),
    ["bogards-house"] = bogards_house(45),
    ["bogards-shutter"] = bogards_house(180),
    title = function(rom)
        local app = require("love.app").new(nil)
        app:load(rom)
        return app
    end,
    spawn = new_game,
    naming = function(rom)
        local app = new_game(rom)
        assert(require("love.app.opening").start(app).ok)
        for _ = 1, 10 do app:update(1 / 60) end
        return app
    end,
    options = function(rom)
        local app = hillside(72, 41)(rom)
        app.options_menu:toggle()
        return app
    end,
    menu = function(rom)
        local app = hillside(72, 41)(rom)
        app.player_menu:open_page(app.player_menu.EQUIPMENT)
        return app
    end,
    ["menu-tabs"] = function(rom)
        local app = hillside(72, 41)(rom)
        app.player_menu:open_page(app.player_menu.EQUIPMENT)
        app.player_menu:back()
        return app
    end,
    system = function(rom)
        local app = hillside(72, 41)(rom)
        app.player_menu:open_page(app.player_menu.SYSTEM)
        return app
    end,
    controls = function(rom)
        local app = hillside(72, 41)(rom)
        app.options_menu:toggle()
        app.options_menu.page = "controls"
        return app
    end,
    ["options-hero"] = function(rom)
        local app = hillside(72, 41)(rom)
        app.options_menu:toggle()
        app.options_menu.page, app.options_menu.cursor = "picture", 2
        return app
    end,
    ["bar-stays"] = function(rom)
        local app = hillside(72, 41)(rom)
        app.scene_settings = "hud_vitals_stay true\nhud_experience_stays true\n"
        app.options_menu:toggle()
        app.options_menu.page, app.options_menu.cursor = "bar", 3
        return app
    end,
    items = function(rom)
        local app = hillside(72, 41)(rom)
        for _, id in ipairs({ 0x1D, 0x1D, 0x0E, 0x17 }) do assert(app.inventory:give_item(id).ok) end
        app.player_menu:open_page(app.player_menu.ITEMS)
        return app
    end,
    ["bound-menu"] = function(rom)
        local app = bound_buttons(rom)
        app.player_menu:open_page(app.player_menu.ITEMS)
        return app
    end,
    ["bound-play"] = function(rom)
        local app = bound_buttons(rom)
        app.player_vitals.current_hp = app.player_vitals.max_hp
        app.input:keypressed("2")
        app:update(app.FIXED_STEP_SECONDS)
        return app
    end,
    shop = function(rom)
        local app = hillside(72, 41)(rom)
        assert(app.shop_window:open(1, 0).ok)
        for _, held in ipairs({ 0, Input.A, 0, Input.DOWN, 0 }) do assert(app.shop_window:tick(held).ok) end
        return app
    end,
    -- One of the place's creatures as a flyer over the trees and rock round the hero.
    flyer = function(rom)
        local app = hillside(72, 41)(rom)
        local actor, at = assert(app.actors[1], "no creature here"), app.simulation.position
        actor.default_collision_flags, actor.position = 3, { x = 74.5, y = at.y, z = 39.5 }
        return app
    end,
    ["key-items"] = function(rom)
        local app = hillside(72, 41)(rom)
        for _, id in ipairs({ 0x20, 0x21, 0x27, 0x2A, 0x2D, 0x3B }) do assert(app.inventory:give_item(id).added) end
        app.player_menu:open_page(app.player_menu.KEYS)
        return app
    end,
    ["gear-found"] = better_gear("Found"),
    ["gear-replaces"] = better_gear("Replaces"),
    fanfare = level_up(60),
    ["level-up"] = level_up(600),
    -- The wheels and the locked door (docs/plans/0195) as they stand while the player decides.
    ["weapon-wheel"] = wheel("a"),
    ["magic-wheel"] = wheel("d"),
    ["locked-door"] = locked_door,
    ["secret-wall-shut"] = secret_wall(false),
    ["secret-wall-broken"] = secret_wall(true),
    ["desert-cave-shut"] = desert_cave(false),
    ["desert-cave-open"] = desert_cave(true),
    topple = topple,
    ["topple-inn"] = topple_inn,
    cave = cave,
    overview = function(rom)
        local app = new_game(rom)
        local MapOverview = require("love.app.map_overview")
        app.map_overview = { frames = 0, picture = assert(require("love.assets.overview").picture(rom, 0, app.room_session.active_room)) }
        return assert(MapOverview.marker_shown(app.map_overview)) and app
    end,
}

-- The axe, or the sickle, swung from a picture cell of the overworld, `ticks` after the button.
local function felling(cell_x, cell_row, facing, ticks, weapon)
    return function(rom)
        local app = visit(0, cell_x, cell_row)(rom)
        app.simulation.facing = facing
        app.player_combat.weapon_id = weapon
        app.input:keypressed("z")
        for _ = 1, ticks do app:update(app.FIXED_STEP_SECONDS) end
        return app
    end
end

-- Scenes made up on the command line: `cell-X-ROW` stands the player at a picture cell of the overworld, and
-- `view-X-ROW-WIDTH` shows WIDTH cells of the hand-designed world around it. `place-MAP-X-ROW` and
-- `place-MAP-X-ROW-WIDTH` do the same on another guest map; `spot-MAP-X-Z-FACING` counts pixels, 16 to a cell, and `walk-…` goes on from there; `dungeon-NAME` and `dungeon-NAME-PAGE` show a dungeon's
-- rooms side by side; `quest-MAP-X-Y` is a quest area by its room's numbers; `boss-ID-TICKS` is a boss that long into its fight and
-- `attack-WEAPON-TICKS` a swing that long after the button, or a spell for 100 and its number; `spell-N-TICKS` one cast at an enemy; `fall-TICKS` one that falls, `spin-TICKS` the sword's round, `hurt-TICKS` the hero struck, `bossfall-ID-TICKS` a boss that does; `ride-FORM-X-ROW` is
-- the player on a mount; `ending-TICKS` is the ending that far in; `wade-MAP-X-Z-FACING-TICKS` a walk that long from a spot in pixels, `swim-X-ROW-FACING-TICKS` a chocobo's swim (`rest` for none); `felling-X-ROW-FACING-TICKS` is a tree under the axe
-- and `cutting-…` a plant under the sickle.
function RenderCapture.scene(name)
    if RenderCapture.SCENES[name] or name:match("^dungeon%-") then return RenderCapture.SCENES[name] or new_game end
    local map, at_x, at_row, across = name:match("^place%-(%x%x)%-(%d+)%-(%d+)%-?(%d*)$")
    if map then return place(tonumber(map, 16), tonumber(at_x), tonumber(at_row), tonumber(across)) end
    local quest_map, quest_x, quest_z = name:match("^quest%-(%x%x)%-(%d+)%-(%d+)$")
    if quest_map then return quest(tonumber(quest_map, 16), tonumber(quest_x), tonumber(quest_z)) end
    local way, spot_map, spot_x, spot_z, spot_facing = name:match("^(%l+)%-(%x%x)%-(%d+)%-(%d+)%-(%l+)$")
    local wade_map, wade_x, wade_z, wade_facing, wade_ticks = name:match("^wade%-(%x%x)%-(%d+)%-(%d+)%-(%l+)%-(%d+)$")
    if wade_map then return wade(tonumber(wade_map, 16), tonumber(wade_x), tonumber(wade_z), wade_facing, tonumber(wade_ticks)) end
    local swim_x, swim_row, swim_facing, swim_ticks = name:match("^swim%-(%d+)%-(%d+)%-(%l+)%-(%d+)$")
    if swim_x then return swim(tonumber(swim_x), tonumber(swim_row), swim_facing, tonumber(swim_ticks)) end
    if way == "spot" or way == "walk" then return spot(tonumber(spot_map, 16), tonumber(spot_x), tonumber(spot_z), spot_facing, way == "walk") end
    local boss_id, ticks = name:match("^boss%-(%d+)%-(%d+)$")
    if boss_id then return boss(tonumber(boss_id), tonumber(ticks)) end
    boss_id, ticks = name:match("^bossfall%-(%d+)%-(%d+)$")
    if boss_id then return boss(tonumber(boss_id), tonumber(ticks), true) end
    local spell_id, spell_ticks = name:match("^spell%-(%d)%-(%d+)$")
    if spell_id then return spell(tonumber(spell_id), tonumber(spell_ticks)) end
    local spin_ticks = name:match("^spin%-(%d+)$")
    if spin_ticks then return spin(tonumber(spin_ticks)) end
    local fall_ticks = name:match("^fall%-(%d+)$")
    if fall_ticks then return fall(tonumber(fall_ticks)) end
    local hurt_ticks = name:match("^hurt%-(%d+)$")
    if hurt_ticks then return hurt(tonumber(hurt_ticks)) end
    local attack_id, attack_ticks = name:match("^attack%-(%d+)%-(%d+)$")
    if attack_id then return attack(tonumber(attack_id), tonumber(attack_ticks)) end
    local slant_id, slant_facing, slant_ticks = name:match("^slant%-(%d+)%-(%l+)%-(%d+)$")
    if slant_id then return attack(tonumber(slant_id), tonumber(slant_ticks), slant_facing) end
    local ending_ticks = name:match("^ending%-(%d+)$")
    if ending_ticks then return ending(tonumber(ending_ticks)) end
    local blade, fell_x, fell_row, facing, fell_ticks = name:match("^(%l+)%-(%d+)%-(%d+)%-(%l+)%-(%d+)$")
    local weapon = ({ felling = 2, cutting = 3 })[blade]
    if weapon then return felling(tonumber(fell_x), tonumber(fell_row), facing, tonumber(fell_ticks), weapon) end
    local form, ride_x, ride_row = name:match("^ride%-(%l+)%-(%d+)%-(%d+)$")
    if form then return riding(form, tonumber(ride_x), tonumber(ride_row)) end
    local x, row = name:match("^cell%-(%d+)%-(%d+)$")
    if x then return hillside(tonumber(x), tonumber(row)) end
    local width
    x, row, width = name:match("^view%-(%d+)%-(%d+)%-(%d+)$")
    return x and wide(tonumber(x), tonumber(row), tonumber(width)) or nil
end

local function argument_value(arguments, wanted)
    for index = 1, #arguments - 1 do
        if arguments[index] == wanted then return arguments[index + 1] end
    end
    return nil
end

-- nil when the command line asks for no capture; a capture names its scene, ROM and output together. Scenes joined by `+` are
-- laid on one sheet, `--capture-moments N` lays N of one scene there, a thirtieth of a second apart, `--capture-columns` to a row, each `--capture-size WIDTHxHEIGHT` pixels.
function RenderCapture.from_arguments(arguments)
    local scene = argument_value(arguments or {}, "--capture-scene")
    if not scene then return nil end
    local scenes = {}
    for name in scene:gmatch("[^+]+") do
        assert(RenderCapture.scene(name), "unknown capture scene " .. name)
        assert(name == scene or not name:match("^dungeon%-"), "a dungeon's picture is a sheet of its own")
        scenes[#scenes + 1] = name
    end
    local wide_size, high_size = (argument_value(arguments, "--capture-size") or ""):match("^(%d+)x(%d+)$")
    local lean = argument_value(arguments, "--capture-lean")
    local capture = setmetatable({
        scenes = scenes, at = 1, shots = {},
        size = wide_size and { tonumber(wide_size), tonumber(high_size) } or nil,
        columns = tonumber(argument_value(arguments, "--capture-columns") or #scenes),
        rom_path = assert(argument_value(arguments, "--capture-rom"), "--capture-scene needs --capture-rom PATH"),
        output = assert(argument_value(arguments, "--capture-output"), "--capture-scene needs --capture-output PATH"),
        colour_mode = argument_value(arguments, "--capture-colour") or Settings.DEFAULTS.colour_mode,
        ffa_vines = argument_value(arguments, "--capture-vines") == "ffa",
        drawn_fire = argument_value(arguments, "--capture-fire") == "drawn",
        mana_tree = argument_value(arguments, "--capture-tree") or Settings.DEFAULTS.mana_tree,
        hero = argument_value(arguments, "--capture-hero") or Settings.DEFAULTS.hero,
        hud = argument_value(arguments, "--capture-hud") or Settings.DEFAULTS.hud,
        touch = argument_value(arguments, "--capture-touch") == "on",
        moments = tonumber(argument_value(arguments, "--capture-moments") or 1),
        frames = 0,
        lean = lean and { math.rad(tonumber(lean:match("^[^,]+"))), math.rad(tonumber(lean:match("[^,]+$"))) } or nil,
    }, RenderCapture)
    return capture
end

-- The App standing in the scene. The ROM is read and validated, never installed into the player's
-- storage, and the settings are the defaults with the asked colour mode, vines, fire and Mana Tree, never the player's file.
function RenderCapture:stage()
    local validation = RomSource.read_path(self.rom_path)
    assert(validation.ok, validation.error)
    local app = RenderCapture.scene(self.scenes[self.at])(validation.bytes)
    self.app = app
    local size = self.size or app.whole_view and WHOLE
    if size then assert(love.window.setMode(size[1], size[2], { depth = true })) end
    if app.whole_view then app.whole_view.height = app.whole_view.width * size[2] / size[1] end
    app.glass.controls.shown = self.touch
    if self.lean then app.camera_lean = CameraLean.fixed(self.lean[1], self.lean[2]) end
    app.settings = Settings.load(Settings.memory_store("colour_mode " .. self.colour_mode .. "\nffa_vines " .. tostring(self.ffa_vines)
        .. "\ndrawn_fire " .. tostring(self.drawn_fire) .. "\nmana_tree " .. tostring(self.mana_tree) .. "\nhero " .. self.hero .. "\nhud " .. self.hud .. "\n" .. (app.scene_settings or "")))
    return app
end

-- Between two frames: the next scene of a sheet once the last is taken, and after the last one the PNG.
function RenderCapture:update()
    if #self.shots < math.max(self.at, self.moments) then return end
    if self.at < #self.scenes then
        self.app:release()
        self.at, self.frames = self.at + 1, 0
        self.next_app = self:stage()
        return
    end
    self:write(#self.shots == 1 and self.shots[1] or self:sheet())
end

function RenderCapture:sheet()
    local wide_at, high_at = self.shots[1]:getDimensions()
    local rows = math.ceil(#self.shots / self.columns)
    local sheet = love.image.newImageData(self.columns * (wide_at + GAP) - GAP, rows * (high_at + GAP) - GAP)
    for index, shot in ipairs(self.shots) do
        assert(shot:getWidth() == wide_at and shot:getHeight() == high_at, "the scenes of a sheet need one --capture-size")
        sheet:paste(shot, (index - 1) % self.columns * (wide_at + GAP), math.floor((index - 1) / self.columns) * (high_at + GAP))
    end
    return sheet
end

function RenderCapture:write(image)
    local file = assert(io.open(self.output, "wb"))
    assert(file:write(image:encode("png"):getString()))
    assert(file:close())
    self.frames = RenderCapture.SETTLE_FRAMES
    love.event.quit(0)
end

-- Called after each drawn frame, once a scene has settled its picture is taken.
function RenderCapture:after_draw()
    self.frames = self.frames + 1
    if self.moments > 1 then
        -- What moves by the clock moves by the picture instead, however long one takes.
        local now = 100 + self.frames / 30
        love.timer.getTime = function() return now end
        -- A spell flies on between its pictures, and who walks goes on once they begin.
        if self.app.casting or self.app.scene_walks and self.frames > RenderCapture.SETTLE_FRAMES then for _ = 1, 2 do self.app:update(self.app.FIXED_STEP_SECONDS) end end
        if self.frames > RenderCapture.SETTLE_FRAMES and self.frames <= RenderCapture.SETTLE_FRAMES + self.moments then
            local moment = self.frames - RenderCapture.SETTLE_FRAMES
            love.graphics.captureScreenshot(function(image_data) self.shots[moment] = image_data end)
        end
        return
    end
    if self.frames ~= RenderCapture.SETTLE_FRAMES then return end
    assert(not next(require("love.render.diorama").lost), "the picture has no place for the hero")
    local dungeon, page = self.scenes[self.at]:match("^dungeon%-(.-)%-?(%d*)$")
    if dungeon then
        self.shots[1] = require("love.app.dungeon_sheet").image(self.app, self.app.filesystem, dungeon, tonumber(page) or 1)
        return
    end
    love.graphics.captureScreenshot(function(image_data) self.shots[self.at] = image_data end)
end

return RenderCapture
