--!strict
-- ProtoMan's B+Left (`protoman/guard`): his operated mode's B command (0x080224D0): EXE4's guard (action 0x25,
-- lib/guard) as the Shield program's (variant 3: it counters nothing), no damage, 60 ticks behind the shield's look
-- row 1 (animation 2; its parameters 0x013C). The ROM's sets no cooldown: its wait is nettai's, for what EXE4.5's costs.

local guard = require("../../lib/guard")
local other_navi = require("../other_navi")
local shield = require("../../objects/shield")

local own = {}

own.action = guard.action {
    id = "protoman/guard/action",
    ticks = 0x3C,
    shield = shield.look { anim = 2 },
    counter = nil,
}

own.weapon = new.weapon {
    id = "protoman/guard",
    -- (A B+Left special, which nothing charges.)
    charge_ticks = { 60, 60, 60, 60, 60, 60 },
    setup = function(navi: Object): Action
        navi.attack_element = Element.null
        navi.attack_variant = 3
        navi.charged = 0
        navi.attack_lockout = 0
        navi.back_special_cooldown = other_navi.BACK_SPECIAL_TICKS
        navi.extra = 0
        navi.attack_word = damage_word.of { amount = 0, counter = 0 }
        return own.action
    end,
}

return own
