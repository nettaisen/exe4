--!strict
-- What the other navis' players do with X and Y (docs/design/exe4-navis.md §4.3; nettai's own: EXE4.5's player puts one
-- of a navi's commands on L and one on R before the battle), in the fight and on the custom screens: X puts the other of
-- the navi's two charged moves on, and Y does too, but WindMan's, which turns his wind around (navis/windman/gale).
-- Holding B charges the one that is on; a switch starts the charge over; a round starts on the first, as its setup loads
-- it.

local gale = require("../navis/windman/gale")
local navi_status = require("@exelib/navi_status")

-- The rules' `charge_switch`: the move at `place` on, or what his Y does (2). Not while a chip dims the battle, nor once
-- it is over.
local function charge_switch(side: number, place: number)
    local navi = battle.player(side)
    if not navi or battle.over() or battle.dimmed() then
        return
    end
    local stats = battle.navi(side)
    local weapons = stats.navi.weapons :: FormWeapons
    if place == 2 then
        if weapons.back_special == gale.weapon then
            gale.turn(navi)
            return
        end
        place = if stats.charge_shot_weapon == weapons.charge_shot then 1 else 0
    end
    local move = if place == 0 then weapons.charge_shot else weapons.second_charge_shot
    if stats.charge_shot_weapon == move then
        return
    end
    stats.charge_shot_weapon, navi.charge_shot_weapon = move, move
    navi_status.reset_charge(navi)
end

return charge_switch
