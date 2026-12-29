-- Items and spells on buttons of their own (plan 0297) through the shipping App: put, moved, changed about and taken off in the menu, used in play by
-- the menu's rules, kept when none is left, chosen anew in the options, pressed on a controller and on the glass, and saved with the game.
local Activation = require("love.app.room_story_activation_selftest")
local App = require("love.app")
local BoundButtons = require("love.game.bound_buttons")
local Input = require("love.input")
local SaveCodec = require("love.game.save_codec")
local Settings = require("love.app.settings")
local SessionLifecycle = require("love.app.session_lifecycle")
local SaveResume = require("love.app.save_resume")
local SessionSnapshot = require("love.game.session_snapshot")
local TouchControls = require("love.app.touch_controls")

local Selftest = {}

local CANDY, ETHER, FLAME, CURE, FIRE = 0x1D, 0x0B, 0x17, 1, 5

local function press(app, key)
    app:keypressed(key)
    app:update(App.FIXED_STEP_SECONDS)
    app.input:keyreleased(key)
    app:update(App.FIXED_STEP_SECONDS)
end

local function rest(app)
    for _ = 1, 700 do
        if app.attack.state == 0 and not app.attack_runtime:is_active() then return end
        app:update(App.FIXED_STEP_SECONDS)
    end
    error("what the button began does not end")
end

local function assert_menu(app)
    local inventory, menu = app.inventory, app.player_menu
    for _, id in ipairs({ CANDY, CANDY, ETHER, FLAME }) do assert(inventory:give_item(id).ok) end
    assert(inventory:give_magic(CURE).added and inventory:give_magic(FIRE).added)
    local hand = inventory.equipped_item_id
    press(app, "m")
    local function on(index) local _, id = BoundButtons.at(inventory, index) return id end
    press(app, "1")
    assert(on(1) == CANDY, "1 does not take what the hand is on")
    press(app, "down")
    press(app, "2")
    assert(on(2) == ETHER)
    press(app, "1")
    assert(on(1) == ETHER and on(2) == CANDY, "two buttons do not change places")
    press(app, "3")
    assert(on(3) == ETHER and not on(1), "a thing stays on its old button")
    press(app, "3")
    assert(not on(3), "the same button again does not take it off")
    press(app, "1")
    press(app, "down")
    press(app, "4")
    assert(on(4) == FLAME)
    local view = menu:view(inventory.item_definitions, inventory.spell_definitions, inventory.equipment_definitions)
    assert(view.options[1].cap == "2" and view.options[2].cap == "1" and view.options[3].cap == "4" and view.hint_more:find("1 2 3 4"),
        "the menu does not show the buttons")
    press(app, "x")
    press(app, "3")
    assert(not on(3), "a button takes something with the hand at the pages' names")
    menu:open_page(menu.MAGIC)
    press(app, "3")
    assert(BoundButtons.at(inventory, 3) == "spell" and on(3) == CURE)
    menu:open_page(menu.EQUIPMENT)
    press(app, "2")
    assert(on(2) == CANDY, "gear goes on a button")
    press(app, "m")
    assert(inventory.equipped_item_id == hand, "the C key's item changes with the buttons")
end

local function assert_play(app)
    local inventory, vitals, mana = app.inventory, app.player_vitals, app.player_mana
    vitals.current_hp = vitals.max_hp
    press(app, "2")
    assert(BoundButtons.count(inventory, CANDY) == 2 and app.bound_notice.text == "HP is full.", "Candy is wasted on a hero in full health")
    for left = 1, 0, -1 do
        vitals.current_hp = 5
        press(app, "2")
        rest(app)
        assert(vitals.current_hp > 5 and BoundButtons.count(inventory, CANDY) == left, "the button uses no Candy")
    end
    vitals.current_hp = 5
    press(app, "2")
    assert(vitals.current_hp == 5 and app.bound_notice.text == "None left." and BoundButtons.at(inventory, 2) == "item", "the button forgets what it held")
    local view = BoundButtons.view(inventory, mana.current_mana, true)
    assert(#view == 4 and view[2].note == "x0" and not view[2].ready and view[1].ready, "an empty one looks usable")

    mana.current_mana = 0
    press(app, "3")
    assert(vitals.current_hp == 5 and app.bound_notice.text == "Not enough MP.")
    mana.current_mana = mana.max_mana
    press(app, "3")
    assert(vitals.current_hp > 5 and mana.current_mana < mana.max_mana, "the button casts no Cure")
    rest(app)
    -- What is thrown goes by its own number, not by the one in hand.
    local books = BoundButtons.count(inventory, FLAME)
    press(app, "4")
    assert(BoundButtons.count(inventory, FLAME) == books - 1, "the button throws no Flame")
    rest(app)
    for _ = 1, 100 do app:update(App.FIXED_STEP_SECONDS) end
    assert(app.bound_notice == nil, "a notice stays for good")
end

local function assert_chosen(app)
    local settings, inventory = app.settings, app.inventory
    assert(settings:toggle("bound_key_2") == "5", "a key two buttons would share is offered")
    assert(settings:toggle("bound_key_2", true) == "2")
    settings:toggle("bound_key_2")
    app.player_vitals.current_hp = 5
    assert(inventory:give_item(CANDY).ok)
    press(app, "2")
    assert(app.player_vitals.current_hp == 5, "the old key still works")
    press(app, "5")
    assert(app.player_vitals.current_hp > 5, "the new key does not work")
    settings:toggle("bound_key_2", true)
    for index, bit in ipairs(Input.BOUND) do
        local key = Input.pad_key(settings:get("bound_pad_" .. index))
        app.input:keypressed(key)
        assert(app.input:is_held(bit), "a controller's button does nothing")
        app.input:keyreleased(key)
        app.input:settle()
        app.input:consume_frame()
        app.input:settle()
        assert(not app.input:is_held(bit))
    end
    app.input:stick("triggerright", 1)
    assert(app.input:is_held(Input.BOUND[1]), "the right trigger does nothing")
    app.input:consume_frame()
    app.input:stick("triggerright", 0)
    app.input:settle()
    assert(app.input.held_buttons == 0)
    assert(table.concat(app.input:bound_names(require("love.button_names").of_pad), " ") == "RT LS RS P1" and table.concat(app.input:bound_names(), " ") == "1 2 3 4")
end

-- No button lies on another, on a phone held either way and on a tablet.
local function assert_glass()
    for _, screen in ipairs({ { 2340, 1080, 2.75 }, { 1080, 2340, 2.75 }, { 2800, 1840, 2.2 }, { 1280, 720, 1 } }) do
        for _, menus in ipairs({ false, true }) do
            local layout = TouchControls.layout(screen[1], screen[2], nil, screen[3], menus, menus, { 1, 2, 3, 4 })
            local round, count = { layout.pad }, 0
            for _, button in ipairs(layout.buttons) do
                round[#round + 1] = button
                if button.bound then count = count + 1 end
                assert(button.x > button.size and button.x < screen[1] - button.size and button.y > button.size, "a button leaves the screen")
            end
            assert(count == 4)
            for one = 1, #round do
                for other = one + 1, #round do
                    local a, b = round[one], round[other]
                    assert(math.sqrt((a.x - b.x) ^ 2 + (a.y - b.y) ^ 2) >= (a.size + b.size) * 0.95,
                        string.format("%s lies on %s at %dx%d", tostring(a.key), tostring(b.key), screen[1], screen[2]))
                end
            end
        end
    end
end

local function assert_saved(app)
    local inventory = app.inventory
    local kept = table.concat(inventory.bound, ",")
    local encoded = SaveCodec.encode(assert(SessionSnapshot.capture(app, SaveResume.capture(app)).snapshot), 1)
    assert(encoded.ok, encoded.error)
    inventory.bound = { 0, 0, 0, 0 }
    local without = SaveCodec.encode(assert(SessionSnapshot.capture(app, SaveResume.capture(app)).snapshot), 1)
    assert(without.ok and not without.bytes:find("inventory_bound"))
    assert(SessionLifecycle.restore_save(app, SaveCodec.decode(encoded.bytes).snapshot).ok)
    assert(table.concat(app.inventory.bound, ",") == kept, "a save loses the buttons")
    assert(SessionLifecycle.restore_save(app, SaveCodec.decode(without.bytes).snapshot).ok)
    assert(table.concat(app.inventory.bound, ",") == "0,0,0,0", "an older save keeps the buttons of the game before")
end

function Selftest.run(filesystem, rom)
    assert_glass()
    local app = Activation.unharmed(Activation.new_session(filesystem, rom))
    app.settings = Settings.load(Settings.memory_store(nil))
    Activation.finish_story(app)
    app:update(App.FIXED_STEP_SECONDS)
    assert_menu(app)
    assert_play(app)
    assert_chosen(app)
    assert_saved(app)
    print("item buttons: put, moved and taken off in the menu, used in play, chosen anew, on a controller and on the glass, and saved")
    return true
end

return Selftest
