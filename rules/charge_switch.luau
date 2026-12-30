--!strict
-- What the other navis' players do with X and Y (docs/design/exe4-navis.md §4.3; nettai's own: EXE4.5's player puts one
-- of a navi's commands on L and one on R before the battle), in the fight and on the custom screens: X puts the other of
-- the navi's two charged moves on, and Y does too, but WindMan's, which turns his wind around: the other of his two B+Left
-- specials on (navis/windman/gale), and the wind that blows with it.
-- Holding B charges the one that is on; a switch starts the charge over; a round starts on the first, as its setup loads
-- it.

local gale = require("../navis/windman/gale")
local navi_status = require("@exelib/navi_status")
local other_navi = require("../navis/other_navi")
local wind = require("../objects/wind")

-- What the player alone hears as either switches: a soul's change's, as the navi switch of EXE5's party battle has
-- EXE5's.
local SWITCHED = asset.sound("soul_change")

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
        if weapons.second_back_special then
            -- (To turn the wind that blows is a use of it: EXE4.5's other command.)
            if navi.back_special_cooldown ~= 0 then
                return
            end
            local special = if stats.back_special_weapon == weapons.back_special
                then weapons.second_back_special
                else weapons.back_special
            stats.back_special_weapon, navi.back_special_weapon = special, special
            if wind.turn(side, special == gale.fan) then
                navi.back_special_cooldown = other_navi.BACK_SPECIAL_TICKS
            end
            battle.play_sound_for(side, SWITCHED)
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
    battle.play_sound_for(side, SWITCHED)
end

return charge_switch
