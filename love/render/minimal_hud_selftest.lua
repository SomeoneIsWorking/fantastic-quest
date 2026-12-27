-- When the lines of the minimal status bar are there.
local MinimalHud = require("love.render.minimal_hud")

local Selftest = {}

function Selftest.run()
    local hud = MinimalHud.new()
    local view = { hp = 20, max_hp = 20, mana = 5, max_mana = 5, will_charge = 64, max_will = 64, money = 10,
        experience = 0, next_level = 16, level = 1 }
    local kept = {}
    local function pass(seconds, all) for _ = 1, seconds * 10 do hud:step(view, 0.1, all, kept) end end
    local function there(...)
        local wanted = {}
        for _, key in ipairs({ ... }) do wanted[key] = true end
        for _, key in ipairs({ "hp", "mana", "will_charge", "experience", "money" }) do
            assert(hud.shown[key] == (wanted[key] and 1 or 0), key .. (wanted[key] and " shows" or " is gone"))
        end
    end
    pass(1) there("hp", "mana", "experience", "money")
    pass(5) there()
    view.money = 14
    pass(1) there("money")
    pass(5) there()
    view.will_charge = 30
    pass(9) there("will_charge")
    view.will_charge = 64
    pass(1) there()
    view.hp = 6
    pass(9) there("hp")
    view.hp = 20
    pass(9) there()
    pass(1, true) there("hp", "mana", "will_charge", "experience", "money")
    pass(1) there()
    view.experience = 4
    pass(1) there("experience")
    pass(5) there()
    kept = { hp = true, mana = true }
    pass(9) there("hp", "mana")
    kept = { experience = true }
    pass(9) there("experience")
    kept = {}
    pass(1) there()
    return true
end

return Selftest
