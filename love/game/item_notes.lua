-- What a thing does, in a line for the shop and the menu, and how a piece of gear compares with the one worn. FFA tells neither.
local Inventory = require("love.game.inventory")
local ItemEffects = require("love.game.item_effects")
local PlayerStatus = require("love.game.player_status")

local ItemNotes = {}

local GEAR = {
    { Inventory.CATEGORY_WEAPON, "equipped_weapon_id", "Attack" }, { Inventory.CATEGORY_ARMOR, "equipped_armor_id", "Defence" },
    { Inventory.CATEGORY_HELM, "equipped_helm_id", "Defence" }, { Inventory.CATEGORY_SHIELD, "equipped_shield_id", "Stops" },
}
local CURES = { [PlayerStatus.POISON] = "poison", [PlayerStatus.DARK] = "darkness", [PlayerStatus.STONE] = "stone", [PlayerStatus.MOOGLE] = "Moogle" }
local BUFFS = { [0x34] = "Raises Power for a while.", [0x35] = "Raises Stamina for a while.", [0x36] = "Raises Wisdom for a while.",
    [0x37] = "Raises Will for a while." }

local function trimmed(name) return name:match("^%s*(.-)%s*$") end

local function bits(mask)
    local count = 0
    while mask > 0 do count, mask = count + mask % 2, math.floor(mask / 2) end
    return count
end

-- What a piece is good for as one number: its power, or how many of the eight kinds of blows a shield stops.
local function worth(definition, shield) return shield and bits(definition.element_mask) or definition.power end

-- Two lines for gear: its own worth, and what is worn in its place.
function ItemNotes.gear(inventory, definition)
    for _, gear in ipairs(GEAR) do
        if definition.category_flags % (gear[1] * 2) >= gear[1] then
            local shield = gear[1] == Inventory.CATEGORY_SHIELD
            local worn = inventory.equipment_definitions[inventory[gear[2]]]
            local own = worth(definition, shield)
            local line = shield and string.format("Stops %d of 8 kinds of blows.", own) or string.format("%s %d.", gear[3], own)
            if not worn then return line, "You wear none." end
            if worn.inventory_id == definition.inventory_id then return line, "You wear this one." end
            local more = own - worth(worn, shield)
            return line, string.format("Yours: %s %d, %s.", trimmed(worn.name), worth(worn, shield),
                more == 0 and "the same" or string.format("%d %s", math.abs(more), more > 0 and "better" or "worse"))
        end
    end
    return "", ""
end

-- What an item does when used, or nil for one whose use is not in FFA's lists.
function ItemNotes.item(definitions, id)
    local effect = ItemEffects.resolve_consumable(id, definitions)
    if not effect.ok or effect.no_effect then return nil end
    if effect.restore_hp >= 0xFF then return "Restores all HP and MP." end
    if effect.restore_hp > 0 then return string.format("Restores %d HP.", effect.restore_hp) end
    if effect.restore_mana > 0 then return string.format("Restores %d MP.", effect.restore_mana) end
    if effect.clear_status_mask > 0 then
        return CURES[effect.clear_status_mask] and "Cures " .. CURES[effect.clear_status_mask] .. "." or "Cures every ailment."
    end
    if effect.fill_will then return "Fills the Will bar." end
    if effect.npc_status_mask == ItemEffects.MUTE_MASK then return "Silences those about you." end
    if effect.npc_status_mask == ItemEffects.SLEEP_MASK then return "Puts those about you to sleep." end
    return BUFFS[id]
end

local function held(inventory, id)
    local count = 0
    for slot, stored in ipairs(inventory.item_slots) do
        if stored % Inventory.MULTI_USE_MASK == id then count = count + inventory.item_amounts[slot] end
    end
    return count
end

-- The two lines for something on a shop's list.
function ItemNotes.lines(inventory, entry)
    if entry.empty then return "", "" end
    if entry.kind == "equipment" then return ItemNotes.gear(inventory, inventory.equipment_definitions[entry.id]) end
    local count = held(inventory, entry.id)
    return ItemNotes.item(inventory.item_definitions, entry.id) or "", count > 0 and string.format("You have %d.", count) or "You have none."
end

-- Whether an item is used on the hero alone, so that the menu can do it without anyone looking on.
function ItemNotes.usable_in_menu(definitions, id)
    local effect = ItemEffects.resolve_consumable(id, definitions)
    return effect.ok and not effect.no_effect and effect.npc_status_mask == 0
end

return ItemNotes
