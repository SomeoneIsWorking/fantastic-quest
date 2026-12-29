-- What the hero has in hand, for the minimal status bar: the weapon, the item and the spell one under another in the right lower corner, each
-- with the button that uses it. On the glass of a phone they stand on those buttons instead (love/render/touch_controls.lua).
local BoundButtons = require("love.game.bound_buttons")
local BoundButtonsRender = require("love.render.bound_buttons")
local Inventory = require("love.game.inventory")
local Window = require("love.render.ffa_window")

local EquippedHud = {}

-- In pixels of FFA's: a line's height with the gap over it, and the distance from the edges.
local HEIGHT, EDGE, LETTER = 15, 4, 8

-- { key, name, icon, note, ready } of each thing in hand, `key` being the game's own for it. `able` is a hero who is no Moogle.
function EquippedHud.view(inventory, mana, able)
    local list = {}
    local weapon = inventory.equipment_definitions[inventory.equipped_weapon_id]
    if weapon then list[1] = { key = "z", name = weapon.name:match("^%s*(.-)%s*$"), icon = weapon.icon, note = "", ready = able } end
    local item, spell = inventory.equipped_item_id % Inventory.MULTI_USE_MASK, inventory.equipped_magic_id
    if inventory.item_definitions[item] then list[#list + 1] = BoundButtons.entry(inventory, "item", item, mana, able) list[#list].key = "c" end
    if inventory.spell_definitions[spell] then list[#list + 1] = BoundButtons.entry(inventory, "spell", spell, mana, able) list[#list].key = "v" end
    return list
end

-- `name_of(key)` is what the hand that plays calls the button, `write(text, x, y, scale, pale)` the status bar's letters.
function EquippedHud.draw(view, name_of, right, bottom, height, font, write)
    local scale = BoundButtonsRender.scale_at(height)
    local widest = 0
    for _, entry in ipairs(view) do widest = math.max(widest, BoundButtonsRender.cap_width(name_of(entry.key))) end
    for index, entry in ipairs(view) do
        local y = bottom - (EDGE + (#view - index + 1) * HEIGHT) * scale
        local label = name_of(entry.key)
        local caps = right - (EDGE + widest) * scale
        BoundButtonsRender.cap(font, label, caps + (widest - BoundButtonsRender.cap_width(label)) * scale / 2, y, scale)
        local text = Window.writable(entry.name) .. (entry.note ~= "" and " " .. entry.note or "")
        local x = caps - (#text * LETTER + 4) * scale
        write(text, x, y + 2 * scale, scale, not entry.ready)
        if entry.icon then write("[" .. entry.icon .. "]", x - LETTER * scale, y + 2 * scale, scale, not entry.ready) end
    end
    love.graphics.setColor(1, 1, 1, 1)
end

return EquippedHud
