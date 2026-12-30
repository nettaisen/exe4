--!strict
-- ProtoMan's charged moves (docs/design/exe4-navis.md §4.3): LongSwrd (chip 0x32), as EXE4.5's ProtoMan charges it, at
-- EXE4.5's damage and charge time, and WideSwrd (chip 0x31), ProtoSoul's, at the same: nettai's own numbers, to tune.
-- Each loads its chip as the attack and starts its use, the swords' action 0x0A (chips/sword), as a soul's routine does
-- (0x0800D148).

local other_navi = require("../other_navi")
local sword_chips = require("../../chips/sword")

local swords = {}

local DAMAGE, PER_ATTACK, CHARGE = 40, 20, 40

local function sword(id: string, chip: Chip): Weapon
    return new.weapon {
        id = id,
        charge_ticks = other_navi.charge_ticks(CHARGE),
        setup = function(navi: Object): Chip
            other_navi.load_charged_chip(navi, chip, DAMAGE, PER_ATTACK)
            return chip
        end,
    }
end

swords.long_sword = sword("protoman/long_sword", sword_chips.long_sword)
swords.wide_sword = sword("protoman/wide_sword", sword_chips.wide_sword)

return swords
