--!strict
-- FireMan's first charged move (`fireman/flamethrower`, docs/design/exe4-navis.md §4.3): his flamethrower (action 0x4B,
-- 0x080F18F4) at EXE4.5's damage and charge time. He raises his arms for 11 ticks (animation 15) and breathes fire for
-- 61 (animation 10): the FireMan chip's flames (attack #9, @exelib/element_rage/flame), five panels along his row from
-- the panel ahead, each for 60 ticks. They go out as something stops him.

local collision = require("../../rules/collision")
local flame_common = require("@exelib/element_rage/flame")
local moves = require("../moves")
local other_navi = require("../other_navi")
local sparks = require("../../lib/sparks")

local flamethrower = {}

local ROAR = asset.sound("roar")
local AIM_ANIM, FLAME_ANIM = 15, 10
local AIM_TICKS, TICKS = 10, 60
local PANELS, OFFSET, HEIGHT = 5, -16, 34 * 0x1_0000

local FLAME = flame_common.make_kind {
    id = "fireman/flamethrower/flame",
    sprite = asset.sprite("rage_flame"),
    spreads = false,
    attack = collision.attack,
    attack_480 = collision.attack_480,
    hits = collision.hits_navis,
    spark = sparks.of_element,
}

-- His flames go out at their next tick. (The original's watch a byte of his that a flinch, a drag and a paralysis
-- clear, his +0x4C.)
function flamethrower.put_out(navi: Object)
    for _, flame in battle.objects_of(FLAME.kind) do
        if flame.alliance == navi.alliance then
            (flame.state :: ElemFlameState).put_out = true
        end
    end
end

flamethrower.action = moves.action("fireman/flamethrower/action", {
    -- 0x080F1918.
    function(me: Object, t: number): boolean
        if t == 0 then
            me:set_animation(AIM_ANIM)
            me:open_counter_window(20)
        end
        return t == AIM_TICKS
    end,
    -- 0x080F1948.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim = FLAME_ANIM
            FLAME.spawn(me, me.panel_x + me.facing, me.panel_y, me.attack_element, HEIGHT, {
                count = PANELS,
                spread = false,
                ticks = TICKS,
                offset = OFFSET,
                paralyzes = false,
                attack_480 = false,
                while_dimmed = false,
                leaves = nil,
                palette = 0,
                hit = false,
                sent = false,
            }, me.attack_word)
        end
        if t % 16 == 0 then
            battle.play_sound(ROAR)
        end
        return t == TICKS
    end,
    -- 0x080F19A8.
    function(_: Object, _: number): boolean
        return true
    end,
})

flamethrower.weapon = new.weapon {
    id = "fireman/flamethrower",
    charge_ticks = other_navi.charge_ticks(60),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 30, per_attack = 30, counter = 30, element = Element.fire })
        return flamethrower.action
    end,
}

return flamethrower
