-- A creature's end is heard once, as in FFA; a boss is heard while it falls and when it goes to pieces.
local BlowEffects = require("love.app.blow_effects")

local Selftest = {}

function Selftest.run()
    local heard = {}
    local app = { targets = {}, audio_session = { sound_effect = function(_, request) heard[#heard + 1] = request return { ok = true } end } }
    local function creature() return { position = { x = 0, y = 0, z = 0 }, pose = {}, direction = 1, current_hp = 5, damage_timer = 0, active = true } end
    local bee, bat = creature(), creature()
    app.targets = { bee, bat }
    local blows = BlowEffects.new()
    local function tick() blows:tick(app) blows:advance() end
    tick()
    bee.damage_timer = 0x3C
    tick()
    assert(#heard == 0, "a blow alone is no end")
    bee.active, bee.current_hp = false, 0
    tick() tick()
    assert(#heard == 1 and heard[1] == BlowEffects.DEATH_SFX, "a creature's end is heard once")
    app.targets = {}
    tick()
    assert(#heard == 1, "who is left behind in another room has no end")

    local part = { active = true, pose = {}, position = { x = 0, y = 0, z = 0 }, object_id = 1 }
    local boss = { parts = { part }, iframes = 0, definition = {} }
    app.boss_fight = { runtime = boss }
    tick()
    boss.dead = true
    for _ = 1, 60 do tick() end
    local falling = #heard
    assert(falling > 2, "a falling boss is heard")
    boss.gone, part.active = true, false
    tick() tick()
    assert(#heard == falling + 1, "and so is its end")
    return true
end

return Selftest
