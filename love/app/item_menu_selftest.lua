-- The item page through the shipping App: an item is used from it or put on the C key, one that would do nothing is kept, and the
-- shop's two lines tell what a thing does and how it compares (issue 0285).
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local ItemNotes = require("love.game.item_notes")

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
    press(app, "x")
end

local function assert_notes(app)
    local inventory = app.inventory
    local function gear(id) return ItemNotes.lines(inventory, { kind = "equipment", id = id }) end
    inventory.equipped_weapon_id, inventory.equipped_helm_id, inventory.equipped_shield_id = 1, 39, 28
    local line, yours = gear(2)
    assert(line == "Attack 8." and yours == "Yours: Broad 4, 4 better.", line .. yours)
    line, yours = gear(40)
    assert(line == "Defence 3." and yours == "Yours: Bronze 2, 1 better.", line .. yours)
    line, yours = gear(29)
    assert(line == "Stops 3 of 8 kinds of blows." and yours == "Yours: Bronze 2, 1 better.", line .. yours)
    assert(select(2, gear(1)) == "You wear this one.")
    line, yours = ItemNotes.lines(inventory, { kind = "item", id = 0x0E })
    assert(line == "Cures poison." and yours == "You have none.")
end

function Selftest.run(filesystem, rom)
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    Activation.finish_story(app)
    app:update(App.FIXED_STEP_SECONDS)
    assert_items(app)
    assert_notes(app)
    print("item menu: used from the list, put on the C key, kept when it would do nothing; the shop compares gear with what is worn")
    return true
end

return Selftest
