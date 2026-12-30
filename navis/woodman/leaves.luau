--!strict
-- WoodMan's leaves (action 0x6C, 0x080F5024), his second charged move: held in his throw's first frame for 11 ticks
-- (animation 18, a counter window of 20 ticks), he throws three leaves along his row, 17 ticks apart, and stands 11
-- ticks, as EXE4.5's does. A leaf is a flying shot (objects/flying_shot), 4 pixels a tick, that flinches but doesn't
-- flash: a navi's of level 7 to 10 (0x080CE5B0's row 18; EXE4.5's flies as fast and doesn't flinch). Its damage and
-- charge time are EXE4.5's.

local flying_shot = require("../../objects/flying_shot")
local moves = require("../moves")
local other_navi = require("../other_navi")
local sparks = require("../../lib/sparks")
local leaf_sprite = asset.sprite("woodman_leaf")

local leaves = {}

local LEAF = flying_shot.variant {
    hit_mod = { flinch = true },
    element = Element.wood,
    spark = sparks.plain,
    sprite = leaf_sprite,
    shadow = true,
    range = 8,
    speed = 0x4_0000,
}
local SOUND = asset.sound("navi_shot")
local AHEAD, HEIGHT = 32 * 0x10000, 32 * 0x10000
local EVERY, LAST, AFTER = 17, 34, 11

leaves.action = moves.action("woodman/leaves/action", {
    -- 0x080F5044.
    function(me: Object, t: number): boolean
        if t == 0 then
            me:open_counter_window(20)
            me.anim = 18
        end
        me.anim_loaded = 0xFF
        return t == 10
    end,
    -- 0x080F509C, 0x080F50F0, 0x080F5100.
    function(me: Object, t: number): boolean
        if t <= LAST and t % EVERY == 0 then
            local p = me.pos
            flying_shot.launch(me, Vec3.new(p.x + me.facing * AHEAD, p.y, HEIGHT), LEAF, me.attack_word)
            battle.play_sound(SOUND)
            me.anim_loaded = 0xFF
        end
        return t == LAST + AFTER
    end,
})

leaves.weapon = new.weapon {
    id = "woodman/leaves",
    charge_ticks = other_navi.charge_ticks(80),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 10, per_attack = 10, counter = 10, element = Element.wood })
        return leaves.action
    end,
}

return leaves
