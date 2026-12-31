-- Draws one host frame from the App's state: the error panel, the ROM setup, the title screen, or the
-- session (diorama or offstage frame) under its HUD, status window, message, level-up, menu, shop and
-- story overlay. It reads state and mutates no gameplay owner.
local AttackView = require("love.app.attack_view")
local PlayerAttack = require("love.app.player_attack")
local Diorama = require("love.render.diorama")
local StatusPalette = require("love.render.status_palette")
local LevelUpRender = require("love.render.level_up")
local NameEntryRender = require("love.render.name_entry")
local MapOverview = require("love.app.map_overview")
local MapOverviewRender = require("love.render.map_overview")
local MessageRender = require("love.render.message")
local MinimalHud = require("love.render.minimal_hud")
local HeroPortrait = require("love.render.hero_portrait")
local NativeMenuRender = require("love.render.native_menu")
local ButtonNames = require("love.button_names")
local EquippedHud = require("love.render.equipped_hud")
local OptionsMenu = require("love.app.options_menu")
local Pace = require("love.app.pace")
local PictureRoom = require("love.app.picture_room")
local Opening = require("love.app.opening")
local OffstageRender = require("love.render.offstage")
local QuestBorder = require("love.app.quest_border")
local RomSetupRender = require("love.render.rom_setup")
local Shaders = require("love.render.shaders")
local BoundButtons = require("love.game.bound_buttons")
local BoundButtonsRender = require("love.render.bound_buttons")
local PlayerStatus = require("love.game.player_status")
local StatusRender = require("love.render.status")
local StatusHud = require("love.render.status_hud")
local TitleArtRender = require("love.render.title_art")
local TouchPanel = require("love.app.touch_panel")
local ThingArt = require("love.render.thing_art")
local TouchControlsRender = require("love.render.touch_controls")
local QuickWheelRender = require("love.render.quick_wheel")
local WorldMaps = require("love.world.world_maps")
local Window = require("love.render.ffa_window")

local FrameView = {}
local minimal = MinimalHud.new()

-- Beside the gear where there are buttons on the glass.
local function draw_minimal(app, height)
    local left, top = love.window.getSafeArea()
    if app.glass.controls.shown then left = left + 2 * app.glass:layout().unit end
    local view, scheme = MinimalHud.view(app), app:colour_scheme()
    minimal:step(view, love.timer.getDelta(), app.player_menu:is_open() and not app.options_menu:is_open() or app.shop_window:view().open == true,
        { hp = app.settings:get("hud_vitals_stay"), mana = app.settings:get("hud_vitals_stay"), experience = app.settings:get("hud_experience_stays") })
    minimal:draw(view, left, top, height, app.hud_font, scheme:hud_ramp(), scheme.mode ~= "gb")
end

-- What the hero has in hand, under the minimal status bar and while the buttons are the hero's.
local function equipped_view(app)
    if app.settings:get("hud") ~= "minimal" and not app.glass.controls.shown or app.glass:in_menus() then return {} end
    return EquippedHud.view(app.inventory, app.player_mana.current_mana, not app.player_status:has(PlayerStatus.MOOGLE))
end

local function draw_equipped(app, height)
    if app.glass.controls.shown then return end
    local left, top, wide, high = love.window.getSafeArea()
    local hand = app.glass:hand()
    EquippedHud.draw(equipped_view(app), function(key) return ButtonNames.of_key(key, hand) end, left + wide, top + high, height, app.hud_font,
        minimal:letters(app.hud_font, app:colour_scheme():hud_ramp()))
end

local function bound_view(app)
    return BoundButtons.view(app.inventory, app.player_mana.current_mana, not app.player_status:has(PlayerStatus.MOOGLE))
end

-- Under the status bar where that reaches the right edge. On the glass they are among its buttons.
local function draw_bound(app, width, height)
    if app.glass.controls.shown or app.player_menu:is_open() or app.shop_window:view().open then return end
    local left, top, wide = love.window.getSafeArea()
    local under = app.settings:get("hud") == "ffa" and StatusHud.foot(width, height, BoundButtonsRender.room(height)) or 0
    BoundButtonsRender.draw(bound_view(app), app.glass:bound_names(), app.bound_notice, left + wide, math.max(top, under), height, app.hud_font)
end

local function draw_title(app, width, height)
    local title = TouchPanel.title(app)
    if title.note == "" then title.note = app.options_menu.update:news() or "" end
    local ramp = app:colour_scheme():hud_ramp()
    app.hud_font:set_colors(StatusPalette.base_colors(ramp))
    if title.art then
        if not app.title_art then app.title_art = assert(TitleArtRender.new(title.art)) end
        app.title_art:draw(title, width, height, app.hud_font, ramp, app.glass.controls.held)
    else
        -- A refused decode has the bare list, no other logo.
        love.graphics.clear(0.035, 0.047, 0.075, 1)
        NativeMenuRender.draw(title, width, height, app.hud_font, app.glass.controls.held)
    end
end

-- A menu, and beside the choice of the hero's look the hero.
local function draw_menu(app, view, width, height)
    local menu = NativeMenuRender.draw(view, width, height, app.hud_font, app.glass.controls.held)
    if view.shows == "hero" then HeroPortrait.draw(app.player_poses, app:colour_scheme(), app.settings:get("hero"), menu, width, app.hud_font) end
end

-- While a phone builds the place the player comes back to, a word in place of the buttons, unless it takes no time at all.
local SOON, LOADING, blank_since = 0.25, "Loading", nil
local function draw_blank(app, width, height)
    local now = love.timer.getTime()
    blank_since = blank_since or now
    Shaders.warm()
    if now - blank_since < SOON then return end
    local scale, ramp = math.max(1, math.floor(height / 160)), app:colour_scheme():hud_ramp()
    app.hud_font:set_colors(StatusPalette.base_colors({ ramp[4], ramp[3], ramp[2], ramp[1] })) -- light on the dark
    assert(app.hud_font:draw_text(LOADING, math.floor((width - #LOADING * 8 * scale) / 2), math.floor(height / 2), scale))
end

local function draw_session(app, width, height)
    local offstage = app.room_session and app.room_session:offstage()
    local effects = app.room_story_visual_effects
    local letterboxed = effects and effects.letterbox
    Diorama.rest()
    if offstage and app.picture_room then
        if PictureRoom.draw(app, width, height) then
            if letterboxed then effects:draw_letterbox(width, height) end
            if effects then effects:draw_overlay(width, height) end
            return
        end
    elseif offstage then
        OffstageRender.draw(offstage, width, height)
    elseif app.curtain or app.name_entry then
        love.graphics.clear(0, 0, 0, 1)
        -- The names are asked for before the arena shows.
        if app.name_entry then
            local arena = app.world_maps:entry(Opening.ARENA.map)
            local middle = arena and Opening.middle(arena.world)
            if middle then Diorama.prepare(arena.world, middle, arena.room_art_runtime:current(), app.world_maps:entry(WorldMaps.START_MAP).room_art_runtime.base,
                app.settings, width, height) end
        end
    else
        local actors = app.actors
        if app.pursuit then
            actors = { app.pursuit.figure }
            for _, actor in ipairs(app.actors) do actors[#actors + 1] = actor end
        end
        Diorama.draw(app.world, app.simulation, width, height, app.props, actors,
            app.projectile_runtime.projectiles, app.chests, app.room_art_runtime:current(),
            app.room_story_visual_effects, { scheme = app:colour_scheme(), settings = app.settings,
                tree = app.world_maps.tree, watched = PlayerAttack.watched(app), boss = app.boss_fight and app.boss_fight.runtime,
                attacks = AttackView.list(app), sparks = app.spell_sparks, blows = app.blow_effects, water = app.water_effects, felling = app.tree_felling, view = app.whole_view, scale = not app.whole_view and Pace.scale(height) or 1,
                lean = app.settings:get("camera_lean") and app.camera_lean:angles() or nil,
                quest_exits = QuestBorder.view(app, love.timer.getTime()),
                outdoor_art = app.world_maps:entry(WorldMaps.START_MAP).room_art_runtime.base })
        if Diorama.blank() then return draw_blank(app, width, height) end
        blank_since = nil
    end
    if app.map_overview then
        MapOverviewRender.draw(app.map_overview.picture, MapOverview.marker_shown(app.map_overview),
            app:colour_scheme():hud_ramp(), width, height)
        if app.room_story_visual_effects then app.room_story_visual_effects:draw_overlay(width, height) end
        return
    end
    -- A capture of a whole place is the place alone.
    if app.whole_view then return end
    app.hud_font:set_colors(StatusPalette.base_colors(app:colour_scheme():hud_ramp()))
    if letterboxed then
        effects:draw_letterbox(width, height)
    elseif app.settings:get("hud") == "minimal" then
        draw_minimal(app, height)
        draw_equipped(app, height)
    else
        local hud_drawn, hud_error = app.status_hud:draw({ hp = app.player_vitals.current_hp,
            mana = app.player_mana.current_mana, money = app.progression.money,
            will_charge = app.will_charge.charge }, width, height)
        assert(hud_drawn, hud_error)
    end
    if not letterboxed then draw_bound(app, width, height) end
    StatusRender.draw(app.status_infliction:view(), width, height, app.hud_font)
    MessageRender.draw(app.message_controller:view(), width, height, app.hud_font, Diorama.hero_height())
    if app.level_up then
        LevelUpRender.draw(app.level_up:view(app.player_stats.values), width, height, app.hud_font, app.player_stats.values,
            { hp = app.player_vitals.current_hp, max_hp = app.player_vitals.max_hp, mp = app.player_mana.current_mana,
                max_mp = app.player_mana.max_mana, ap = app.player_combat.total_ap, dp = app.player_combat.total_dp,
                gp = app.progression.money })
    end
    -- The options stand at the side and leave the picture they change in view.
    if not app.options_menu:is_open() then
        draw_menu(app, (TouchPanel.menu(app)), width, height)
    end
    draw_menu(app, (TouchPanel.shop(app)), width, height)
    QuickWheelRender.draw(app.quick_wheel:view(), width, height, app.hud_font, minimal:letters(app.hud_font, app:colour_scheme():hud_ramp()))
    Window.show_hand(app.options_menu:is_open())
    if app.curtain then
        love.graphics.setColor(0, 0, 0, 1)
        love.graphics.rectangle("fill", 0, 0, width, height)
    end
    if app.name_entry then
        NameEntryRender.draw(app.name_entry:view(), width, height, app.hud_font, app.glass.controls.held)
        Window.show_hand(app.options_menu:is_open())
    end
    if app.room_story_visual_effects then
        if app.room_story_visual_effects then app.room_story_visual_effects:draw_overlay(width, height) end
    end
end

function FrameView.draw(app)
    local width, height = love.graphics.getDimensions()
    -- What the last frame drew last, a menu's text, would tint this one.
    love.graphics.setColor(1, 1, 1, 1)
    if app.error_message then
        love.graphics.clear(0.035, 0.047, 0.075, 1)
        love.graphics.setColor(1, 0.45, 0.4, 1)
        love.graphics.printf("The game could not be read:\n" .. tostring(app.error_message),
            32, height * 0.4, width - 64, "center")
        return
    end
    if not app.rom_ready then
        RomSetupRender.draw(app.rom_setup:view(), width, height)
        return
    end
    -- A hand on the glass or at a controller has no Z and X.
    NativeMenuRender.hand, OptionsMenu.pad_kind = app.glass:hand(), ButtonNames.kind(app.glass.pad_type)
    ThingArt.coloured = app:colour_scheme().mode ~= "gb"
    -- The title screen is the whole presentation until there is a session to draw, and the session
    -- cannot exist without a decision, so the gameplay view is unreachable from here.
    if not app.simulation then
        draw_title(app, width, height)
        Window.show_hand(app.options_menu:is_open())
        Shaders.warm()
        Diorama.read_ahead()
    else
        draw_session(app, width, height)
    end
    draw_menu(app, (TouchPanel.options(app)), width, height)
    Window.show_hand()
    if app.glass.controls.shown and not app.glass:in_menus() and not (app.simulation and Diorama.blank()) then
        TouchControlsRender.draw(app.glass.controls, (app.glass:layout()), app.simulation and { view = bound_view(app), notice = app.bound_notice, font = app.hud_font, equipped = equipped_view(app),
            write = minimal:letters(app.hud_font, app:colour_scheme():hud_ramp()) })
    end
end

return FrameView
