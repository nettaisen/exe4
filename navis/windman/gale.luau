--!strict
-- WindMan's wind (objects/wind, as WindSoul's), which he has one of at a time (+0x60). His charged moves start it anew,
-- and B+Left turns it on and off (`windman/gale`: EXE4.5's commands turn it on, one way each). It ends by itself after
-- 300 ticks, and with him: nettai's limit, for the original's blows until his next.

local other_navi = require("../other_navi")
local wind = require("../../objects/wind")

local gale = {}

local TICKS = 300

-- Start it anew: toward him (`pulls`) or away. (None while a fan of his side's blows.)
function gale.start(navi: Object, pulls: boolean)
    wind.navi(navi, { pulls = pulls, ticks = TICKS })
end

-- On, it pulls, as his tornados' does. He waves it on or off (animation 16) and stands again after 15 ticks.
gale.action = new.action {
    id = "windman/gale/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: { timer: number })
        if me.step_init == 0 then
            me.step_init = 4
            me:set_animation(16)
            s.timer = 15
            if not wind.stop(me.alliance) then
                gale.start(me, true)
            end
        end
        s.timer -= 1
        if s.timer < 0 then
            me:set_animation(0)
            me:exit_attack(true)
        end
    end,
}

gale.weapon = new.weapon {
    id = "windman/gale",
    -- (A B+Left special, which nothing charges.)
    charge_ticks = { 60, 60, 60, 60, 60, 60 },
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 0, per_attack = 0, counter = 0, element = Element.null })
        return gale.action
    end,
}

return gale
