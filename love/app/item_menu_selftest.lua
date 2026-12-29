-- The item page through the shipping App: an item is used from it or put on the C key, one that would do nothing is kept, and the
-- shop's two lines tell what a thing does and how it compares (issue 0285).
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local ItemNotes = require("love.game.item_notes")
local NativeMenuRender = require("love.render.native_menu")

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
    assert(shown().options[1].value == "C key", "C puts nothing on the C key")
    vitals.current_hp = 5
    press(app, "z")
    assert(#menu:entries() == 1 and menu.cursor == 1, "the last Candy stays on the list")
    press(app, "z")
    assert(menu:entries()[1].id == FLAME and shown().options[1].value == "C key", "a thrown book is used up in the menu")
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

-- A finger on a page's name opens it, on a line it brings the hand, and on the line with the hand it chooses.
local function assert_touched(app)
    local menu, original_love = app.player_menu, love
    local WIDTH, HEIGHT = 1080, 2340
    love = setmetatable({ graphics = { getDimensions = function() return WIDTH, HEIGHT end } }, { __index = original_love })
    local function touch(view, wanted)
        local layout, scale = NativeMenuRender.layout(view), 3
        for _, text in ipairs(layout.texts) do
            if text.text == wanted then
                local left = view.at_side and 8 * scale or math.floor((WIDTH - layout.columns * 8 * scale) / 2)
                local top = math.floor((HEIGHT - layout.rows * 8 * scale) / 2)
                assert(app.glass:touch_menu(left + (text.x + 1) * 8 * scale, top + (text.y + 0.5) * 8 * scale), "a finger on " .. wanted .. " does nothing")
                return
            end
        end
        error(wanted .. " is not in the menu")
    end
    menu:open_page(menu.ITEMS)
    local inventory = app.inventory
    local function view() return menu:view(inventory.item_definitions, inventory.spell_definitions, inventory.equipment_definitions) end
    touch(view(), "SYSTEM")
    assert(menu.page == menu.SYSTEM and not menu.at_tabs and menu.cursor == 1)
    touch(view(), "Quit")
    assert(menu:entries()[menu.cursor].operation == "quit" and menu.message == "", "the first touch only brings the hand")
    touch(view(), "Quit")
    app:update(App.FIXED_STEP_SECONDS)
    assert(menu.message:find("quit", 1, true), "a touch where the hand is chooses")
    touch(view(), "OPTIONS")
    touch(view(), "Status bar")
    assert(menu.page == menu.OPTIONS and app.player_menu.seams.options:row(app.settings).label == "Status bar", "the hand is on another row")
    touch(view(), "Status bar")
    app:update(App.FIXED_STEP_SECONDS)
    assert(menu.seams.options.page == "bar", "a touch opens no page of the options")
    assert(not app.glass:touch_menu(1, 1), "beside the window it touches nothing")
    touch(view(), "MAP")
    app:update(App.FIXED_STEP_SECONDS)
    assert(not menu:is_open() and require("love.app.room_flow").script_running(app), "a touch on its name shows the map")
    assert(not app.glass:touch_menu(WIDTH / 2, HEIGHT / 2), "a closed menu takes no touch")
    love = original_love
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    app:update(App.FIXED_STEP_SECONDS)
    assert_items(app)
    assert_notes(app)
    assert_touched(app)
    print("item menu: used from the list, put on the C key, kept when it would do nothing; the shop compares gear with what is worn")
    return true
end

return Selftest
