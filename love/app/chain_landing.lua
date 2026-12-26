-- Where the hero stands once the chain is in. A swing from between the 8 px grid's lines may let go of its post halfway: a hero left
-- where nobody can stand is drawn on over it, or back to where they swung (issue 0228).
local ChainLanding = { TILES = 3 }
-- The chain among the weapons.
local CHAIN = 4

-- `app.chain_pull` is what love/app/attack_effects.lua noted at the first pull: { from, step }.
function ChainLanding.settle(app)
    local pull, simulation = app.chain_pull, app.simulation
    app.chain_pull = nil
    if not pull then return end
    local at = simulation.position
    for tiles = 0, ChainLanding.TILES do
        local position = { x = at.x + pull.step[1] * tiles, z = at.z + pull.step[2] * tiles }
        position.y = app.world:ground_at(position)
        if position.y then
            if tiles > 0 then simulation.position = position end
            return
        end
    end
    simulation.position = pull.from
end

-- FFA's hero throws the chain with half the feet over the water, and its rivers are as wide as the chain is long from there. The walk
-- stops him before that (love/world/stage_sides.lua), so the throw takes him to where FFA has him; he is drawn on the bank as before.
function ChainLanding.to_brink(app)
    local simulation = app.simulation
    app.chain_brink = nil
    if app.player_combat.weapon_id ~= CHAIN then return end
    local from = simulation.position
    local at = simulation:brink()
    if at then simulation.position, app.chain_brink = at, { from = from, at = at } end
end

-- A chain that caught nothing leaves the hero where he threw it.
function ChainLanding.off_brink(app)
    local brink, at = app.chain_brink, app.simulation.position
    app.chain_brink = nil
    if brink and at.x == brink.at.x and at.z == brink.at.z then app.simulation.position = brink.from end
end

return ChainLanding
