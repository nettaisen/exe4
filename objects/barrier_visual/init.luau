--!strict
-- EXE4's barrier visual (effect object 7, 0x080E2418: EXE5's and EXE6's code, @exelib/barriers/visual, with EXE4's
-- differences): it sits on its navi and follows the navi's barrier (the collision data's): up, it shows; worn down,
-- it goes down (and comes back up when the barrier has HP again); with the barrier gone, it goes. The navi links it
-- (`barrier_visual`: EXE4's object +0x50, which 0x08012DEC clears with the barrier), and hides and shows it with
-- itself (its `shown`, +0x0C). As EXE5's: no blown action (wind takes EXE4's barrier away at once). EXE4's own: no
-- test of its navi's being on the field (0x080E24A4), its sprite stepped paused or not (0x080144BC), running while
-- paused only until the fight starts, placed by a table of offsets by its navi's number (NaviStats +0x23: 0x080E2572,
-- or 0x080E2558 for an aura, type 6 on), not an attach point, its spawn (0x080E2622) taking its navi's side alone, and
-- another navi than MegaMan's hiding part 6 whatever its look (0x080E247A).

local common = require("@exelib/barriers/visual")
local panels = require("@exelib/panels")

local visual = {}

-- What the auras show (types 6 and 7: 0x080E23D8).
local AURA = asset.sprite("aura")
local PART_6: HiddenParts = { [6] = true }

local made = common.make {
    id = "barrier_visual",
    blows = false,
    hides_off_field = false,
    -- 0x080E2572 and 0x080E2558 by the navi's number.
    offset = function(owner: Object, b: Barrier): (number, number)
        local navi = battle.navi(owner.alliance).navi :: Exe4NaviFields
        local at = if b.look.sprite == AURA then navi.aura else navi.barrier
        return at[1] * panels.side_direction(owner.alliance), at[2]
    end,
    hidden_parts = function(owner: Object, b: Barrier): HiddenParts
        return if battle.navi(owner.alliance).navi.forms ~= nil then b.look.hidden_parts else PART_6
    end,
    stops_running_paused_in_fight = true,
    steps_paused = true,
    side_only = true,
}

visual.kind = made.kind

-- 0x080E2622: `b`'s visual on `navi`, which links it; it runs while paused (until the fight starts) and shows with
-- its navi. (Spawned at the caller's registers; its init places it.)
visual.spawn = made.spawn

return visual
