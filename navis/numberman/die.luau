--!strict
-- NumberMan's die (action 0x50, 0x080F32B0), his first charged move: he throws (animation 6, its sound, a counter
-- window of 20 ticks): on the eleventh tick a die (objects/dice) from 24 pixels above him at the panel three columns
-- ahead, its face a draw (0x080F3350); 21 ticks, then 31 more. Its damage is times its face; that and the charge time
-- are EXE4.5's.

local dice = require("../../objects/dice")
local moves = require("../moves")
local other_navi = require("../other_navi")

local die = {}

local SOUND = asset.sound("mini_bomb_throw")
local AHEAD, HEIGHT = 3, 24 * 0x10000
local FACES = { 1, 1, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 6 }

die.action = moves.action("numberman/die/action", {
    -- 0x080F32D0.
    function(me: Object, t: number): boolean
        if t == 0 then
            me.anim, me.anim_loaded = 6, 0xFF
            me:open_counter_window(20)
            battle.play_sound(SOUND)
        elseif t == 10 then
            local p = me.pos
            local own = dice.own
            dice.made.spawn(me, Vec3.new(p.x, p.y, p.z + HEIGHT), {
                face = FACES[bit32.band(battle.rng(), 0xF) + 1],
                target_x = me.panel_x + AHEAD * me.facing,
                target_y = me.panel_y,
                dimmed = false,
                hp = own.hp,
                status = own.status,
                hit_mod = own.hit_mod,
                damage = me.attack_word,
                holder = nil,
            })
        end
        return t == 20
    end,
    -- 0x080F3360.
    function(_me: Object, t: number): boolean
        return t == 30
    end,
})

die.weapon = new.weapon {
    id = "numberman/die",
    charge_ticks = other_navi.charge_ticks(90),
    setup = function(navi: Object): Action
        other_navi.charged_attack(navi, { damage = 10, per_attack = 10, counter = 50, element = Element.null })
        return die.action
    end,
}

return die
