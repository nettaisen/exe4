--!strict
-- The swirls on WindMan's head (actor #0x5C's sprite rows 2 and 3, 10-28 and 10-29; their Param2 1: with the fight on,
-- they follow him from their first update): his chips' WindMan (./navi) wears the front one, the navi (navis/windman)
-- both. (Rows 2 and 3's follow, 0x080CCEF4, sets their animation 1 while the object at the word their +0x60 points at
-- has Param1 0: the navi's points at his +0x60, the wind his own moves set, so they turn the other way while it blows
-- away from him; the chip's at his +0x64, which he never sets.)

local face = require("@exelib/numberman/face")
local wind = require("../../objects/wind")

local function anim(wearer: Object): number
    return if wind.pushes(wearer) then 1 else 0
end

return {
    front = face.make {
        id = "windman/swirl",
        sprite = asset.sprite("windman_swirl"),
        follows_in_fight = true,
        anim = anim,
    },
    back = face.make {
        id = "windman/swirl_back",
        sprite = asset.sprite("windman_swirl_back"),
        follows_in_fight = true,
        anim = anim,
    },
}
