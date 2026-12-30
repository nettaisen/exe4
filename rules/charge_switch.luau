--!strict
-- The other navis' two charged moves, which their player's X and Y switch between in battle (docs/design/exe4-navis.md
-- §4.3; nettai's own: EXE4.5's player puts one of a navi's commands on L and one on R before the battle). Holding B
-- charges the one that is on; a switch starts the charge over; a round starts on the first, as its setup loads it. They
-- switch on the custom screen too.

local navi_status = require("@exelib/navi_status")

-- The rules' `charge_switch`: the move at `place` on. Not while the fight is paused or dimmed, nor once it is over.
local function charge_switch(side: number, place: number)
    local navi = battle.player(side)
    if not navi or battle.over() or (battle.fighting() and (battle.paused() or battle.dimmed())) then
        return
    end
    local stats = battle.navi(side)
    local weapons = stats.navi.weapons :: FormWeapons
    local move = if place == 0 then weapons.charge_shot else weapons.second_charge_shot
    if stats.charge_shot_weapon == move then
        return
    end
    stats.charge_shot_weapon, navi.charge_shot_weapon = move, move
    navi_status.reset_charge(navi)
end

return charge_switch
