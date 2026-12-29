-- Items and spells on four buttons of their own (plan 0297). What a button holds is one byte in the inventory's `bound`: 0 for nothing, an
-- item's number, or a spell's with the high bit. It is saved with the game and stays when the last of an item is gone.
local Input = require("love.input")
local Inventory = require("love.game.inventory")

local BoundButtons = {}

BoundButtons.SPELL = 0x80

local function code_of(kind, id) return id % 0x80 + (kind == "spell" and BoundButtons.SPELL or 0) end

function BoundButtons.empty()
    local bound = {}
    for index = 1, #Input.BOUND do bound[index] = 0 end
    return bound
end

-- The kind and number on a button, or nil.
function BoundButtons.at(inventory, index)
    local code = inventory.bound[index]
    if not code or code == 0 then return nil end
    return code >= BoundButtons.SPELL and "spell" or "item", code % 0x80
end

-- The button a thing is on, or nil.
function BoundButtons.of(inventory, kind, id)
    for index, code in ipairs(inventory.bound) do
        if code ~= 0 and code == code_of(kind, id) then return index end
    end
end

-- Puts a thing on a button and answers whether it is there now: from another button it changes places with what this one held, and on the same
-- button it is taken off.
function BoundButtons.put(inventory, index, kind, id)
    local before = BoundButtons.of(inventory, kind, id)
    if before == index then
        inventory.bound[index] = 0
        return false
    end
    if before then inventory.bound[before] = inventory.bound[index] end
    inventory.bound[index] = code_of(kind, id)
    return true
end

-- The first of the buttons in a frame's fresh presses, or nil.
function BoundButtons.pressed(newly_pressed)
    for index, bit in ipairs(Input.BOUND) do
        if Input.pressed(newly_pressed, bit) then return index end
    end
end

function BoundButtons.count(inventory, item_id)
    local count = 0
    for slot, stored in ipairs(inventory.item_slots) do
        if stored ~= Inventory.EMPTY_ID and stored % Inventory.MULTI_USE_MASK == item_id then count = count + inventory.item_amounts[slot] end
    end
    return count
end

function BoundButtons.name(inventory, kind, id)
    local definition = (kind == "spell" and inventory.spell_definitions or inventory.item_definitions)[id]
    return definition.name:match("^%s*(.-)%s*$")
end

-- An item or a spell for the picture of the button it is on: { name, icon, note, ready }.
function BoundButtons.entry(inventory, kind, id, mana, able)
    local name = BoundButtons.name(inventory, kind, id)
    if kind == "spell" then
        local cost = inventory.spell_definitions[id].mana_cost or 0
        return { name = name, note = cost .. "MP", ready = able and mana >= cost }
    end
    local count = BoundButtons.count(inventory, id)
    return { name = name, icon = inventory.item_definitions[id].icon, note = "x" .. count, ready = able and count > 0 }
end

-- What stands on the buttons: the entry of each that holds something, with its `index`.
function BoundButtons.view(inventory, mana, able)
    local list = {}
    for index = 1, #Input.BOUND do
        local kind, id = BoundButtons.at(inventory, index)
        if kind then
            list[#list + 1] = BoundButtons.entry(inventory, kind, id, mana, able)
            list[#list].index = index
        end
    end
    return list
end

return BoundButtons
