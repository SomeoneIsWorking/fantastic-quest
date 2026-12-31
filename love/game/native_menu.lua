-- The game's menu: its pages by name one under another at the side, and the open page's list beside them. The hand is in the list, or at the
-- names (`at_tabs`), one step back from it. The map and the word with a companion have no list: their names do it. The options' list is
-- love/app/options_menu.lua's.
local BoundButtons = require("love.game.bound_buttons")
local Input = require("love.input")
local Inventory = require("love.game.inventory")
local ItemNotes = require("love.game.item_notes")
local ListWindow = require("love.game.list_window")

local NativeMenu = {}
NativeMenu.__index = NativeMenu
NativeMenu.ITEMS, NativeMenu.KEYS, NativeMenu.MAGIC, NativeMenu.EQUIPMENT = 1, 2, 3, 4
NativeMenu.MAP, NativeMenu.ASK, NativeMenu.OPTIONS, NativeMenu.SYSTEM = 5, 6, 7, 8
-- The rows the panel has room for; a longer page scrolls with its cursor.
NativeMenu.ROWS = 8
NativeMenu.PAGES = { "ITEM", "KEY", "MAGIC", "EQUIP", "MAP", "ASK", "OPTIONS", "SYSTEM" }
-- What the names without a list do.
local ACTS = { [NativeMenu.MAP] = "map", [NativeMenu.ASK] = "ask" }
local ABOUT = { [NativeMenu.MAP] = "The map of this place.", [NativeMenu.ASK] = "Talk to the companion." }
-- What stands behind the thing each page has chosen: the key that uses it in play, or that it is worn: a longer word runs into the line.
local CHOSEN = { nil, nil, "V key", "worn" }
local HINTS = { "Z USE   X BACK", "X BACK", "Z SET TO V KEY   X BACK", "Z WEAR   X BACK", [NativeMenu.SYSTEM] = "Z SELECT   X BACK" }
local TABS_HINT, ACTS_HINT = "ARROWS MOVE   Z OPEN   X CLOSE", "ARROWS MOVE   Z SELECT   X CLOSE"
local SYSTEM_ROWS = { { operation = "save", label = "Save" }, { operation = "load", label = "Load" }, { operation = "report", label = "Report a bug" }, { operation = "quit", label = "Quit" } }
local AGAIN = { save = "Press Z again to save over this one.", load = "Press Z again to load. What is not saved is lost.",
    quit = "Press Z again to quit. What is not saved is lost." }
-- On the glass a button of its own answers, never a second touch of the line.
local ASKS = { save = { "Save over this one?", "Save" }, load = { "Load? What is not saved is lost.", "Load" }, quit = { "Quit? What is not saved is lost.", "Quit" } }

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

-- `button_names` answers what the four item buttons are called. `seams` lead to what is not the bag: `saves()` answers the saves there are
-- (love/game/save_list.lua), `companion()` whether someone is with the hero, `settings()` the player's settings, and `options` is the menu that changes them.
function NativeMenu.new(inventory, equipment_changed, button_names, seams)
    return setmetatable({ inventory = inventory, equipment_changed = equipment_changed, button_names = button_names, seams = seams or {},
        open = false, page = NativeMenu.ITEMS, cursor = 1, first = 0, at_tabs = false, message = "", pending_command = nil }, NativeMenu)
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
    if self.page == NativeMenu.OPTIONS then return self:_change_options(newly_pressed) end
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

-- One step: out of the saves or a page of the options to what opened them, out of the list to the names, and from there out of the menu.
function NativeMenu:back()
    if self.at_tabs then
        self:close()
        return { kind = "closed" }
    end
    self.message, self.pending_command = "", nil
    if self.saves then
        self.cursor, self.saves, self.saves_for = self.saves_for == "save" and 1 or 2, nil, nil
        return { kind = "changed" }
    end
    if self.page == NativeMenu.OPTIONS then
        self.seams.options:back()
        if self.seams.options:is_open() then return { kind = "changed" } end
    end
    self.at_tabs = true
    return { kind = "changed" }
end

-- The pages there are now.
function NativeMenu:pages()
    local pages = {}
    for page = 1, #NativeMenu.PAGES do
        local there = page ~= NativeMenu.OPTIONS or self.seams.options ~= nil
        if page == NativeMenu.ASK then there = self.seams.companion ~= nil and self.seams.companion() end
        if there then pages[#pages + 1] = page end
    end
    return pages
end

function NativeMenu:_place(pages)
    for index, page in ipairs(pages) do if page == self.page then return index end end
    return 1
end

function NativeMenu:_choose_page(newly_pressed)
    local pages, step = self:pages(), Input.pressed(newly_pressed, Input.UP) and -1 or Input.pressed(newly_pressed, Input.DOWN) and 1
    local chosen = Input.pressed(newly_pressed, Input.A)
    if step then self:_set_page(pages[(self:_place(pages) - 1 + step) % #pages + 1])
    elseif ACTS[self.page] then
        if not chosen then return { kind = "blocked" } end
        local act = ACTS[self.page]
        self:close()
        return { kind = act }
    elseif chosen or Input.pressed(newly_pressed, Input.RIGHT) then
        self:_set_page(self.page)
        self.at_tabs = #self:entries() == 0
        if self.at_tabs then self.message = "Nothing here yet." end
    else return { kind = "blocked" } end
    return { kind = "changed" }
end

-- Left changes a setting and leaves a row that has none.
function NativeMenu:_change_options(newly_pressed)
    local options, settings = self.seams.options, self.seams.settings()
    if Input.pressed(newly_pressed, Input.LEFT) and not options:row(settings).key then return self:back() end
    options:handle(newly_pressed, settings)
    return { kind = "changed" }
end

-- A finger on a page's name opens it; one on a line puts the hand there. Answers whether to choose it at once: a name that has no list, and a line that is
-- a command and not a thing. What asks first is answered by its button.
function NativeMenu:touch_page(place)
    local page = self:pages()[place]
    self:open_page(page)
    return ACTS[page] ~= nil
end
function NativeMenu:touch_line(line)
    if self.page == NativeMenu.OPTIONS then
        if self.at_tabs then self:open_page(self.page) end
        return self.seams.options:touch_line(line, self.seams.settings())
    end
    local entries = self:entries()
    local entry, asked = self:_first(#entries) + line, self.pending_command
    if not entries[entry] then return false end
    if not self.at_tabs and asked and entries[entry] == asked then return false end
    self:_move_cursor(entry - self.cursor, #entries)
    self.at_tabs = false
    return self.page == NativeMenu.SYSTEM
end

-- A finger pushes the list on.
function NativeMenu:push(lines)
    if self.page == NativeMenu.OPTIONS then return self.seams.options:push(lines, self.seams.settings()) end
    local count, cursor = #self:entries(), self.cursor
    self.first, self.cursor = ListWindow.push(self:_first(count), cursor, NativeMenu.ROWS, count, lines)
    if cursor ~= self.cursor then self.message, self.pending_command = "", nil end
end

-- What is asked before it is done, for the glass.
function NativeMenu:asks()
    local asked = self.pending_command
    return asked and ASKS[asked.operation or self.saves_for] or nil
end

-- The buttons a finger has here besides the names and the lines: a word, or `sign` for a button of play, and the key each presses. `beside` is said before one,
-- `holds` is what is on a button of play now (love/game/bound_buttons.lua), empty for nothing.
function NativeMenu:actions()
    if self.page == NativeMenu.OPTIONS and not self.at_tabs then
        return self.seams.options:actions(self.seams.settings())
    end
    local actions, asks = {}, self:asks()
    local entry = not self.at_tabs and self:entries()[self.cursor]
    if asks then actions[1] = { label = asks[2], key = "z" }
    elseif entry and self.page == NativeMenu.ITEMS then
        if ItemNotes.usable_in_menu(self.inventory.item_definitions, entry.id) then actions[1] = { label = "Use", key = "z" } end
    elseif entry and self.page == NativeMenu.MAGIC then
        actions[1] = { sign = "spark", key = "z", beside = "Put on", holds = self:_face("spell", self.inventory.equipped_magic_id) }
    elseif entry and self.page == NativeMenu.EQUIPMENT and not entry.worn then actions[1] = { label = "Equip", key = "z" } end
    if self:bindable() then
        for index, name in ipairs(self:_names()) do
            actions[#actions + 1] = { label = name, key = "bound" .. index, beside = index == 1 and self.page == NativeMenu.ITEMS and "Put on" or nil,
                holds = self:_face(BoundButtons.at(self.inventory, index)) }
        end
    end
    actions[#actions + 1] = (self.saves or asks) and { label = "Back", key = "x", leaves = true } or { label = "Close", key = "m", leaves = true }
    return actions
end

function NativeMenu:close()
    self.open, self.at_tabs, self.message, self.pending_command, self.saves, self.saves_for = false, false, "", nil, nil, nil
end

function NativeMenu:is_open()
    return self.open
end

function NativeMenu:set_message(message)
    self.message = message or ""
end

function NativeMenu:entries()
    if self.page == NativeMenu.SYSTEM then return self.saves or SYSTEM_ROWS end
    if self.page == NativeMenu.OPTIONS then return self.seams.options:rows(self.seams.settings()) end
    if ACTS[self.page] then return {} end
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
function NativeMenu:_first(count)
    self.first = ListWindow.first(self.first, self.cursor, NativeMenu.ROWS, count)
    return self.first
end

function NativeMenu:view(item_definitions, spell_definitions, equipment_definitions)
    item_definitions, spell_definitions, equipment_definitions = item_definitions or {}, spell_definitions or {},
        equipment_definitions or {}
    local pages, names = self:pages(), {}
    for index, page in ipairs(pages) do names[index] = NativeMenu.PAGES[page] end
    if self.page == NativeMenu.OPTIONS then return self:_options_view(names, self:_place(pages)) end
    local entries = self:entries()
    local labels = {}
    local first = self:_first(#entries)
    for index = first + 1, math.min(first + NativeMenu.ROWS, #entries) do
        local entry = entries[index]
        local label, equipped, icon, value, thing = entry.label, false, nil, entry.value, nil
        if self.page == NativeMenu.ITEMS then
            label = string.format("%-8s x%d", name_of(item_definitions, entry.id), entry.amount or 0)
            icon, thing = icon_of(item_definitions, entry.id), "item"
        elseif self.page == NativeMenu.KEYS then
            label, icon = name_of(item_definitions, entry.id), icon_of(item_definitions, entry.id)
        elseif self.page == NativeMenu.MAGIC then
            local spell = spell_definitions[entry.id]
            label = string.format("%-8s %2d MP", name_of(spell_definitions, entry.id), spell and spell.mana_cost or 0)
            equipped, thing = self.inventory.equipped_magic_id == entry.id, "spell"
        elseif self.page == NativeMenu.EQUIPMENT then
            label = string.format("%-8s %-7s %3d", name_of(equipment_definitions, entry.id),
                kind_of(equipment_definitions[entry.id]), entry.amount or 0)
            equipped = entry.worn == true
            icon = icon_of(equipment_definitions, entry.id)
        end
        local button = (self.page == NativeMenu.ITEMS or self.page == NativeMenu.MAGIC)
            and BoundButtons.of(self.inventory, self.page == NativeMenu.MAGIC and "spell" or "item", entry.id)
        labels[#labels + 1] = { label = label, icon = icon, thing = thing and { kind = thing, id = entry.id, icon = icon } or nil, cap = button and self:_names()[button] or nil, value = equipped and CHOSEN[self.page] or value, selected = not self.at_tabs and index == self.cursor }
    end
    return { open = self.open, page = self:_place(pages), pages = names, at_tabs = self.at_tabs, page_title = NativeMenu.PAGES[self.page],
        options = labels, first = first, count = #entries, message = self.message ~= "" and self.message or ABOUT[self.page] or not self.at_tabs and self:_about(entries[self.cursor]) or "", note = "",
        hint = ACTS[self.page] and ACTS_HINT or self.at_tabs and TABS_HINT or HINTS[self.page], hint_more = self:bindable() and "PUT ON BUTTON " .. table.concat(self:_names(), " ") or nil }
end

-- The options in the panel; a page of theirs has its name under it.
function NativeMenu:_options_view(names, place)
    local options = self.seams.options
    local view = options:view(self.seams.settings())
    view.open, view.at_side, view.page, view.pages, view.at_tabs, view.page_title = self.open, nil, place, names, self.at_tabs, NativeMenu.PAGES[NativeMenu.OPTIONS]
    view.message = view.message or options.page ~= "main" and view.heading or ""
    if self.at_tabs then
        view.shows, view.hint = nil, TABS_HINT
        for _, option in ipairs(view.options) do option.selected = false end
    end
    return view
end

function NativeMenu:_about(entry)
    return entry and self.page == NativeMenu.ITEMS and ItemNotes.item(self.inventory.item_definitions, entry.id) or ""
end

function NativeMenu:_set_page(page)
    self.page, self.cursor, self.message, self.pending_command, self.saves, self.saves_for = page, 1, "", nil, nil, nil
    if page == NativeMenu.OPTIONS and self.seams.options then self.seams.options:show() end
end

function NativeMenu:_move_cursor(delta, count)
    if count == 0 then self.cursor = 1; return end
    self.cursor = (self.cursor - 1 + delta) % count + 1
    self.message, self.pending_command = "", nil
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

-- The first free button for an item that is on none, and the first of all where none is free.
function NativeMenu:_give_button(entry)
    local there = BoundButtons.of(self.inventory, "item", entry.id)
    if not there then
        there = 1
        for index, code in ipairs(self.inventory.bound) do if code == 0 then there = index break end end
        return self:_set_to_button(entry, there)
    end
    self.message = string.format("%s: %s", self:_names()[there], BoundButtons.name(self.inventory, "item", entry.id))
    return { kind = "changed", selected = true, page = self.page, id = entry.id }
end

function NativeMenu:_face(kind, id)
    local there = kind and (kind == "spell" and self.inventory.spell_definitions or self.inventory.item_definitions)[id]
    return there and BoundButtons.face(self.inventory, kind, id) or {}
end

-- What the four buttons are called.
function NativeMenu:_names() return self.button_names and self.button_names() or { "1", "2", "3", "4" } end

-- The saves, a new one before them where one saves; the hand on `slot`.
function NativeMenu:_show_saves(operation, slot)
    local rows = operation == "save" and { { new = true, label = "New save" } } or {}
    local hand = 1
    for _, save in ipairs(self.seams.saves and self.seams.saves() or {}) do
        rows[#rows + 1] = save
        if save.slot == slot then hand = #rows end
    end
    if #rows == 0 then self.message = "There are no saves yet." return end
    self.saves, self.saves_for, self.cursor = rows, operation, hand
end

-- After a save was written.
function NativeMenu:saved(slot)
    self:_show_saves("save", slot)
    self.message = "Saved."
end

function NativeMenu:_select_system(entry)
    if entry.operation == "save" or entry.operation == "load" then
        self.message = ""
        self:_show_saves(entry.operation)
        return { kind = "changed", selected = false }
    end
    local operation = entry.operation or self.saves_for
    if operation == "report" then return { kind = "report" } end
    if operation == "load" and not entry.available then
        self.message = entry.message
        return { kind = "changed", selected = false }
    end
    if not entry.new and self.pending_command ~= entry then
        self.pending_command, self.message = entry, AGAIN[operation]
        return { kind = "changed", selected = false }
    end
    self.pending_command, self.message = nil, ""
    if operation == "quit" then return { kind = "quit" } end
    return { kind = "execute", operation = operation, slot = entry.slot }
end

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
    if self.page == NativeMenu.SYSTEM then return self:_select_system(entry) end
    self.pending_command = nil
    if self.page == NativeMenu.KEYS then
        self.message = "Carrying it is enough."
        return { kind = "changed", selected = false }
    end
    local selected
    if self.page == NativeMenu.ITEMS then
        if ItemNotes.usable_in_menu(self.inventory.item_definitions, entry.id) then return { kind = "use", id = entry.id } end
        -- What is thrown or swung wants a place to go, so it is put on a button and not used up here.
        return self:_give_button(entry)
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
            or name_of(self.inventory.equipment_definitions, entry.id) .. " is equipped."
    elseif self.message == "" then self.message = "Selection failed" end
    return { kind = "changed", selected = selected, page = self.page, id = entry.id }
end

return NativeMenu
