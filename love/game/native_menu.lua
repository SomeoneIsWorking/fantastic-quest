-- The game's menu: its pages by name one under another at the side, and the open page's list beside them. The hand is in the list, or at the
-- names (`at_tabs`), one step back from it.
local BoundButtons = require("love.game.bound_buttons")
local Input = require("love.input")
local Inventory = require("love.game.inventory")
local ItemNotes = require("love.game.item_notes")

local NativeMenu = {}
NativeMenu.__index = NativeMenu
NativeMenu.ITEMS, NativeMenu.KEYS, NativeMenu.MAGIC, NativeMenu.EQUIPMENT, NativeMenu.SYSTEM = 1, 2, 3, 4, 5
NativeMenu.PAGE_COUNT = 5
-- The rows the panel has room for; a longer page scrolls with its cursor.
NativeMenu.ROWS = 8
NativeMenu.PAGES = { "ITEM", "KEY", "MAGIC", "EQUIP", "SYSTEM" }
-- What stands behind the thing each page has chosen: the key that uses it in play, or that it is worn.
local CHOSEN = { "C key", nil, "V key", "worn" }
local HINTS = { "Z USE   C SET TO C KEY   X BACK", "X BACK", "Z SET TO V KEY   X BACK", "Z WEAR   X BACK", "Z SELECT   X BACK" }
local TABS_HINT = "ARROWS MOVE   Z OPEN   X CLOSE"
NativeMenu.SYSTEM_OPTIONS = {
    { operation = "options", label = "Options" },
    { operation = "save", slot = 1 }, { operation = "save", slot = 2 },
    { operation = "load", slot = 1 }, { operation = "load", slot = 2 },
    { operation = "map", label = "Map" },
    { operation = "ask", label = "Ask your companion" },
    { operation = "quit", label = "Quit" },
}

local function name_of(definitions, id)
    local definition = definitions and definitions[id]
    -- The Mirror's name begins with a blank where others have their picture.
    return definition and definition.name and definition.name:gsub("^%s+", "") or string.format("$%02X", id)
end

-- FFA writes a small picture before most names, which tells a Bronze Key from bronze armour.
local function icon_of(definitions, id) return definitions[id] and definitions[id].icon end

local WORN_FIELDS = { "equipped_weapon_id", "equipped_armor_id", "equipped_helm_id", "equipped_shield_id" }
local KINDS = { { Inventory.CATEGORY_WEAPON, "weapon" }, { Inventory.CATEGORY_ARMOR, "armor" },
    { Inventory.CATEGORY_HELM, "helmet" }, { Inventory.CATEGORY_SHIELD, "shield" } }

-- FFA names a set's armor, helmet and shield alike and tells them apart by an icon.
local function kind_of(definition)
    for _, kind in ipairs(KINDS) do
        if definition and definition.category_flags and definition.category_flags % (kind[1] * 2) >= kind[1] then
            return kind[2]
        end
    end
    return ""
end

-- `button_names` answers what the four item buttons are called.
function NativeMenu.new(inventory, equipment_changed, button_names)
    return setmetatable({ inventory = inventory, equipment_changed = equipment_changed, button_names = button_names,
        open = false, page = NativeMenu.ITEMS, cursor = 1, at_tabs = false, message = "", pending_command = nil }, NativeMenu)
end

function NativeMenu:set_inventory(inventory)
    self.inventory = inventory
    -- Gear that takes the place of a worn piece (love/game/gear_upgrade.lua) changes the player's strength as a choice here does.
    if inventory then inventory.worn_changed = self.equipment_changed end
end

function NativeMenu:handle(newly_pressed)
    if not self.open then
        if not Input.pressed(newly_pressed, Input.MENU) then return nil end
        self:open_page(NativeMenu.ITEMS)
        return { kind = "opened" }
    end
    if Input.pressed(newly_pressed, Input.MENU) then
        self:close()
        return { kind = "closed" }
    end
    if Input.pressed(newly_pressed, Input.B) then return self:back() end
    if self.at_tabs then return self:_choose_page(newly_pressed) end
    if Input.pressed(newly_pressed, Input.LEFT) then return self:back() end
    local entries = self:entries()
    if Input.pressed(newly_pressed, Input.UP) then
        self:_move_cursor(-1, #entries)
        return { kind = "changed" }
    end
    if Input.pressed(newly_pressed, Input.DOWN) then
        self:_move_cursor(1, #entries)
        return { kind = "changed" }
    end
    if Input.pressed(newly_pressed, Input.A) then return self:_select(entries) end
    if self.page == NativeMenu.ITEMS and #entries > 0 and Input.pressed(newly_pressed, Input.ITEM) then
        return self:_set_to_key(entries[self.cursor])
    end
    local button = BoundButtons.pressed(newly_pressed)
    if button and self:bindable() then return self:_set_to_button(entries[self.cursor], button) end
    return { kind = "blocked" }
end

-- Opens at a page, the hand in its list, or at its name where the list is empty.
function NativeMenu:open_page(page)
    self.open = true
    self:_set_page(page)
    self.at_tabs = #self:entries() == 0
end

-- One step: out of the list to the names, and from there out of the menu.
function NativeMenu:back()
    if self.at_tabs then
        self:close()
        return { kind = "closed" }
    end
    self.at_tabs, self.message, self.pending_command = true, "", nil
    return { kind = "changed" }
end

function NativeMenu:_choose_page(newly_pressed)
    if Input.pressed(newly_pressed, Input.UP) then self:_set_page(self.page - 1)
    elseif Input.pressed(newly_pressed, Input.DOWN) then self:_set_page(self.page + 1)
    elseif Input.pressed(newly_pressed, Input.A) or Input.pressed(newly_pressed, Input.RIGHT) then
        self.at_tabs = #self:entries() == 0
        if self.at_tabs then self.message = "Nothing here yet." end
    else return { kind = "blocked" } end
    return { kind = "changed" }
end

-- A finger on a page's name opens it; one on a line puts the hand there. Answers whether the hand was there already.
function NativeMenu:touch_page(page) self:open_page(page) end
function NativeMenu:touch_line(line)
    local entry = self:_first(#self:entries()) + line
    if not self.at_tabs and self.cursor == entry then return true end
    self:_move_cursor(entry - self.cursor, #self:entries())
    self.at_tabs = false
    return false
end

function NativeMenu:close()
    self.open, self.at_tabs, self.message, self.pending_command = false, false, "", nil
end

function NativeMenu:is_open()
    return self.open
end

function NativeMenu:set_message(message)
    self.message = message or ""
end

function NativeMenu:entries()
    if self.page == NativeMenu.SYSTEM then
        local result = {}
        for index, option in ipairs(NativeMenu.SYSTEM_OPTIONS) do
            result[index] = { operation = option.operation, slot = option.slot,
                label = option.label or string.format("%s slot %d", option.operation == "save" and "Save" or "Load", option.slot) }
        end
        return result
    end
    if not self.inventory then return {} end
    local result = {}
    if self.page == NativeMenu.ITEMS then
        for slot, stored_id in ipairs(self.inventory.item_slots) do
            if stored_id ~= Inventory.EMPTY_ID then
                result[#result + 1] = { id = stored_id % Inventory.MULTI_USE_MASK,
                    stored_id = stored_id, amount = self.inventory.item_amounts[slot], slot = slot }
            end
        end
    elseif self.page == NativeMenu.KEYS then
        for _, item_id in ipairs(self.inventory.key_items) do result[#result + 1] = { id = item_id, stored_id = item_id, amount = 1 } end
    elseif self.page == NativeMenu.MAGIC then
        for slot, spell_id in ipairs(self.inventory.magic_slots) do
            if spell_id ~= Inventory.EMPTY_ID then
                result[#result + 1] = { id = spell_id, stored_id = spell_id, amount = 0, slot = slot }
            end
        end
    else
        for _, field in ipairs(WORN_FIELDS) do
            local definition = self.inventory.equipment_definitions[self.inventory[field]]
            if definition then
                result[#result + 1] = { id = self.inventory[field], stored_id = self.inventory[field],
                    amount = definition.power or 0, worn = true }
            end
        end
        for slot, equipment_id in ipairs(self.inventory.equipment_slots) do
            if equipment_id ~= Inventory.EMPTY_ID then
                result[#result + 1] = { id = equipment_id, stored_id = equipment_id,
                    amount = self.inventory.equipment_powers[slot], slot = slot }
            end
        end
    end
    return result
end

-- How many entries stand above the shown ones.
function NativeMenu:_first(count) return math.max(0, math.min(self.cursor - NativeMenu.ROWS, count - NativeMenu.ROWS)) end

function NativeMenu:view(item_definitions, spell_definitions, equipment_definitions)
    item_definitions, spell_definitions, equipment_definitions = item_definitions or {}, spell_definitions or {},
        equipment_definitions or {}
    local entries = self:entries()
    local labels = {}
    local first = self:_first(#entries)
    for index = first + 1, math.min(first + NativeMenu.ROWS, #entries) do
        local entry = entries[index]
        local label, equipped, icon = entry.label, false, nil
        if self.page == NativeMenu.ITEMS then
            label = string.format("%-8s x%d", name_of(item_definitions, entry.id), entry.amount or 0)
            equipped = self.inventory.equipped_item_id == entry.stored_id
            icon = icon_of(item_definitions, entry.id)
        elseif self.page == NativeMenu.KEYS then
            label, icon = name_of(item_definitions, entry.id), icon_of(item_definitions, entry.id)
        elseif self.page == NativeMenu.MAGIC then
            local spell = spell_definitions[entry.id]
            label = string.format("%-8s %2d MP", name_of(spell_definitions, entry.id), spell and spell.mana_cost or 0)
            equipped = self.inventory.equipped_magic_id == entry.id
        elseif self.page == NativeMenu.EQUIPMENT then
            label = string.format("%-8s %-7s %3d", name_of(equipment_definitions, entry.id),
                kind_of(equipment_definitions[entry.id]), entry.amount or 0)
            equipped = entry.worn == true
            icon = icon_of(equipment_definitions, entry.id)
        end
        local button = (self.page == NativeMenu.ITEMS or self.page == NativeMenu.MAGIC)
            and BoundButtons.of(self.inventory, self.page == NativeMenu.MAGIC and "spell" or "item", entry.id)
        labels[#labels + 1] = { label = label, icon = icon, cap = button and self:_names()[button] or nil, value = equipped and CHOSEN[self.page] or nil, selected = not self.at_tabs and index == self.cursor }
    end
    return { open = self.open, page = self.page, pages = NativeMenu.PAGES, at_tabs = self.at_tabs, page_title = NativeMenu.PAGES[self.page],
        options = labels, first = first, count = #entries, message = self.message ~= "" and self.message or not self.at_tabs and self:_about(entries[self.cursor]) or "", note = "",
        hint = self.at_tabs and TABS_HINT or HINTS[self.page], hint_more = self:bindable() and "PUT ON BUTTON " .. table.concat(self:_names(), " ") or nil }
end

function NativeMenu:_about(entry)
    return entry and self.page == NativeMenu.ITEMS and ItemNotes.item(self.inventory.item_definitions, entry.id) or ""
end

function NativeMenu:_set_page(page)
    self.page = (page - 1) % NativeMenu.PAGE_COUNT + 1
    self.cursor, self.message, self.pending_command = 1, "", nil
end

function NativeMenu:_move_cursor(delta, count)
    if count == 0 then self.cursor = 1; return end
    self.cursor = (self.cursor - 1 + delta) % count + 1
    self.message, self.pending_command = "", nil
end

-- Puts an item on the button that uses it in play.
function NativeMenu:_set_to_key(entry)
    local selected = self.inventory:equip_item(entry.id)
    self.message = selected and "Press C in play to use " .. name_of(self.inventory.item_definitions, entry.id) .. "." or "Selection failed"
    return { kind = "changed", selected = selected, page = self.page, id = entry.id }
end

-- Whether the hand is on something that can have a button of its own.
function NativeMenu:bindable()
    return self.open and not self.at_tabs and (self.page == NativeMenu.ITEMS or self.page == NativeMenu.MAGIC) and #self:entries() > 0
end

function NativeMenu:_set_to_button(entry, button)
    local kind = self.page == NativeMenu.MAGIC and "spell" or "item"
    local there, name = BoundButtons.put(self.inventory, button, kind, entry.id), BoundButtons.name(self.inventory, kind, entry.id)
    self.message, self.pending_command = there and string.format("%s: %s", self:_names()[button], name) or name .. " is off its button.", nil
    return { kind = "changed", selected = there, page = self.page, id = entry.id }
end

-- What the four buttons are called.
function NativeMenu:_names() return self.button_names and self.button_names() or { "1", "2", "3", "4" } end

-- After an item was used here: the last of its kind is gone from the list.
function NativeMenu:used(message)
    local count = #self:entries()
    self.message, self.cursor, self.at_tabs = message, math.max(1, math.min(self.cursor, count)), count == 0
end

function NativeMenu:_select(entries)
    if #entries == 0 then
        self.message, self.pending_command = "No entries", nil
        return { kind = "changed", selected = false }
    end
    local entry = entries[self.cursor]
    -- The menu waits under the options.
    if entry.operation == "options" then return { kind = "options" } end
    if entry.operation == "ask" or entry.operation == "map" then
        self:close()
        return { kind = entry.operation }
    end
    if self.page == NativeMenu.SYSTEM then
        local command = { operation = entry.operation, slot = entry.slot }
        if not self.pending_command or self.pending_command.operation ~= command.operation
            or self.pending_command.slot ~= command.slot then
            self.pending_command = command
            self.message = entry.operation == "quit" and "Press Z again to quit. What is not saved is lost."
                or string.format("Press Z again to %s slot %d", entry.operation, entry.slot)
            return { kind = "changed", selected = false }
        end
        self.pending_command, self.message = nil, ""
        if entry.operation == "quit" then return { kind = "quit" } end
        return { kind = "execute", operation = entry.operation, slot = entry.slot }
    end
    self.pending_command = nil
    if self.page == NativeMenu.KEYS then
        self.message = "Carrying it is enough."
        return { kind = "changed", selected = false }
    end
    local selected
    if self.page == NativeMenu.ITEMS then
        if ItemNotes.usable_in_menu(self.inventory.item_definitions, entry.id) then return { kind = "use", id = entry.id } end
        -- What is thrown or swung wants a place to go.
        return self:_set_to_key(entry)
    elseif self.page == NativeMenu.MAGIC then
        selected = self.inventory:equip_magic(entry.id)
    elseif entry.worn then
        selected = true
    else
        selected = self.inventory:equip_equipment(entry.id)
        if selected and type(self.equipment_changed) == "function" then
            local refreshed = self.equipment_changed()
            selected = refreshed and refreshed.ok == true
            if not selected then self.message = (refreshed and refreshed.error) or "combat refresh failed" end
        end
    end
    if selected then
        self.message = self.page == NativeMenu.MAGIC and "Press V in play to cast " .. name_of(self.inventory.spell_definitions, entry.id) .. "."
            or "You wear " .. name_of(self.inventory.equipment_definitions, entry.id) .. "."
    elseif self.message == "" then self.message = "Selection failed" end
    return { kind = "changed", selected = selected, page = self.page, id = entry.id }
end

return NativeMenu
