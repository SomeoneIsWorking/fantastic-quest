-- Items and spells used from the menu's list or from a button of their own: what would do nothing is refused and kept.
local BoundButtons = require("love.game.bound_buttons")
local ItemEffects = require("love.game.item_effects")
local MattockButton = require("love.app.mattock_button")

local ItemUse = {}

-- How long a button says why it did nothing, in ticks.
ItemUse.NOTICE = 90

local function ails(status, mask)
    for bit = 0, 7 do
        if math.floor(mask / 2 ^ bit) % 2 == 1 and status:has(2 ^ bit) then return true end
    end
    return false
end

-- Why an item would do nothing now, or nil.
function ItemUse.refusal(app, id)
    local vitals, mana = app.player_vitals, app.player_mana
    local effect = ItemEffects.resolve_consumable(id, app.inventory.item_definitions)
    if not effect.ok or effect.no_effect then return nil end
    if effect.restore_hp + effect.restore_mana > 0 and (effect.restore_hp == 0 or vitals.current_hp >= vitals.max_hp)
        and (effect.restore_mana == 0 or mana.current_mana >= mana.max_mana) then
        return effect.restore_mana == 0 and "HP is full." or effect.restore_hp == 0 and "MP is full." or "HP and MP are full."
    end
    if effect.clear_status_mask > 0 and not ails(app.player_status, effect.clear_status_mask) then return "There is nothing to cure." end
end

function ItemUse.from_menu(app, id)
    local vitals, mana = app.player_vitals, app.player_mana
    local refused = ItemUse.refusal(app, id)
    if refused then return app.player_menu:used(refused) end
    local effect = ItemEffects.resolve_consumable(id, app.inventory.item_definitions)
    local used = app.player_effects:use_item(id, app.targets, app.attack_animations.animation_types)
    if not used.ok then return app.player_menu:used(used.error) end
    app.player_menu:used(effect.restore_hp + effect.restore_mana > 0
        and string.format("HP %d/%d   MP %d/%d", vitals.current_hp, vitals.max_hp, mana.current_mana, mana.max_mana) or "Used.")
end

-- Uses what is on a button in play; answers the effect, or nil when the button holds nothing or it is refused, which the button then says.
function ItemUse.from_button(app, index)
    local kind, id = BoundButtons.at(app.inventory, index)
    if not kind then return nil end
    local refused
    if kind == "spell" then
        if app.player_mana.current_mana < (app.inventory.spell_definitions[id].mana_cost or 0) then refused = "Not enough MP." end
    else
        refused = BoundButtons.count(app.inventory, id) == 0 and "None left." or ItemUse.refusal(app, id)
            or id == MattockButton.ITEM and not MattockButton.ready(app) and "Nothing to break here." or nil
    end
    if refused then
        app.bound_notice = { text = refused, ticks = ItemUse.NOTICE }
        return nil
    end
    if kind == "spell" then return app.player_effects:cast_spell(id, app.targets) end
    return app.player_effects:use_item(id, app.targets, app.attack_animations.animation_types)
end

function ItemUse.tick(app)
    local notice = app.bound_notice
    if not notice then return end
    notice.ticks = notice.ticks - 1
    if notice.ticks <= 0 then app.bound_notice = nil end
end

return ItemUse
