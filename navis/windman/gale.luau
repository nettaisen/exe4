--!strict
-- WindMan's wind (objects/wind, as WindSoul's), which he has one of at a time (+0x60). B+Left starts the one
-- that is on, which pulls (`gale.fan`) or pushes (`gale.wind`), in place of the other if that blows, as EXE4.5's two
-- commands do; the same one again ends it, which is nettai's own. Y only chooses (rules/charge_switch). It ends by itself
-- after 300 ticks, and with him: nettai's limit, for the original's blows until his next.

local other_navi = require("../other_navi")
local wind = require("../../objects/wind")

local gale = {}

local TICKS = 300

-- (No wind while a fan of his side's blows.) He waves (animation 16) and stands again after 15 ticks.
gale.action = new.action {
    id = "windman/gale/action",
    state = { timer = schema.i16 },
    update = function(me: Object, s: { timer: number })
        if me.step_init == 0 then
            me.step_init = 4
            me:set_animation(16)
            s.timer = 15
            -- (As EXE4.5's, a wind costs where one starts.)
            local pulls = me.back_special_weapon == gale.fan
            if wind.navi_pulls(me.alliance) == pulls then
                wind.stop(me.alliance)
            elseif wind.navi(me, { pulls = pulls, ticks = TICKS }) then
                me.back_special_cooldown = other_navi.BACK_SPECIAL_TICKS
            end
        end
        s.timer -= 1
        if s.timer < 0 then
            me:set_animation(0)
            me:exit_attack(true)
        end
    end,
}

local function weapon(id: string): Weapon
    return new.weapon {
        id = id,
        -- (A B+Left special, which nothing charges.)
        charge_ticks = { 60, 60, 60, 60, 60, 60 },
        setup = function(navi: Object): Action
            other_navi.charged_attack(navi, { damage = 0, per_attack = 0, counter = 0, element = Element.null })
            return gale.action
        end,
    }
end

gale.fan = weapon("windman/fan")
gale.wind = weapon("windman/wind")

return gale
