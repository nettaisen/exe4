--!strict
-- JunkMan's Poltrgst (chip 0x17D), his second charged move, as EXE4.5's JunkMan charges it (its 0x08023DDA) and as
-- JunkSoul does: every obstacle on the field thrown at the other side; with none it does nothing. Its damage and charge
-- time are EXE4.5's.

local other_navi = require("../other_navi")
local poltergeist = require("../../chips/poltergeist").poltergeist

return new.weapon {
    id = "junkman/poltergeist",
    charge_ticks = other_navi.charge_ticks(90),
    setup = function(navi: Object): Chip
        other_navi.load_charged_chip(navi, poltergeist, 60, 20)
        return poltergeist
    end,
}
