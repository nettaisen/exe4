--!strict
-- ThunderMan's first charged move (`thunderman/lightning`, docs/design/exe4-navis.md §4.3): lightning on the other
-- side's navi (action 0x56, 0x080F21B0) at EXE4.5's damage and charge time. He blinks where he stands, waits 30 ticks,
-- then calls a bolt down on the panel the navi is on (animation 10; his chips' bolt, ../../chips/thunderman/thunder,
-- which leaves these panels whole) three times, 30 ticks apart. Confused or blind, he calls them down anywhere.

local moves = require("../moves")
local other_navi = require("../other_navi")
local thunder = require("../../chips/thunderman/thunder")

local lightning = {}

local ANIM = 10
local BOLTS, BETWEEN = 3, 30

local function strike(me: Object)
    local x, y: number
    local navi = battle.player(1 - me.alliance)
    if me.status.confused or me.status.blind then
        x = battle.rng_positive() % 6 + 1
        y = battle.rng_positive() % 3 + 1
    elseif navi then
        x, y = navi.panel_x, navi.panel_y
    else
        x, y = 0, 0
    end
    thunder.spawn(me, x, y, me.attack_word, false)
end

lightning.action = moves.action("thunderman/lightning/action", {
    moves.blink_out,
    -- 0x080F2206.
    function(me: Object, t: number): boolean
        local over = moves.blink_in(me, t)
        if over then
            me.status.moving = false
        end
        return over
    end,
    -- 0x080F2244.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 0
        end
        return t == 30
    end,
    -- 0x080F2268.
    function(me: Object, t: number): boolean
        if t == BOLTS * BETWEEN then
            return true
        end
        if t == 0 then
            me.anim = ANIM
            me:open_counter_window(10)
        end
        if t % BETWEEN == 0 then
            strike(me)
        end
        return false
    end,
    -- 0x080F22D8.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = 0
        end
        return t == 20
    end,
})

lightning.weapon = new.weapon {
    id = "thunderman/lightning",
    charge_ticks = other_navi.charge_ticks(60),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 40, per_attack = 10, counter = 30, element = Element.elec })
        return lightning.action
    end,
}

return lightning
