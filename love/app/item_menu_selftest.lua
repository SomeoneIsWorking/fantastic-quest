-- The item page through the shipping App: an item is used from it or put on a button, one that would do nothing is kept, and the
-- shop's two lines tell what a thing does and how it compares (issue 0285).
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local BoundButtons = require("love.game.bound_buttons")
local ItemNotes = require("love.game.item_notes")
local NativeMenuRender = require("love.render.native_menu")
local TouchPanel = require("love.app.touch_panel")

local Selftest = {}

local CANDY, FLAME = 0x1D, 0x17

local function press(app, key)
    app:keypressed(key)
    app:update(App.FIXED_STEP_SECONDS)
    app.input:keyreleased(key)
    app:update(App.FIXED_STEP_SECONDS)
end

local function assert_items(app)
    local inventory, vitals, menu = app.inventory, app.player_vitals, app.player_menu
    assert(inventory:give_item(CANDY).ok and inventory:give_item(CANDY).ok and inventory:give_item(FLAME).ok)
    press(app, "m")
    local function shown() return menu:view(inventory.item_definitions, inventory.spell_definitions, inventory.equipment_definitions) end
    assert(shown().message == "Restores 8 HP.", "the menu does not tell what Candy does")
    vitals.current_hp = vitals.max_hp
    press(app, "z")
    assert(shown().message == "HP is full." and menu:entries()[1].amount == 2, "Candy is wasted on a hero in full health")
    vitals.current_hp = 5
    press(app, "z")
    assert(vitals.current_hp == 13 and menu:entries()[1].amount == 1, "Candy used from the menu heals nothing")
    press(app, "c")
    assert(shown().options[1].cap == "1", "C puts nothing on the first button")
    vitals.current_hp = 5
    press(app, "z")
    assert(#menu:entries() == 1 and menu.cursor == 1, "the last Candy stays on the list")
    press(app, "z")
    assert(menu:entries()[1].id == FLAME and #menu:entries() == 1, "a thrown book is used up in the menu")
    press(app, "m")
end

local function assert_notes(app)
    local inventory = app.inventory
    local function gear(id) return ItemNotes.lines(inventory, { kind = "equipment", id = id }) end
    inventory.equipped_weapon_id, inventory.equipped_helm_id, inventory.equipped_shield_id = 1, 39, 28
    -- What is worn and how much better the other is, a shield by the blows it stops.
    for id, says in pairs({ [2] = { "8", "Broad 4", "4 better" }, [40] = { "3", "Bronze 2", "1 better" }, [29] = { "3 of 8", "Bronze 2", "1 better" } }) do
        local own, worn = gear(id)
        assert(own:find(says[1], 1, true) and worn:find(says[2], 1, true) and worn:find(says[3], 1, true), own .. " " .. worn)
    end
    assert(not select(2, gear(1)):find("better") and not select(2, gear(1)):find("worse"), "what is worn is compared with itself")
    assert(ItemNotes.lines(inventory, { kind = "item", id = 0x0E }):find("poison", 1, true), "the shop does not say what an Antidote cures")
end

-- The menu under a finger alone: names, lines and the buttons in its foot do all that keys do, a push of a long list touches nothing, and what
-- cannot be undone is asked first.
local function assert_touched(app)
    local menu, inventory, original_love = app.player_menu, app.inventory, love
    local WIDTH, HEIGHT = 1440, 720
    love = setmetatable({ graphics = setmetatable({ getDimensions = function() return WIDTH, HEIGHT end }, { __index = (original_love or {}).graphics }) }, { __index = original_love })
    local glass = app.glass
    glass.controls.shown = true
    local function place(wanted)
        local view = TouchPanel.menu(app)
        local layout, scale = NativeMenuRender.layout(view), 4
        local left, top = math.floor((WIDTH - layout.columns * 8 * scale) / 2), math.floor((HEIGHT - layout.rows * 8 * scale) / 2)
        for _, plate in ipairs(layout.plates) do
            if plate.label == wanted or plate.sign == wanted then return left + (plate.x + plate.width / 2) * 8 * scale, top + (plate.y + 1) * 8 * scale end
        end
        for _, text in ipairs(layout.texts) do
            if text.text:find(wanted, 1, true) == 1 then return left + (text.x + 1) * 8 * scale, top + (text.y + 0.5) * 8 * scale end
        end
    end
    local function touch(wanted, x, y)
        if not x then x, y = place(wanted) end
        assert(x, wanted .. " is not in the menu")
        glass:pressed(1, x, y)
        glass:released(1)
        app:update(App.FIXED_STEP_SECONDS)
    end
    menu:open_page(menu.SYSTEM)
    inventory.item_slots[1], inventory.item_amounts[1] = CANDY, 2
    app.player_vitals.current_hp = 5
    touch("ITEM")
    local candy = inventory.item_definitions[CANDY].name:gsub("^%s+", ""):gsub("%s+$", "")
    touch(candy)
    touch(candy)
    assert(app.player_vitals.current_hp == 5, "a finger on a Candy eats it unasked")
    touch("Use")
    assert(app.player_vitals.current_hp > 5, "the Use button does nothing")
    touch("2")
    assert(BoundButtons.at(inventory, 2), "the button 2 holds nothing")
    local said
    for _, action in ipairs(menu:actions()) do if action.key == "bound2" then said = action.holds.name end end
    assert(said == candy, "the button 2 does not show the Candy on it")
    touch("SYSTEM")
    local quit_x, quit_y = place("Quit")
    touch("Quit")
    touch("Quit", quit_x, quit_y)
    assert(menu:is_open() and menu:asks(), "quitting is not asked first")
    touch("Back")
    assert(menu:is_open() and not menu:asks(), "Back does not take the question away")
    touch("OPTIONS")
    touch("Controls")
    assert(menu.seams.options.page == "controls", "a touch opens no page of the options")
    local x, y = place("Walk")
    glass:pressed(1, x, y)
    glass:moved(1, x, y - 250)
    glass:released(1)
    app:update(App.FIXED_STEP_SECONDS)
    assert(not place("Save and load") and place("Report a bug"), "a push does not move the list")
    touch("Back")
    assert(menu.seams.options.page == "main" and menu:is_open(), "Back leaves more than the page")
    touch("Close")
    assert(not menu:is_open(), "Close does not close the menu")
    menu:open_page(menu.SYSTEM)
    touch("MAP")
    assert(not menu:is_open() and require("love.app.room_flow").script_running(app), "a touch on its name shows the map")
    glass.controls.shown = false
    love = original_love
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    app:update(App.FIXED_STEP_SECONDS)
    assert_items(app)
    assert_notes(app)
    assert_touched(app)
    print("item menu: used from the list, put on a button, kept when it would do nothing; the shop compares gear with what is worn")
    return true
end

return Selftest
