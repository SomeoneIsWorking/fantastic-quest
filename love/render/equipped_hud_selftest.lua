-- What the hero has in hand as the minimal status bar lists it, and what each kind of hand calls the buttons.
local ButtonNames = require("love.button_names")
local EquippedHud = require("love.render.equipped_hud")
local Input = require("love.input")
local Inventory = require("love.game.inventory")

local Selftest = {}

local function assert_view()
    local inventory = assert(Inventory.new({ [3] = { name = "Candy ", icon = "CANDY", default_amount = 1 } }, { [1] = { name = "Cure", mana_cost = 2 } },
        { [5] = { name = " Sickle", icon = "SICKLE", category_flags = Inventory.CATEGORY_WEAPON } }))
    assert(#EquippedHud.view(inventory, 9, true) == 0, "empty hands list something")
    inventory.equipped_weapon_id, inventory.equipped_magic_id = 5, 1
    assert(inventory:give_item(3).ok and inventory:give_item(3).ok and inventory:equip_item(3))
    local view = EquippedHud.view(inventory, 2, true)
    assert(#view == 3 and view[1].key == "z" and view[1].name == "Sickle" and view[2].key == "c" and view[2].note == "x2" and view[3].key == "v" and view[3].note == "2MP")
    for _, entry in ipairs(view) do assert(entry.ready) end
    assert(not EquippedHud.view(inventory, 1, true)[3].ready, "a spell without its MP looks ready")
    for _, entry in ipairs(EquippedHud.view(inventory, 9, false)) do assert(not entry.ready, "a Moogle's hands look ready") end
end

local function assert_names()
    local signs = ButtonNames.SIGNS
    for kind, names in pairs({ xbox = { "A", "X", "Y" }, playstation = { signs.cross, signs.square, signs.triangle }, nintendo = { "B", "Y", "X" } }) do
        for index, key in ipairs({ "z", "c", "v" }) do assert(ButtonNames.of_key(key, kind) == names[index], kind .. " " .. key) end
        for _, button in ipairs(Input.FREE_PADS) do assert(ButtonNames.of_pad(button, kind)) end
    end
    assert(ButtonNames.kind("ps5") == "playstation" and ButtonNames.kind("switchpro") == "nintendo" and ButtonNames.kind(nil) == "xbox")
    assert(ButtonNames.of_key("z") == "Z")
    local hint = "Z USE   C SET TO C KEY   X BACK"
    assert(ButtonNames.say(hint) == hint)
    assert(ButtonNames.say(hint, "xbox") == "A USE   X SET TO X BUTTON   B BACK")
    assert(ButtonNames.say(hint, "glass") == "A USE   BAG SET TO BAG   B BACK")
    assert(ButtonNames.say("Press Z again to save.", "nintendo") == "Press B again to save.")
    assert(ButtonNames.say("ARROWS MOVE   ESC SAVES", "playstation") == "PAD MOVE   CREATE SAVES")
    assert(ButtonNames.place("C key", "xbox") == "X button" and ButtonNames.place("V key", "glass") == "spark" and ButtonNames.place("worn", "xbox") == "worn")
end

function Selftest.run()
    assert_view()
    assert_names()
    return true
end

return Selftest
