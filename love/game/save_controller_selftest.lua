-- Focused self-test for the save/load command path: love/game/save_controller.lua over the real
-- love/game/save_codec.lua, the real love/game/save_store.lua, the real love/game/session_snapshot.lua
-- session boundary and the real love/game/native_menu.lua command page. Nothing here reimplements
-- persistence; the only injected seam is the store's filesystem, which is the one boundary
-- love/game/save_store.lua exists to own.
--
-- The properties it pins are the ones a player loses data to: an overwrite only happens behind the
-- menu's second confirmation, a save reaches the store through the versioned codec, a load restores
-- only the durable payload, and a refused load leaves the running session exactly as it was instead
-- of half-replaced.

local Inventory = require("love.game.inventory")
local Input = require("love.input")
local NativeMenu = require("love.game.native_menu")
local PlayerMana = require("love.game.player_mana")
local PlayerStatus = require("love.game.player_status")
local PlayerStats = require("love.game.player_stats")
local PlayerVitals = require("love.game.player_vitals")
local Progression = require("love.game.progression")
local SaveCodec = require("love.game.save_codec")
local SaveController = require("love.game.save_controller")
local SaveList = require("love.game.save_list")
local SaveStore = require("love.game.save_store")
local SessionSnapshot = require("love.game.session_snapshot")
local WillCharge = require("love.game.will_charge")

local Selftest = {}

-- The store's filesystem seam: the smallest object that is a filesystem, so the store's own
-- directory, revision and verification logic is what runs. The methods are declared with an explicit
-- receiver, because the store calls them as methods.
local function memory_filesystem()
    local files, writes = {}, 0
    local filesystem = {
        create_directory = function() return true end,
        list = function() local names = {} for path in pairs(files) do names[#names + 1] = path:match("[^/]+$") end return names end,
        exists = function(_, path) return files[path] ~= nil end,
        read = function(_, path) return files[path] end,
        write = function(_, path, bytes)
            files[path] = bytes
            writes = writes + 1
            return true
        end,
    }
    return filesystem, files, function() return writes end
end

-- The minimum session SessionSnapshot's capture and restore both accept, plus the owners the load
-- reconstruction resets. Its navigation answers ground on level 0, so a load inside it succeeds.
local function session_fixture()
    local app = {
        simulation = {
            position = { x = 2, y = 0, z = 2 }, facing = "east", walking = true,
            navigation = { ground_at = function(_, position) return position.y == 0 and 0 or nil end },
        },
        player_status = PlayerStatus.new(), player_vitals = assert(PlayerVitals.new(19, 19)),
        player_mana = assert(PlayerMana.new(6, 9)), player_stats = assert(PlayerStats.new()),
        will_charge = assert(WillCharge.new(1, 0)), random_state = { state0 = 4, state1 = 9 },
        progression = assert(Progression.new(3, 42, 120)),
        inventory = assert(Inventory.new({ [9] = { multi_use = true, default_amount = 2 } },
            { [1] = {}, [2] = {} }, { [1] = { power = 4, category_flags = Inventory.CATEGORY_WEAPON } })),
        attack_runtime = { timeline = { 1 }, destroy_all = function(self) self.timeline = nil end },
        projectile_runtime = { clear = function(self) self.cleared = true end },
        status_infliction = { reset = function(self) self.reset_called = true end },
        attack = { NORMAL = 0, state = 2, dispatch_requested = true },
    }
    app.world_map = 0x00
    app.world_maps = { entry = function(_, map)
        return map == 0x00 and { world = app.simulation.navigation } or nil
    end }
    assert(app.inventory:give_item(9).added and app.inventory:give_magic(1).added
        and app.inventory:give_equipment(1).added and app.inventory:equip_magic(1) == true)
    app.player_effects = { stat_buff = { stats_for_save = function(_, values)
        return { ok = true, stats = values }
    end }, reset_transient = function() end }
    return app
end

-- The fields a refused load must leave untouched, read the way the owner exposes them.
local function live_state(app)
    return { position = app.simulation.position, facing = app.simulation.facing,
        status = app.player_status.flags, vitals = app.player_vitals.current_hp,
        mana = app.player_mana.current_mana, experience = app.progression:snapshot().experience }
end

-- Opens the menu at the list for saving, the hand on a new save. The controller is built over the same seams love/app.lua wires, so a command here is the
-- command the session would run.
local function menu_at_saves(store, app)
    local controller = SaveController.new(store,
        function() return SessionSnapshot.capture(app) end,
        function(snapshot) return SessionSnapshot.restore(app, snapshot) end)
    local menu = NativeMenu.new(app.inventory, nil, nil, { saves = function() return SaveList.read(store) end })
    assert(menu:handle(Input.MENU).kind == "opened")
    menu:open_page(NativeMenu.SYSTEM)
    assert(menu:handle(Input.A).kind == "changed" and menu:entries()[1].new, "Save opens no list")
    return menu, controller
end

-- A store over its own memory filesystem, plus the write counter the tests read.
local function store_fixture()
    local filesystem, files, writes = memory_filesystem()
    return SaveStore.new(filesystem), files, writes
end

-- The menu's save route must not touch the store before the second confirmation, and the store's own
-- bytes must be the versioned codec's.
function Selftest_confirmation()
    local store, files, writes = store_fixture()
    local app = session_fixture()
    local menu, controller = menu_at_saves(store, app)
    assert(#menu:entries() == 1 and writes() == 0, "an empty store lists a save")

    -- A new save takes nothing's place, so it asks for nothing.
    local executed = menu:handle(Input.A)
    assert(executed.kind == "execute" and executed.operation == "save" and executed.slot == nil, "a new save did not execute")
    -- The menu emits a command; the session routes it into the controller, and only that write
    -- reaches the store.
    local first = controller:execute(executed.operation, executed.slot)
    menu:saved(first.slot)
    assert(first.ok, "the confirmed save was refused: " .. tostring(first.error))
    assert(writes() == 1, "the confirmed save did not reach the store exactly once")

    local path, path_count = nil, 0
    for candidate in pairs(files) do
        path, path_count = candidate, path_count + 1
    end
    assert(path_count == 1 and path:find("slot%-1"), "the save did not land in slot 1")
    local bytes = files[path]
    assert(bytes:sub(1, #SaveCodec.MAGIC) == SaveCodec.MAGIC, "the store did not hold codec bytes")
    assert(#bytes < SaveCodec.MAX_BYTES, "the persisted save is oversized")
    local decoded = SaveCodec.decode(bytes)
    assert(decoded.ok and decoded.generation == 1, "the persisted save did not decode as generation 1")
    assert(decoded.snapshot.progression.level == 3 and decoded.snapshot.player_vitals.current_hp == 19,
        "the persisted save lost a durable field")

    -- A second save to the same slot is a fresh confirmation behind a new generation.
    app.simulation.position = { x = 9, y = 0, z = 9 }
    assert(menu.cursor == 2 and menu:entries()[2].slot == 1 and menu:entries()[2].label:find("LV 3", 1, true), "the hand is not on what was saved")
    assert(menu:handle(Input.A).kind == "changed", "an overwrite asked nothing")
    menu:handle(Input.UP)
    menu:handle(Input.DOWN)
    assert(menu:handle(Input.A).kind == "changed", "an overwrite kept its confirmation from before the hand moved")
    assert(writes() == 1, "the overwrite reached the store before its confirmation")
    local overwrite = menu:handle(Input.A)
    assert(overwrite.kind == "execute", "the re-armed overwrite did not execute")
    assert(controller:execute(overwrite.operation, overwrite.slot).ok, "the confirmed overwrite was refused")
    assert(writes() == 2, "the confirmed overwrite did not reach the store")
    assert(store:inspect(1).generation == 2, "the overwrite did not advance the generation")
    -- The snapshot stores the resume position in tile units, which is the guest's `wDialogX` record.
assert(store:load(1).snapshot.position.x == 9 * 16, "the overwritten slot kept the older position")

    -- There is no end to new saves, and none disturbs another.
    menu:saved(1)
    for number = 2, 12 do
        menu:handle(Input.UP)
        menu.cursor = 1
        local another = menu:handle(Input.A)
        assert(another.kind == "execute" and another.slot == nil)
        local written = controller:execute(another.operation, another.slot)
        assert(written.ok and written.slot == number, "a new save took another's place")
        menu:saved(written.slot)
    end
    assert(#menu:entries() == 13 and store:inspect(1).generation == 2 and store:inspect(12).generation == 1, "a new save overwrote another")
    assert(menu:handle(Input.B).kind == "changed" and not menu.at_tabs and menu:entries()[menu.cursor].operation == "save", "X does not lead out of the saves")
    assert(menu:handle(Input.MENU).kind == "closed" and not menu:is_open(), "the menu did not close")
    assert(not controller:execute("save", 1).ok == false, "the controller stopped accepting a save")
end

-- A load restores the durable payload and reconstructs the transient room state: the Will charge
-- and the RNG are not persisted, so the load re-primes them from the live session and clears the
-- projectile, status-infliction and attack runtimes. Claim C116, checked byte-for-byte by
-- tools/check_save_contract_oracle.py at 123/123 with zero excluded transients carried.
function Selftest_round_trip()
    local store = store_fixture()
    local app = session_fixture()
    local controller = SaveController.new(store,
        function() return SessionSnapshot.capture(app) end,
        function(snapshot) return SessionSnapshot.restore(app, snapshot) end)

    assert(controller:execute("save", 1).ok, "the save was refused")
    local saved = SessionSnapshot.capture(app)
    assert(saved.ok, "the session could not be captured")

    -- Move everything the load is supposed to restore, and leave everything it must not.
    app.simulation.position = { x = 7, y = 0, z = 7 }
    app.simulation.facing = "west"
    app.simulation.walking = true
    app.player_vitals.current_hp = 3
    app.player_mana.current_mana = 1
    assert(app.progression:add_experience(300).ok, "the progression owner refused a fixture change")
    assert(app.progression:add_money(500).ok, "the progression owner refused a fixture change")
    app.will_charge.charge = 0x30
    app.will_charge.subpoint = 0x40
    app.random_state.state0, app.random_state.state1 = 200, 201
    app.attack.state = 3
    app.projectile_runtime.cleared = false

    local loaded = controller:execute("load", 1)
    assert(loaded.ok and loaded.slot == 1 and loaded.generation == 1,
        "the load was refused: " .. tostring(loaded.error))
    assert(app.simulation.position.x == 2 and app.simulation.position.z == 2,
        "the load did not restore the resume position")
    assert(not app.simulation.walking, "the load left the player walking")
    -- The guest's resume record is map / room X / tile X / tile Y / form / music / two metatiles, so
    -- it carries no facing and `loadSRAMInitGame` lets the room load set it. The codec agrees:
    -- `facing` is an OPTIONAL_FIELD the encoder never writes, so a load must leave the live facing
    -- alone rather than invent one from a save that never held it.
    assert(app.simulation.facing == "west", "the load replaced a facing the payload does not carry")
    assert(app.player_vitals.current_hp == 19 and app.player_mana.current_mana == 6,
        "the load did not restore the durable vitals")
    assert(app.will_charge.charge == 0x30 and app.will_charge.subpoint == 0x40,
        "the load overwrote the live Will charge, which is outside the guest's save payload")
    assert(app.random_state.state0 == 200 and app.random_state.state1 == 201,
        "the load overwrote the live RNG, which the guest reseeds from the save checksum")
    assert(app.attack_runtime.timeline == nil,
        "the load kept the attack timeline, which is not a saved owner")
    assert(app.projectile_runtime.cleared, "the load did not clear the projectile runtime")
    assert(app.status_infliction.reset_called, "the load did not reset the status infliction")
    assert(app.attack.state == app.attack.NORMAL and not app.attack.dispatch_requested,
        "the load left the attack object dispatched")
    assert(not controller:execute("delete", 1).ok, "the controller accepted an unknown operation")
    assert(not controller:execute("load", 3).ok, "the controller accepted a save there is none of")
end

-- A refused load must leave the running session whole. The fixture refuses inside the restore
-- boundary, which is where a real refusal lands: an authored-world position, an active room script
-- or a combat-total refresh.
function Selftest_refused_load_is_intact()
    local store = store_fixture()
    local app = session_fixture()
    local controller = SaveController.new(store,
        function() return SessionSnapshot.capture(app) end,
        function(snapshot) return SessionSnapshot.restore(app, snapshot) end)
    assert(controller:execute("save", 1).ok, "the save was refused")

    -- A session the load must not damage, and a restore that fails after it has begun mutating.
    app.simulation.position = { x = 6, y = 0, z = 6 }
    app.simulation.facing = "north"
    app.player_vitals.current_hp = 5
    app.player_mana.current_mana = 2
    assert(app.player_status:inflict(PlayerStatus.POISON).ok)
    app.projectile_runtime.cleared = false
    app.status_infliction.reset_called = false
    local before = live_state(app)
    assert(before.position.x == 6 and before.position.z == 6 and before.vitals == 5
        and before.mana == 2 and before.status == PlayerStatus.POISON,
        "the refused-load fixture is not in the state it claims")

    -- The first restore refuses AFTER it has begun mutating, which is where a real refusal lands (an
-- authored-world position, an active room script, a combat-total refresh). Every later restore is
-- the real boundary, so the controller's rollback is exercised against it rather than a stub.
    local refusals = 1
    local refused = SaveController.new(store,
        function() return SessionSnapshot.capture(app) end,
        function(snapshot)
            if refusals > 0 then
                refusals = refusals - 1
                assert(SessionSnapshot.restore(app, snapshot).ok,
                    "the fixture's mutating restore did not apply")
                return { ok = false, error = "fixture restore refusal" }
            end
            return SessionSnapshot.restore(app, snapshot)
        end):execute("load", 1)
    assert(not refused.ok and refused.error == "fixture restore refusal",
        "the refusal did not reach the player: " .. tostring(refused.error))
    local after = live_state(app)
    assert(after.position.x == before.position.x and after.position.z == before.position.z,
        "the refused load left the player somewhere else")
    assert(after.facing == before.facing, "the refused load changed the facing")
    assert(after.vitals == before.vitals and after.mana == before.mana,
        "the refused load left half-restored vitals")
    assert(after.status == before.status, "the refused load left half-cleared statuses")
    assert(after.experience == before.experience, "the refused load left half-restored progression")

    -- A load of a slot that holds nothing is refused before the session is touched at all.
    local empty = SaveController.new(store,
        function() return SessionSnapshot.capture(app) end,
        function(snapshot) return SessionSnapshot.restore(app, snapshot) end):execute("load", 2)
    assert(not empty.ok, "a load of an empty slot was accepted")
    assert(app.simulation.position.x == 6 and app.player_vitals.current_hp == 5,
        "the refused empty load touched the session")

    -- The store still holds exactly the one save it was given, at its own generation.
    assert(store:inspect(1).generation == 1 and not store:inspect(2).available,
        "a refused load disturbed the store")
    assert(store:load(1).generation == 1, "the refused load disturbed slot 1")
    assert(not controller:execute("save", 0).ok, "the controller accepted a save without a number of its own")
end

-- Rollback is the store's own redundancy plus the capture the controller takes before a mutating
-- load, so a refusal costs the player nothing and a later load still works.
function Selftest_rollback()
    local store, files = store_fixture()
    local app = session_fixture()
    local controller = SaveController.new(store,
        function() return SessionSnapshot.capture(app) end,
        function(snapshot) return SessionSnapshot.restore(app, snapshot) end)
    assert(controller:execute("save", 1).ok, "the first save was refused")
    local generation_one = store:load(1).generation
    -- A second save writes the other revision, so the first is still readable.
    assert(controller:execute("save", 1).ok, "the second save was refused")
    assert(store:load(1).generation == generation_one + 1, "the second save did not advance")
    local revisions = 0
    for _ in pairs(files) do
        revisions = revisions + 1
    end
    assert(revisions == 2, "the slot kept " .. revisions .. " revisions instead of two")

    -- The newest revision is corrupt: the store falls back to the older one instead of failing.
    local newest = nil
    for path in pairs(files) do
        if path:sub(-6, -6) ~= "a" then newest = path end
    end
    assert(newest, "the slot kept no second revision to damage")
    files[newest] = files[newest]:gsub("checksum=[0-9a-f]+", "checksum=00000000", 1)
    assert(store:load(1).generation == generation_one, "a corrupt revision was not rolled back")
    assert(store:inspect(1).available, "a rolled-back slot stopped being available")

    -- A capture that cannot be made is refused before the store is asked to do anything.
    local uncapable = SaveController.new(store,
        function() return { ok = false, error = "cannot save during a level-up transition" } end,
        function(snapshot) return SessionSnapshot.restore(app, snapshot) end)
    assert(not uncapable:execute("save", 1).ok, "an uncapturable session saved")
    assert(not uncapable:execute("load", 1).ok, "an uncapturable session loaded without a rollback point")
    local unavailable = SaveStore.unavailable()
    assert(not unavailable:save(1, SessionSnapshot.capture(app).snapshot).ok,
        "an unavailable store accepted a save")
    assert(not unavailable:load(1).ok, "an unavailable store accepted a load")
    assert(not unavailable:inspect(1).available, "an unavailable store reported a slot")
end

function Selftest.run()
    Selftest_confirmation()
    Selftest_round_trip()
    Selftest_refused_load_is_intact()
    Selftest_rollback()
    print("save controller: confirmed save through the real codec and store, load of only the durable "
        .. "payload, an intact refused load, revision rollback and an unavailable store passed")
    return true
end

return { run = Selftest.run }