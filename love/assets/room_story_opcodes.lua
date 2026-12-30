-- The script opcodes this port decodes and executes, one row per opcode of scriptOpcodeTable 02:4576.
-- One row per opcode this interpreter decodes AND executes. `handler` is the bank $00 CPU address
-- the guest's own dispatch table points that opcode at, and the comment names the disassembly
-- routine. Anything absent from this table is not a guess: the decoder stops there and the runner
-- refuses by name and address, because the alternative -- accepting the byte and skipping its
-- effect -- is a room script that looks like it ran.
--
-- `shape` is the instruction's operand form, taken from the handler's own reads of the script
-- pointer: `getNextScriptInstruction` (bank00 $3727) leaves HL past the opcode byte, so a handler
-- that never reads [HL] consumes nothing and one that reads twice consumes two operand bytes.
local Guest = require("love.assets.guest_addresses")
local OP = {
    [0x00] = { name = "end", shape = "none", handler = Guest.scriptOpCodeEND.address },
    [0x01] = { name = "else", shape = "else", handler = Guest.scriptOpCodeJR.address },
    [0x02] = { name = "call", shape = "call", handler = Guest.scriptOpCodeCall.address },
    [0x03] = { name = "loop", shape = "loop", handler = Guest.scriptOpCodeLoop.address },
    [0x04] = { name = "message", shape = "message", handler = Guest.scriptOpCodeMsg.address },
    [0x08] = { name = "if_flags", shape = "conditions", handler = Guest.scriptOpCodeIfFlags.address },
    [0x09] = { name = "if_equipped", shape = "conditions", handler = Guest.scriptOpCodeIfEquiped.address },
    [0x0A] = { name = "if_inventory", shape = "conditions", handler = Guest.scriptOpCodeIfInventory.address },
    [0x0B] = { name = "if_triggered_on", shape = "conditions", handler = Guest.scriptOpCodeIfTriggeredOnBy.address },
    [0x0C] = { name = "if_triggered_off", shape = "conditions", handler = Guest.scriptOpCodeIfTriggeredOffBy.address },
    -- scriptOpCodeFullHealDummyFA, bank00 $3947. The dispatch table points 27 opcodes at this one
    -- routine: $12/$13, $22/$23 ... $72/$73 (the two slots each NPC row leaves where a walk-speed
    -- pair used to be), $82/$83, $8c/$8d/$8e, $92/$93, $c0, $f1/$f2, $f5, $f7 and $fa.
    [0x12] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x13] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x22] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x23] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x32] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x33] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x42] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x43] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x52] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x53] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x62] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x63] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x72] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x73] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x80] = { name = "player_step", shape = "none", handler = Guest.scriptOpCodePlayerStepForward.address },
    [0x82] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x83] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x8C] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x8D] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x8E] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x92] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0x93] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xA0] = { name = "player_on_chocobo", shape = "none", handler = Guest.scriptOpCodePlayerOnChocobo.address },
    [0xA1] = { name = "player_on_chocobot", shape = "none", handler = Guest.scriptOpCodePlayerOnChocobot.address },
    [0xAB] = { name = "clear_room_history", shape = "none", handler = Guest.scriptOpCodeClearRoomHistory.address },
    [0xB0] = { name = "set_room_tile", shape = "room_tile", handler = Guest.scriptOpCodeSetRoomTile.address },
    [0xBA] = { name = "special_effect", shape = "special_effect", handler = Guest.scriptOpCodeCreateEffect.address },
    [0xBC] = { name = "fade_to_normal", shape = "none", handler = Guest.scriptOpCodeFadeToNormal.address },
    [0xBD] = { name = "fade_to_black", shape = "none", handler = Guest.scriptOpCodeFadeToBlack.address },
    [0xBF] = { name = "flash_screen", shape = "none", handler = Guest.scriptOpCodeFlashScreen.address },
    [0xC0] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xC1] = { name = "full_mana", shape = "none", handler = Guest.scriptOpCodeFullMana.address },
    [0xC2] = { name = "clear_status", shape = "u8", handler = Guest.scriptOpCodeClearStatus.address },
    [0xC3] = { name = "alt_nop", shape = "none", handler = Guest.scriptOpCodeAltNOP.address },
    [0xC4] = { name = "give_status", shape = "u8", handler = Guest.scriptOpCodeGiveStatus.address },
    [0xC5] = { name = "set_location_flags", shape = "u8", handler = Guest.scriptOpCodeSetLocationFlags.address },
    [0xC7] = { name = "rng", shape = "none", handler = Guest.scriptOpCodeRNG.address },
    [0xCC] = { name = "halt", shape = "none", handler = Guest.scriptOpCodeHalt.address },
    [0xD0] = { name = "give_money", shape = "u16le", handler = Guest.scriptOpCodeGiveMoney.address },
    [0xD1] = { name = "take_money", shape = "u16le", handler = Guest.scriptOpCodeTakeMoney.address },
    [0xD2] = { name = "give_xp", shape = "u16le", handler = Guest.scriptOpCodeGiveXP.address },
    [0xD4] = { name = "give_item", shape = "u8", handler = Guest.scriptOpCodeGiveItem.address },
    [0xD5] = { name = "remove_item", shape = "u8", handler = Guest.scriptOpCodeRemoveItemFromInventory.address },
    [0xD6] = { name = "give_magic", shape = "u8", handler = Guest.scriptOpCodeGiveMagic.address },
    [0xD7] = { name = "remove_magic", shape = "u8", handler = Guest.scriptOpCodeRemoveMagicFromInventory.address },
    [0xD8] = { name = "give_equipment", shape = "u8", handler = Guest.scriptOpCodeGiveEquipment.address },
    [0xD9] = { name = "remove_equipment", shape = "u8", handler = Guest.scriptOpCodeRemoveEquipmentFromInventory.address },
    [0xDA] = { name = "set_flag", shape = "u8", handler = Guest.scriptOpCodeSetFlag.address },
    [0xDB] = { name = "clear_flag", shape = "u8", handler = Guest.scriptOpCodeClearFlag.address },
    [0xE0] = { name = "open_north_door", shape = "none", handler = Guest.scriptOpCodeOpenNorthDoor.address },
    [0xE1] = { name = "close_north_door", shape = "none", handler = Guest.scriptOpCodeCloseNorthDoor.address },
    [0xE2] = { name = "open_south_door", shape = "none", handler = Guest.scriptOpCodeOpenSouthDoor.address },
    [0xE3] = { name = "close_south_door", shape = "none", handler = Guest.scriptOpCodeCloseSouthDoor.address },
    [0xE4] = { name = "open_east_door", shape = "none", handler = Guest.scriptOpCodeOpenEastDoor.address },
    [0xE5] = { name = "close_east_door", shape = "none", handler = Guest.scriptOpCodeCloseEastDoor.address },
    [0xE6] = { name = "open_west_door", shape = "none", handler = Guest.scriptOpCodeOpenWestDoor.address },
    [0xE7] = { name = "close_west_door", shape = "none", handler = Guest.scriptOpCodeCloseWestDoor.address },
    [0xEC] = { name = "run_room_script", shape = "none", handler = Guest.scriptOpCodeRunRoomScript.address },
    [0xF0] = { name = "delay", shape = "u8", handler = Guest.scriptOpCodeDelay.address },
    [0xF3] = { name = "load_room_instant", shape = "room_load", handler = Guest.scriptOpCodeLoadRoomInstant.address },
    [0xF4] = { name = "load_room", shape = "room_load", handler = Guest.scriptOpCodeLoadRoom.address },
    [0xF1] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xF2] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xF5] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xF6] = { name = "open_shop", shape = "u8", handler = Guest.scriptOpCodeOpenShop.address },
    [0xF7] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xF8] = { name = "set_music", shape = "u8", handler = Guest.scriptOpCodeSetMusic.address },
    [0xF9] = { name = "sound_effect", shape = "u8", handler = Guest.scriptOpCodeSFX.address },
    [0xFA] = { name = "full_heal", shape = "none", handler = Guest.scriptOpCodeFullHealDummyFA.address },
    [0xFB] = { name = "shake_screen", shape = "none", handler = Guest.scriptOpCodeShakeScreen.address },
    [0xFC] = { name = "set_npc_types", shape = "u8", handler = Guest.scriptOpCodeSetNPCTypes.address },
    [0xFD] = { name = "spawn_npc", shape = "u8", handler = Guest.scriptOpCodeSpawnNPC.address },
}

-- The NPC script-movement families. The guest spells one block out eight times over -- once per NPC
-- row for objects 7..13 (scriptOpCodeNpc1..7) and once for the follower -- and every handler is the
-- same six instructions: `call checkForFollower / add A, row / ld C, A / ld A, behavior / call
-- scriptObjectBehaviorMove / ret`. So the row base and the operation offset are all that differ, and
-- both are stated here once instead of eighty times.
--
-- `handler` is the guest's own handler, checked against bank02 $4576 by
-- tools/check_room_script_opcodes.py; `behavior` is the byte the handler loads into A and
-- scriptObjectBehaviorMove ($2879) hands to bank03 objectBehaviorMove ($4B70), which stores it in the
-- NPC's runtime record. `npc` is the row number the handler adds to checkForFollower's answer, so a
-- mounted follower shifts it up one record exactly as bank00 $125F does.
--
-- `slot` is the offset within the row's opcode block: the guest leaves $x2/$x3 for
-- scriptOpCodeFullHealDummyFA and $xC-$xF for scriptOpCodeNOP, which is why a row's movement opcodes
-- are $10, $11, $16, $17, $18, $1A and $1B rather than nine consecutive bytes. The handler offsets are
-- the guest's own: NPC row N's block starts at $125C + (N - 1) * $74, so
-- scriptOpCodeNpc1StepForward is $125C and scriptOpCodeNpc7WalkSpeedDefault is $157C.
--
-- The tenth operation, set-position (slot $09), reads two one-based tile operands, so it has a shape of
-- its own (scriptNpcSetPosition 00:123E).
local MOVEMENT_ROW_STRIDE = 0x74
local MOVEMENT_OPERATIONS = {
    { slot = 0x00, offset = 0x00, follower_offset = 0x00, name = "npc_step_forward", behavior = 0x04 },
    { slot = 0x01, offset = 0x0C, follower_offset = 0x0D, name = "npc_step_backward", behavior = 0x05 },
    { slot = 0x06, offset = 0x18, follower_offset = 0x1A, name = "npc_face_right", behavior = 0x1C },
    { slot = 0x07, offset = 0x24, follower_offset = 0x27, name = "npc_face_left", behavior = 0x1D },
    { slot = 0x04, offset = 0x30, follower_offset = 0x34, name = "npc_face_up", behavior = 0x1E },
    { slot = 0x05, offset = 0x3C, follower_offset = 0x41, name = "npc_face_down", behavior = 0x1F },
    { slot = 0x08, offset = 0x48, follower_offset = 0x4E, name = "npc_delete" },
    { slot = 0x0A, offset = 0x5C, follower_offset = 0x6E, name = "npc_walk_speed_4", behavior = 0x0E },
    { slot = 0x0B, offset = 0x68, follower_offset = 0x7B, name = "npc_walk_speed_default",
        behavior = 0x0F },
}

-- No handler in this family reads a byte from the script pointer, so a decoded movement instruction is
-- exactly its opcode byte and `shape` is one shape for all of them.
--
-- `npc_row` is the row number the handler adds to checkForFollower's answer, so 0 is NPC 1 and 6 is
-- NPC 7. The follower's row loads C with $00 in place of an `add A, row`, so its row number is also 0
-- -- the guest really does send both it and NPC 1 to the same record -- and `follower` is what tells
-- the two apart, because the follower's handlers branch to noFollower while the NPC rows do not.
for _, operation in ipairs(MOVEMENT_OPERATIONS) do
    for row = 0, 6 do
        OP[0x10 + row * 0x10 + operation.slot] = {
            name = operation.name,
            shape = "npc_movement",
            handler = Guest.scriptOpCodeNpc1StepForward.address + row * MOVEMENT_ROW_STRIDE + operation.offset,
            npc_row = row,
            follower = false,
            behavior = operation.behavior,
        }
    end
    -- The follower row is $90-$9B with its handlers at $1606-$168D: the same six instructions, with
    -- `ld C, $00` where the NPC rows add their row number and a `jr NZ, noFollower` in front of every
    -- operation but set-position, which steps over its two operands when there is no follower.
    OP[0x90 + operation.slot] = {
        name = operation.name,
        shape = "npc_movement",
        handler = Guest.scriptOpCodeFollowerStepForward.address + operation.follower_offset,
        npc_row = 0,
        follower = true,
        behavior = operation.behavior,
    }
end

-- scriptOpCodeNOP, bank00 $3f01: `call getNextScriptInstruction` and nothing else. The dispatch
-- table points 48 opcodes at it -- the gaps each NPC row leaves where a second walk-speed pair used
-- to be, plus a handful of spare slots -- so a script that reaches one of those slots runs on in
-- the guest. Refusing here would stop a script the game itself walks straight through, which is the
-- opposite of failing loudly: it would fail on an operation the guest defines as doing nothing.
for _, opcode in ipairs({
    0x05, 0x06, 0x07, 0x0D, 0x0E, 0x0F, 0x1C, 0x1D, 0x1E, 0x1F,
    0x2C, 0x2D, 0x2E, 0x2F, 0x3C, 0x3D, 0x3E, 0x3F, 0x4C, 0x4D,
    0x4E, 0x4F, 0x5C, 0x5D, 0x5E, 0x5F, 0x6C, 0x6D, 0x6E, 0x6F,
    0x7C, 0x7D, 0x7E, 0x7F, 0x9E, 0x9F, 0xA7, 0xA8, 0xB1, 0xB2,
    0xB3, 0xB4, 0xB5, 0xBB, 0xCD, 0xCE, 0xCF, 0xDF,
}) do
    OP[opcode] = { name = "nop", shape = "none", handler = Guest.scriptOpCodeNOP.address }
end

-- scriptOpCodeNpcNSetPosition: `checkForFollower / add A, row / ld C, A / call scriptNpcSetPosition`.
for row = 0, 6 do
    OP[0x19 + row * 0x10] = { name = "npc_set_position", shape = "npc_position",
        handler = Guest.scriptOpCodeNpc1SetPosition.address + row * MOVEMENT_ROW_STRIDE, npc_row = row, follower = false }
end
OP[0x99] = { name = "npc_set_position", shape = "npc_position", handler = Guest.scriptOpCodeFollowerSetPosition.address, npc_row = 0, follower = true }

-- Operations the host performs (love/app/story_operations.lua); each names its handler in bank $00.
local HOST = {
    [0x81] = { "player_step_backward", "none", Guest.scriptOpCodePlayerStepBackwards.address },
    [0x84] = { "player_face_up", "none", Guest.scriptOpCodePlayerDirectionUp.address },
    [0x85] = { "player_face_down", "none", Guest.scriptOpCodePlayerDirectionDown.address },
    [0x86] = { "player_face_right", "none", Guest.scriptOpCodePlayerDirectionRight.address },
    [0x87] = { "player_face_left", "none", Guest.scriptOpCodePlayerDirectionLeft.address },
    [0x88] = { "set_fast_movement", "none", Guest.scriptOpCodeSetFastMovement.address },
    [0x89] = { "clear_fast_movement", "none", Guest.scriptOpCodeClearFastMovement.address },
    [0x8A] = { "player_set_position", "pair", Guest.scriptOpCodePlayerSetPosition.address },
    [0x8B] = { "player_jump", "u8", Guest.scriptOpCodePlayerJump.address },
    [0x8F] = { "wait_movement", "none", Guest.scriptOpWaitWhileMovement.address },  -- scriptOpWaitWhileMovement
    [0x9C] = { "give_follower", "u8", Guest.scriptOpCodeGiveFollower.address },
    [0x9D] = { "give_follower", "u8", Guest.scriptOpCodeGiveFollower_Dup.address },
    [0xA2] = { "player_on_chocoboat", "none", Guest.scriptOpCodePlayerOnChocobotWater.address },
    [0xA3] = { "player_in_minecart", "none", Guest.scriptOpCodePlayerInMinecart.address },
    [0xA4] = { "player_normal_sprite", "none", Guest.scriptOpCodeSetPlayerNormalSprite.address },
    [0xA5] = { "player_hurt_sprite", "none", Guest.scriptOpCodeSetPlayerHurtSprite.address },
    [0xA6] = { "player_laydown_sprite", "none", Guest.scriptOpCodeSetPlayerLaydownSprite.address },
    [0xA9] = { "check_can_open_map", "none", Guest.scriptOpCodeCheckIfCanOpenMap.address },
    [0xAA] = { "clear_player_attack", "none", Guest.scriptOpCodeClearPlayerAttack.address },
    [0xAC] = { "open_map", "none", Guest.scriptOpCodeOpenMap.address },
    [0xAD] = { "wait_map_close", "none", Guest.scriptOpCodeWaitMapClose.address },
    [0xAE] = { "close_map", "none", Guest.scriptOpCodeCloseMap.address },
    [0xAF] = { "change_into_empty_chest", "none", Guest.scriptOpCodeChangeIntoEmptyChest.address },
    [0xB6] = { "letterbox_effect", "none", Guest.scriptOpCodeSetLetterboxGraphicEffect.address },
    [0xB7] = { "normal_effect", "none", Guest.scriptOpCodeSetNormalGraphicEffect.address },
    [0xB8] = { "dark_effect", "none", Guest.scriptOpCodeSetDarkGraphicEffect.address },
    [0xB9] = { "clear_dark_effect", "none", Guest.scriptOpCodeClearDarkGraphicEffect.address },
    [0xBE] = { "fade_to_white", "none", Guest.scriptOpCodeFadeToWhite.address },
    [0xC6] = { "name_entry", "none", Guest.scriptOpCodeStartNameEntry.address },
    [0xC8] = { "reset_game", "none", Guest.scriptOpCodeResetGame.address },
    [0xC9] = { "chest_script_1", "script_index", Guest.scriptOpCodeSetChestOpenScript1.address },
    [0xCA] = { "chest_script_2", "script_index", Guest.scriptOpCodeSetChestOpenScript2.address },
    [0xCB] = { "chest_script_3", "script_index", Guest.scriptOpCodeSetChestOpenScript3.address },
    [0xD3] = { "take_xp", "u16le", Guest.scriptOpCodeTakeXP.address },
    [0xDC] = { "text_speed_lock", "none", Guest.scriptOpCodeTextSpeedLockOn.address },
    [0xDD] = { "text_speed_unlock", "none", Guest.scriptOpCodeTextSpeedLockOff.address },
    [0xDE] = { "take_equipped_item", "none", Guest.scriptOpCodeTakeEquipedItem.address },
    [0xE8] = { "scroll_down", "none", Guest.scriptOpCodeScrollRoomDown.address },
    [0xE9] = { "scroll_up", "none", Guest.scriptOpCodeScrollRoomUp.address },
    [0xEA] = { "scroll_left", "none", Guest.scriptOpCodeScrollRoomLeft.address },
    [0xEB] = { "scroll_right", "none", Guest.scriptOpCodeScrollRoomRight.address },
    [0xEF] = { "set_next_room", "pair", Guest.scriptOpCodeSetNextRoom.address },
    [0xFE] = { "spawn_boss", "u8", Guest.scriptOpCodeSpawnBoss.address },
}
local HOST_NAMES = {}
for opcode, row in pairs(HOST) do
    OP[opcode] = { name = row[1], shape = row[2], handler = row[3], host = true }
    HOST_NAMES[row[1]] = true
end
OP[0xED] = { name = "run_exit_script", shape = "none", handler = Guest.scriptOpCodeRunRoomExitScript.address }
OP[0xEE] = { name = "run_all_killed_script", shape = "none", handler = Guest.scriptOpCodeRunRoomAllKilledScript.address }

return { table = OP, host_names = HOST_NAMES }
