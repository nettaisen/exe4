--!strict
-- Roll's second charged move (`roll/barrier`, docs/design/exe4-navis.md §4.3): the Barrier chip (0x87), 10 HP, as
-- EXE4.5's buttons use it (its 0x080B4550's action 0x0C), dimming the field, at its charge time.

local barrier_chip = require("../../chips/barrier").barrier
local other_navi = require("../other_navi")

return {
    weapon = new.weapon {
        id = "roll/barrier",
        charge_ticks = other_navi.charge_ticks(180),
        setup = function(navi: Object): Chip
            navi:load_chip_attack(barrier_chip)
            return barrier_chip
        end,
    },
}
