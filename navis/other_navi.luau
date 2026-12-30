--!strict
-- What EXE4's navis other than MegaMan (NaviStats +0x23, 1 to 12) share.

local other_navi = {}

-- What his body hits for, times his level (NaviStats +0x25, his base HP in hundreds: `navi_variant`): 0x0800DE14's,
-- which a navi's init sets (MegaMan's stays 0).
local BODY_DAMAGE = 10

-- 0x0800DE14: the damage his body does to what runs into him (its hit modifier the engine's, as every player's).
function other_navi.set_body_damage(navi: Object)
    navi.damage_word = BODY_DAMAGE * battle.navi(navi.alliance).navi_variant
end

return other_navi
