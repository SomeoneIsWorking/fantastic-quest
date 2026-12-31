-- Composes one diorama frame: the sun's shadows, the table backdrop, the static scene and sprites, all
-- resolved through the active colour scheme, optionally through the tilt-shift lens.
local Diorama = {}
local BedPlace = require("love.render.bed_place")
local BossFigure = require("love.render.boss_figure")
local ContactShadow = require("love.render.contact_shadow")
local BossCamera = require("love.render.boss_camera")
local Doorway = require("love.render.doorway")
local HeroLooks = require("love.render.hero_looks")
local HeroHold = require("love.render.hero_hold")
local IndoorPlace = require("love.render.indoor_place")
local OutdoorPlace = require("love.render.outdoor_place")
local PlayerRender = require("love.render.player")
local Projection = require("love.render.projection")
local QuestBorder = require("love.render.quest_border")
local Shaders = require("love.render.shaders")
local StaticSceneGpu = require("love.render.static_scene_gpu")
local RoundWorld = require("love.world.round_world")
local Shatter = require("love.render.shatter")
local SpellLight = require("love.render.spell_light")
local SpriteGpu = require("love.render.sprite_gpu")
local StageGpu = require("love.render.stage_gpu")
local StageWorkshop = require("love.render.stage_workshop")
local StatusPalette = require("love.render.status_palette")
local SunShadow = require("love.render.sun_shadow")
local TiltShift = require("love.render.tilt_shift")
local WaterRipples = require("love.render.water_ripples")
local WorldMaps = require("love.world.world_maps")

local cached_key, cached_scene
local stage_scenes = {}
-- The stages shown last, newest first: a castle has hundreds of rooms, and only these keep their meshes.
local KEPT, shown = 9, {}
-- A step through a door from room to room slides the frame across, as FFA's screen does: { from, to, since }.
local SLIDE_SECONDS, slide, last_stage = 0.4, nil, nil
local sprite_gpu, contact_shadow, tilt_shift, sun, spell_light, shatter, quest_border, ripples
-- The place that last showed whole, and whether the game waits for one now. A place come to anew shows once all of it is there.
local whole, waits = nil, false
local NEAR = 4

local function scene_for(world, props, art, with_base, tree)
    if not cached_key or cached_key.world ~= world or cached_key.props ~= props or cached_key.art ~= art
        or cached_key.with_base ~= with_base or cached_key.tree ~= tree then
        local replacement = StaticSceneGpu.new(world, props, art, with_base, tree)
        if cached_scene then cached_scene:release() end
        cached_key = { world = world, props = props, art = art, with_base = with_base, tree = tree }
        cached_scene = replacement
    end
    return cached_scene
end

local function stage_scene_for(stage, art, outdoor, settings)
    local cached = stage_scenes[stage]
    if not cached or cached.metatiles ~= art.metatiles then
        if cached then cached.scene:release() end
        cached = { metatiles = art.metatiles, scene = StageGpu.new(stage, art, outdoor) }
        stage_scenes[stage] = cached
    end
    cached.scene:dress(art)
    cached.scene:choose({ ffa_vines = settings:get("ffa_vines"), drawn_fire = settings:get("drawn_fire"), mana_tree = settings:get("mana_tree") })
    -- The open land stays, for one comes back to it all the time.
    if shown[1] ~= stage and (stage.map ~= WorldMaps.START_MAP or stage.indoors or stage.apart) then
        for index = #shown, 1, -1 do if shown[index] == stage then table.remove(shown, index) end end
        table.insert(shown, 1, stage)
        for index = #shown, KEPT + 1, -1 do
            stage_scenes[shown[index]].scene:release()
            stage_scenes[shown[index]], shown[index] = nil, nil
        end
    end
    return cached.scene
end

-- Where a sprite stands: its feet, the position itself on its presentation surface. A billboard's
-- anchor is its bottom centre (love/render/sprite_geometry.lua), as FFA's object Y/X is.
-- In a hand-designed stage that is its 3D place, nil for what stands outside the stage.
function Diorama.sprite_anchor(world, position, stage)
    if stage then return stage:covers(position) and (stage:lift(position) or stage:over(position)) or nil end
    local projected = world:project_position(position) or position
    return { x = projected.x, y = projected.y, z = projected.z }
end

-- A climber is drawn in front of the leaves, which stand out farther from the rock than it hangs: nearer by this much along the
-- camera's line of sight, so it does not move on the screen.
local BEFORE_LEAVES = 0.85
local function before_leaves(anchor)
    local forward = Projection.FORWARD
    return { x = anchor.x, y = anchor.y - forward[2] * BEFORE_LEAVES, z = anchor.z - forward[3] * BEFORE_LEAVES, climbing = true }
end

-- Whether a vine hangs over these feet, whose leaves reach out over them.
local FOOT = 1
local function under_vine(stage, anchor)
    for _, climb in ipairs(stage.climbs or {}) do
        if climb.kind == "vine" and climb.bottom.level == anchor.y and math.abs(anchor.x - climb.x - 0.5) < 1
            and anchor.z >= climb.z + 1 and anchor.z <= climb.z + 1 + climb.depth + FOOT then return true end
    end
    return false
end

-- Who stands on a room's lower edge belongs to it (love/game/playfield.lua), though the line itself is the next room's.
local function own_place(stage, at)
    if not stage or stage:covers(at) then return at end
    return { x = at.x, y = at.y, z = at.z - 1 / 64 }
end

-- Where a jumper's sprite stands and the ground under it. FFA draws a jump as a smaller Y, so the height comes off
-- the position's z first.
local function standing_anchors(world, item, stage, art)
    local height, outdoors = math.max(0, item.jump_height or 0) / 16, art and stage and not stage.indoors
    local position = own_place(stage, height == 0 and item.position
        or { x = item.position.x, y = item.position.y, z = item.position.z + height })
    if height == 0 then
        local anchor = Diorama.sprite_anchor(world, position, stage)
        if anchor and outdoors and not anchor.flying then anchor = OutdoorPlace.anchor(stage, position, anchor) end
        if not anchor then return nil end
        return (anchor.on_vine or stage and not anchor.climbing and under_vine(stage, anchor)) and before_leaves(anchor) or anchor, anchor
    end
    local ground = Diorama.sprite_anchor(world, position, stage)
    if not ground then return nil end
    if outdoors and not ground.flying then
        ground = OutdoorPlace.anchor(stage, position, ground)
    end
    return { x = ground.x, y = ground.y + height * Projection.UPRIGHT, z = ground.z, climbing = ground.climbing }, ground
end

-- The same in the map's live `art`: in a room it stands beside a wall, not half in it, and in a doorway it goes under the arch.
function Diorama.jump_anchors(world, item, stage, art)
    if not (art and stage and stage.indoors) then return standing_anchors(world, item, stage, art) end
    local place = IndoorPlace.position(stage, art, own_place(stage, item.position), item.way)
    local anchor, ground = standing_anchors(world, { position = place, jump_height = item.jump_height }, stage, art)
    if not anchor then return nil end
    if not place.doorway then return BedPlace.rests(item) and BedPlace.lie(stage, art, item.position, anchor) or anchor, ground end
    return { x = anchor.x, y = anchor.y + place.rise, z = anchor.z, doorway = place.doorway }, ground
end

-- The hero is always shown: at a place the picture has nothing for, a fault that each check of this game stops at, he stays where he
-- last was in it, and the place is told once in `lost` and on the console (issue 0289).
local stood
Diorama.lost = {}
function Diorama.hero_anchors(world, player, stage, art)
    local anchor, ground = HeroHold.anchors(world, player, stage, function(position, way)
        return Diorama.jump_anchors(world, setmetatable({ position = position, way = way }, { __index = player }), stage, art)
    end, function(position) return Diorama.sprite_anchor(world, position, stage) end)
    if anchor then
        stood = { world = world, position = player.position, stage = stage }
        return anchor, ground, stage
    end
    local at, room = player.position, world:room_position(player.position) or {}
    local place = string.format("map %02X room (%s,%s) at (%.4f,%.4f,%.4f)", art and art.map or 0, tostring(room.x), tostring(room.z), at.x, at.y, at.z)
    if not Diorama.lost[place] then
        Diorama.lost[place] = true
        print("the picture has no place for the hero on " .. place)
    end
    if stood and stood.world == world then
        anchor, ground = Diorama.jump_anchors(world, { position = stood.position }, stood.stage, art)
        if anchor then return anchor, ground, stood.stage end
    end
    anchor = { x = at.x, y = at.y, z = at.z }
    return anchor, anchor, stage
end

-- A flyer passes over trees and rock, which stand tall here: it is drawn nearer the eye by this much along the line of sight, clear of
-- them and at the same place of the screen. Beside a wall it needs no room.
local FLIER, ABOVE = 3, 4
local function flyer_anchors(world, item, stage)
    local ground = Diorama.sprite_anchor(world, item.position, stage)
    if not ground then return nil end
    local forward, high = Projection.FORWARD, math.max(0, item.jump_height or 0) / 16 * Projection.UPRIGHT
    return { x = ground.x - forward[1] * ABOVE, y = ground.y + high - forward[2] * ABOVE, z = ground.z - forward[3] * ABOVE,
        climbing = ground.climbing }, ground
end

local function flies(item, stage)
    return stage and not stage.indoors and item.default_collision_flags and item.default_collision_flags % 8 == FLIER
end

-- What stands in a frame is gathered first and drawn twice: for its shadow and to be seen. A figure is { item, pose, colors, anchor,
-- foot }: `foot` is where it touches the ground, or would.
local function gather(figures, world, list, colors, anchors, stage, art)
    for _, item in ipairs(list or {}) do
        if item.active ~= false and not item.out_of_view then
            local anchor, ground = (flies(item, stage) and flyer_anchors or Diorama.jump_anchors)(world, item, stage, art)
            if anchor then
                if anchors and not ground.climbing and not ground.flying then anchors[#anchors + 1] = ground end
                figures[#figures + 1] = item.pose
                    and { item = item, pose = item.pose, colors = colors, anchor = anchor, foot = ground } or nil
            end
        end
    end
end

-- What the player holds rises beside it by its pixels above the feet, or lies before it by those below.
local HELD = 1 / 32
function Diorama.held_anchor(player_anchor, held)
    return { x = player_anchor.x + held.x, y = player_anchor.y + math.max(0, -held.z) * Projection.UPRIGHT,
        z = player_anchor.z + math.max(0, held.z) + HELD, over = HELD, doorway = player_anchor.doorway }
end

-- `light` takes the spells' part, or is nil where FFA's own pictures of them are wanted.
local function gather_attacks(figures, world, list, player_anchor, player_ground, colors, stage, art, light, scheme)
    local flying = {}
    for _, item in ipairs(list or {}) do
        local shown = item.spell and light
        if shown and not item.out_of_view then
            local anchor, ground
            if item.held then anchor, ground = Diorama.held_anchor(player_anchor, item.held), player_ground
            else anchor, ground = Diorama.jump_anchors(world, item, stage, art) end
            if anchor then
                light:add(item.spell, anchor, ground)
                if SpellLight.figure(item.spell) then
                    figures[#figures + 1] = { item = item, pose = item.pose, anchor = anchor, foot = ground,
                        colors = StatusPalette.base_colors(scheme:sprite_ramp(SpellLight.NAMES[item.spell.spell])) }
                end
            end
        elseif shown then -- past the picture's edge
        elseif not item.held then
            flying[#flying + 1] = item
        elseif not item.out_of_view and item.pose then
            figures[#figures + 1] = { item = item, pose = item.pose, colors = colors, foot = player_ground,
                anchor = Diorama.held_anchor(player_anchor, item.held) }
        end
    end
    gather(figures, world, flying, colors, nil, stage, art)
end

local function gather_sparks(world, sparks, player_anchor, stage, light)
    for _, spark in ipairs(sparks and sparks.sparks or {}) do
        if not spark.anchor then
            spark.anchor = spark.held and Diorama.held_anchor(player_anchor, spark.held) or Diorama.sprite_anchor(world, spark.position, stage) or false
        end
        if spark.anchor then light:mote(spark, spark.anchor, (sparks.clock - spark.born) / sparks.LIFE) end
    end
end

-- The blows that show now go to the light; answers the fallen, whose pieces are still about.
local function gather_blows(world, blows, stage, light, figures)
    local fallen, stands = {}, {}
    for _, figure in ipairs(blows and figures or {}) do stands[figure.item] = figure.anchor end
    for _, event in ipairs(blows and blows.events or {}) do
        event.anchor = event.anchor or stands[event.item] or event.item.stood or Diorama.sprite_anchor(world, event.position, stage)
        event.age = (blows.clock - event.born) / 60
        if event.anchor then
            light:blow(event, event.anchor, event.age)
            if event.kind == "death" then fallen[#fallen + 1] = event end
        end
    end
    return fallen
end

-- A struck figure is white for a moment and shakes.
local function reel(figures, blows, ramp)
    for _, figure in ipairs(blows and figures or {}) do
        local white, aside = blows:reeling(figure.item)
        if white then figure.colors = StatusPalette.base_colors(StatusPalette.glare(ramp)) end
        if aside ~= 0 then figure.anchor = { x = figure.anchor.x + aside, y = figure.anchor.y, z = figure.anchor.z } end
    end
end

local function gather_boss(figures, world, runtime, colors, anchors, stage)
    local sprites, feet = BossFigure.layout(runtime,
        function(position) return Diorama.sprite_anchor(world, position, stage) end)
    for _, sprite in ipairs(sprites) do
        sprite.colors = colors
        if runtime.since then sprite.item.stood = sprite.anchor end -- where its pieces fly from when it is gone
        figures[#figures + 1] = sprite
    end
    for _, anchor in ipairs(feet) do anchors[#anchors + 1] = anchor end
end

-- A hand-designed room no larger than FFA's screen is shown whole and still, its far wall just under the status bar.
local ROOM_WIDTH, ROOM_DEPTH, ROOM_FOCUS = 10, 8, 3.2
function Diorama.focus(stage, anchor)
    if stage and stage.indoors and stage.x1 - stage.x0 <= ROOM_WIDTH and stage.z1 - stage.z0 <= ROOM_DEPTH then
        return { x = (stage.x0 + stage.x1) / 2, y = 0, z = stage.z0 + ROOM_FOCUS }
    end
    return anchor
end

local boss_camera = BossCamera.new()
-- How far down the picture the hero's feet are, from 0 to 1; nil where no world shows.
local hero_height

-- Whether two rooms lie side by side.
local function neighbours(one, other)
    if not (one and other and one ~= other and one.indoors and other.indoors and one.map == other.map) then return false end
    local across, down = math.abs(one.x0 - other.x0), math.abs(one.z0 - other.z0)
    return across == ROOM_WIDTH and down == 0 or across == 0 and down == ROOM_DEPTH
end

-- The frame's middle, on its way from the room just left; the second result is that room while it still shows.
function Diorama.sliding_focus(stage, anchor, now)
    if stage ~= last_stage then
        slide = neighbours(last_stage, stage) and { from = last_stage, since = now } or nil
        last_stage = stage
    end
    local focus = Diorama.focus(stage, anchor)
    if not slide then return focus end
    local along = (now - slide.since) / SLIDE_SECONDS
    if along >= 1 or along < 0 then
        slide = nil
        return focus
    end
    local from = Diorama.focus(slide.from, anchor)
    along = along * along * (3 - 2 * along)
    return { x = from.x + (focus.x - from.x) * along, y = 0, z = from.z + (focus.z - from.z) * along }, slide.from
end

-- Has a place built that shows soon, while something else covers the screen. `position` is where the hero will stand.
function Diorama.prepare(world, position, art, outdoor, settings, width, height)
    local stage = world:stage_at(position)
    local anchor = stage and Diorama.sprite_anchor(world, position, stage)
    if not anchor or not love.thread then return end
    StageWorkshop.collect()
    local scene = stage_scene_for(stage, art, outdoor, settings)
    local light = (stage.indoors or stage.gloom) and SunShadow.INDOORS or SunShadow.OUTDOORS
    scene:look(Projection.new(Diorama.focus(stage, anchor), width, height, scene.depth_extent), nil, light, {})
    scene:work_ahead()
end

-- The rooms beside a dungeon's are built before one steps over.
local function look_ahead(world, stage, art, outdoor, settings)
    for _, other in ipairs(world.stages) do
        if neighbours(stage, other) and not stage_scenes[other] then
            stage_scene_for(other, art, outdoor, settings)
            stage_scene_for(stage, art, outdoor, settings)
            return
        end
    end
    for _, other in ipairs(world.stages) do
        local cached = neighbours(stage, other) and stage_scenes[other]
        if cached then
            cached.scene:dress(art)
            for _, chunk in ipairs(cached.scene.chunks) do cached.scene:ready(chunk, true) end
        end
    end
end

-- `presentation` holds the overworld's art (`outdoor_art`), the active colour scheme, the settings (tilt_shift, contact_shadows,
-- diorama_base, ffa_vines, drawn_fire, mana_tree, hero), the voxel tree standing where AoM has trees, the boss being fought, the player's attack objects, which part of the
-- screen's rows it is drawn in (`scale`), the ways out that would cancel a quest (`quest_exits`), the place the camera stays at while the player leaves it (`watched`) and the camera's `lean` (love/render/projection.lua).
function Diorama.draw(world, player, width, height, props, actors, projectiles, chests, art, visual_effects,
    presentation)
    local scheme, settings = presentation.scheme, presentation.settings
    local stage = art and world:stage_at(player.position) or nil
    local player_anchor, player_ground
    player_anchor, player_ground, stage = Diorama.hero_anchors(world, player, stage, art)
    local map = art and art.map or 0
    -- bank00 setDarkGraphicEffect writes one palette register per DMG surface from the player's
    -- authoritative status byte, so both surfaces resolve here, once per frame.
    local dark = PlayerRender.dark_active(player)
    local registers = PlayerRender.palette(player.poses)
    local background_shades = dark and StatusPalette.background(registers, true).shades or StatusPalette.BASE.shades
    local player_colors = StatusPalette.object_colors(registers, dark, scheme:sprite_ramp("player"))
    local npc_colors = StatusPalette.base_colors(scheme:sprite_ramp("npc"))
    local projectile_colors = StatusPalette.base_colors(scheme:sprite_ramp("projectile"))
    local base_ramp = scheme:base_ramp()
    local scene = stage and stage_scene_for(stage, art, presentation.outdoor_art, settings)
        or scene_for(world, props, art, settings:get("diorama_base"), presentation.tree)
    local now = love.timer and love.timer.getTime() or 0
    local watched, watched_ground = presentation.watched or player.position, player_ground
    if presentation.watched then watched_ground = select(2, Diorama.jump_anchors(world, { position = watched }, stage, art)) end
    local focus, leaving = Diorama.sliding_focus(stage, watched_ground.place or watched_ground, now)
    if stage and not stage.indoors then focus = boss_camera:focus(focus, watched, presentation.boss ~= nil, now) end
    leaving = not presentation.view and leaving and stage_scenes[leaving] or nil
    StageWorkshop.collect()
    local projection = Projection.new(presentation.view or focus, width, height,
        scene.depth_extent + (presentation.view and presentation.view.height or 0), presentation.view, presentation.lean)
    local _, hero_y = projection:screen(player_ground)
    hero_height = hero_y / projection.height
    local copies = stage and world.round and not stage.indoors and RoundWorld.copies(player.position) or nil
    local anchors, figures = {}, {}
    if not player_ground.climbing and not player_ground.flying then anchors[1] = player_ground end
    gather(figures, world, actors, npc_colors, anchors, stage, art)
    -- Whom the land hides is seen as an outline, like the hero; indoors a counter hides its keeper's legs, and may.
    local outlined = stage and not stage.indoors and #figures or 0
    gather(figures, world, chests, npc_colors, anchors, stage, art)
    if presentation.boss then
        gather_boss(figures, world, presentation.blows and presentation.blows:shown_boss(presentation.boss) or presentation.boss,
            StatusPalette.object_colors(registers, false, scheme:sprite_ramp("npc")), anchors, stage)
    end
    gather(figures, world, projectiles, projectile_colors, nil, stage, art)
    spell_light = spell_light or SpellLight.new()
    spell_light:begin(projection)
    local light = not settings:get("drawn_spells") and spell_light or nil
    if light then gather_sparks(world, presentation.sparks, player_anchor, stage, light) end
    local fallen = gather_blows(world, presentation.blows, stage, spell_light, figures)
    reel(figures, presentation.blows, scheme:sprite_ramp("npc"))
    gather_attacks(figures, world, presentation.attacks, player_anchor, player_ground, projectile_colors, stage, art, light, scheme)
    local pose = PlayerRender.pose(HeroLooks.poses(player.poses, settings:get("hero")), BedPlace.sleeper(player, player_anchor))
    local shows = pose and not PlayerRender.hidden(player)
    if shows then
        local inks = scheme.mode ~= "gb" and not dark
        if presentation.blows then
            local ramp, white, aside, pale = scheme:sprite_ramp("player"), presentation.blows:hero()
            if white or pale then player_colors = StatusPalette.base_colors((white and StatusPalette.glare or StatusPalette.pale)(ramp)) inks = false end
            if aside ~= 0 then player_anchor = { x = player_anchor.x + aside, y = player_anchor.y, z = player_anchor.z } end
        end
        player_colors = HeroLooks.colors(pose, player_colors, inks)
        figures[#figures + 1] = { item = player, pose = pose, colors = player_colors, anchor = player_anchor, foot = player_ground }
    end
    if not sprite_gpu then sprite_gpu = SpriteGpu.new() end
    sprite_gpu:begin_frame()
    if stage then
        if not sun then sun = SunShadow.new() end
        scene:fell(presentation.felling and presentation.felling.falling or {})
        sun:over({ scene, leaving and leaving.scene }, projection, copies, scheme, background_shades, settings:get("contact_shadows")
            and function(light, matrix)
                for _, figure in ipairs(figures) do sprite_gpu:cast(figure, light, matrix) end
            end or nil)
        waits = scene.missing > 0
        if waits and leaving then slide.since = now
        elseif waits and not (whole and whole.stage == stage and math.abs(whole.x - focus.x) + math.abs(whole.z - focus.z) < NEAR) then
            love.graphics.clear(0, 0, 0, 1)
            sprite_gpu:end_frame()
            return
        else whole = { stage = stage, x = focus.x, z = focus.z } end
        if not waits then look_ahead(world, stage, art, presentation.outdoor_art, settings) end
    end
    local wet = stage and presentation.water
    local function draw_world()
        -- A room is a lit place in the dark, and so are drains under the ground; a land lies on its table.
        local buried = stage and (stage.indoors or stage.gloom)
        local round, dim = base_ramp[buried and 4 or 2], buried and 0.55 or 1
        love.graphics.clear(round[1] * dim, round[2] * dim, round[3] * dim, 1, true, 1)
        if stage then
            scene:draw(scheme, background_shades, sun)
            if leaving then leaving.scene:draw(scheme, background_shades, sun) end
        else
            scene:draw(projection, scheme, background_shades)
        end
        if stage and presentation.quest_exits then
            quest_border = quest_border or QuestBorder.new()
            quest_border:draw(presentation.quest_exits, stage, function(position)
                -- The far wall hides the ground of its own doorway: the light lies before the wall instead.
                if stage.indoors and Doorway.passing(stage, art, position.x, position) then position.z = position.z + 1 + Doorway.BEFORE end
                position.y = world:floor_at(position)
                return position.y and select(2, Diorama.jump_anchors(world, { position = position }, stage, art))
            end, projection, scheme:sprite_ramp("lightning"), player_anchor, now)
        end
        if wet then
            ripples = ripples or WaterRipples.new()
            ripples:gather(presentation.water, scene:ramp(scheme, WaterRipples.class(stage), background_shades))
            ripples:lying(projection)
        end
        sprite_gpu:under(stage and sun or nil)
        -- Between two rooms the wall of the one ahead passes over the hero, which is a way through and no hiding place.
        local lined = shows and stage and not leaving
        local function outline_hero() sprite_gpu:draw_behind(player, pose, player_anchor, projection, player_colors) end
        -- Before the figures, so that none shows through another.
        for index = 1, outlined do
            local figure = figures[index]
            sprite_gpu:draw_behind(figure.item, figure.pose, figure.anchor, projection, figure.colors)
        end
        if lined and not presentation.boss then outline_hero() end
        for _, figure in ipairs(Doorway.order(figures)) do
            sprite_gpu:draw(figure.item, figure.pose, figure.anchor, projection, figure.colors)
        end
        -- Only a boss is large enough to hide the whole of him.
        if lined and presentation.boss then outline_hero() end
        if not pose then
            local px, py = projection:screen(player_anchor)
            PlayerRender.draw_fallback(player, px, py, projection.scale)
        end
        sprite_gpu:end_frame()
        if #fallen > 0 then
            shatter = shatter or Shatter.new()
            for _, event in ipairs(fallen) do
                shatter:draw(event, npc_colors, event.anchor, event.age, projection, scheme:sprite_ramp("npc")[1])
            end
        end
        if wet then ripples:flying(projection) end
        if spell_light.count > 0 then spell_light:draw(scheme:spell_ramps(), scheme.mode == "gb") end
        if not stage and settings:get("contact_shadows") then
            if not contact_shadow then contact_shadow = ContactShadow.new() end
            contact_shadow:draw(anchors, projection, base_ramp[4])
        end
    end
    local shake = visual_effects and visual_effects:shake_offset() or 0
    if shake ~= 0 then
        love.graphics.push()
        love.graphics.translate(shake, 0)
    end
    local blurs, scale = settings:get("tilt_shift") and (not presentation.view or presentation.view.blur), presentation.scale or 1
    if blurs or scale < 1 or presentation.lean then
        if not tilt_shift then tilt_shift = TiltShift.new() end
        tilt_shift:draw(math.ceil(width * scale), math.ceil(height * scale), Projection.CENTRE_HEIGHT, draw_world, width, height, blurs)
    else
        draw_world()
    end
    if shake ~= 0 then love.graphics.pop() end
end

-- Has the hands ready that build what is shown, from the player's ROM.
function Diorama.open(rom, maps)
    if love and love.thread then StageWorkshop.open(rom, maps) end
end

-- Has them read ahead while the title screen shows.
function Diorama.read_ahead() StageWorkshop.begin() end

-- Whether nothing of the world has been shown yet and it is still being built: a start that goes straight back into the game.
function Diorama.blank() return waits and not whole end

-- Whether what the last frame had to show was still being built: the game stands still till then.
function Diorama.waits() return waits end
function Diorama.rest() waits, hero_height = false, nil end

function Diorama.hero_height() return hero_height end

function Diorama.release()
    if cached_scene then cached_scene:release() end
    for _, cached in pairs(stage_scenes) do cached.scene:release() end
    stage_scenes, shown, slide, last_stage = {}, {}, nil, nil
    boss_camera, whole, waits = BossCamera.new(), nil, false
    if sprite_gpu then sprite_gpu:release() end
    if contact_shadow then contact_shadow:release() end
    if tilt_shift then tilt_shift:release() end
    if spell_light then spell_light:release() end
    if ripples then ripples:release() end
    if quest_border then quest_border:release() end
    quest_border = nil
    if shatter then shatter:release() end
    if sun then sun:release() end
    Shaders.release()
    StageWorkshop.close()
    cached_key, cached_scene, sprite_gpu, contact_shadow, tilt_shift, sun, spell_light, shatter, ripples = nil, nil, nil, nil, nil, nil, nil, nil, nil
end

return Diorama
